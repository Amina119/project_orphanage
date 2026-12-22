"""Custom Flask CLI commands.

    flask seed [--reset]            sample donations + one admin and one viewer
    flask create-admin              asks email, password and role
    flask reset-admin-2fa <email>   turns 2FA off (lost phone)
    flask deactivate-admin <email>  blocks an account immediately
    flask rebuild-daily-totals      recomputes the pre-computed totals
    flask prune-token-blocklist     deletes expired revoked tokens
"""

import random
import secrets
from datetime import timedelta

import click
from flask import Flask, current_app

from app.extensions import db
from app.errors import ApiError
from app.models import (
    DAILY_GOAL_KEY,
    Admin,
    AdminRole,
    AuditAction,
    DailyMethodTotal,
    DailyTotal,
    Donation,
    DonationStatus,
    Setting,
    TokenBlocklist,
)
from app.services import admin_service, audit_service
from app.services.auth_service import find_by_email
from app.services.donation_service import add_to_daily_total, generate_reference
from app.utils.time import business_date, utcnow

SEED_ADMINS = [
    ("admin@example.com", AdminRole.ADMIN.value),
    ("viewer@example.com", AdminRole.VIEWER.value),
]

SAMPLE_NAMES = [
    "Aïssatou Bello", "Jean-Paul Mbarga", "Ngo Biyong", "Fatimé Oumarou",
    "Éric Tchoupo", "Marie-Claire Essomba", "Ibrahim Moussa", "N'Diaye Awa",
    "Christelle Fotso", "Samuel Eto'o Fan", "Brenda Achu", "Yves Kamga",
]
SAMPLE_AMOUNTS = [500, 1000, 1000, 2000, 2500, 5000, 5000, 10000, 15000, 25000]


def register_commands(app: Flask) -> None:
    @app.cli.command("seed")
    @click.option("--reset", is_flag=True, help="Delete existing donations first.")
    def seed(reset: bool) -> None:
        """Create ~30 confirmed sample donations over the last 3 days."""
        if reset:
            db.session.execute(db.delete(Donation))
            db.session.execute(db.delete(DailyTotal))
            db.session.execute(db.delete(DailyMethodTotal))
            db.session.commit()
        elif db.session.execute(db.select(Donation.id).limit(1)).first():
            raise click.ClickException(
                "The database already has donations. Use `flask seed --reset`."
            )

        rng = random.Random(42)  # same data every run
        now = utcnow()
        for i in range(30):
            confirmed_at = now - timedelta(minutes=rng.randint(5, 3 * 24 * 60 - 5))
            anonymous = rng.random() < 0.3
            method = rng.choice(["orange", "mtn", "paypal"])
            amount = rng.choice(SAMPLE_AMOUNTS)
            db.session.add(Donation(
                reference=generate_reference(),
                amount=amount,
                currency="XAF",
                method=method,
                phone=None if method == "paypal" else f"2376{rng.randint(50000000, 99999999)}",
                donor_name=None if anonymous else rng.choice(SAMPLE_NAMES),
                is_anonymous=anonymous,
                status=DonationStatus.CONFIRMED.value,
                created_at=confirmed_at - timedelta(minutes=1),
                confirmed_at=confirmed_at,
            ))
            # Keep DailyTotal consistent with the donations we insert.
            add_to_daily_total(business_date(confirmed_at), amount, method)

        goal = db.session.execute(
            db.select(Setting).filter_by(key=DAILY_GOAL_KEY)
        ).scalar_one_or_none()
        if goal is None:
            db.session.add(Setting(
                key=DAILY_GOAL_KEY, value=str(current_app.config["DEFAULT_DAILY_GOAL"])
            ))
        db.session.commit()
        click.echo("Seeded 30 confirmed donations and the daily goal setting.")

        # Development accounts. New random passwords on every run, printed
        # here only (never stored in clear, never logged).
        click.echo("\nAdmin accounts (development only):")
        for email, role in SEED_ADMINS:
            password = secrets.token_urlsafe(12)
            admin = find_by_email(email)
            if admin is None:
                admin = Admin(email=email, role=role)
                db.session.add(admin)
            admin.role, admin.is_active = role, True
            admin.failed_login_count, admin.locked_until = 0, None
            admin.set_password(password)
            db.session.commit()
            click.echo(f"  {role:<7} {email:<22} password: {password}")

    @app.cli.command("create-admin")
    @click.option("--email", prompt="Email")
    @click.option("--password", prompt="Password", hide_input=True,
                  confirmation_prompt=True)
    @click.option("--role", prompt="Role",
                  type=click.Choice([r.value for r in AdminRole]),
                  default=AdminRole.ADMIN.value, show_default=True)
    def create_admin(email: str, password: str, role: str) -> None:
        """Create an admin account (prompts for each value)."""
        try:
            admin_service.check_password_policy(password)
            admin = admin_service.create_admin(email, password, role)
        except ApiError as err:
            raise click.ClickException(err.message) from None
        click.echo(f"Created {admin.role} {admin.email} (id {admin.id}).")

    def _admin_or_fail(email: str) -> Admin:
        admin = find_by_email(email)
        if admin is None:
            raise click.ClickException(f"No admin with email {email}.")
        return admin

    @app.cli.command("reset-admin-2fa")
    @click.argument("email")
    def reset_admin_2fa(email: str) -> None:
        """Turn off 2FA for an admin who lost their phone."""
        admin = _admin_or_fail(email)
        admin.totp_enabled, admin.totp_secret = False, None
        audit_service.record(AuditAction.TWO_FA_RESET, target_type="admin",
                             target_id=admin.id, details={"via": "cli"})
        db.session.commit()
        click.echo(f"2FA reset for {admin.email}. They can set it up again.")

    @app.cli.command("deactivate-admin")
    @click.argument("email")
    def deactivate_admin(email: str) -> None:
        """Block an admin account. Their tokens stop working immediately."""
        admin = _admin_or_fail(email)
        before = {"role": admin.role, "is_active": admin.is_active}
        admin.is_active = False
        audit_service.record(
            AuditAction.ADMIN_UPDATED, target_type="admin", target_id=admin.id,
            details={"before": before, "after": {**before, "is_active": False},
                     "via": "cli"},
        )
        db.session.commit()
        click.echo(f"{admin.email} is deactivated.")

    @app.cli.command("rebuild-daily-totals")
    def rebuild_daily_totals() -> None:
        """Recompute DailyTotal and DailyMethodTotal from confirmed donations.

        Run once after the Step 6 migration (per-method totals are new), or
        to check the totals. Reads donations in batches.
        """
        db.session.execute(db.delete(DailyTotal))
        db.session.execute(db.delete(DailyMethodTotal))
        query = (
            db.select(Donation.amount, Donation.method, Donation.confirmed_at)
            .where(Donation.status == DonationStatus.CONFIRMED.value)
            .execution_options(yield_per=5000)
        )
        # Sum in memory first (one entry per day and method: small), then
        # write. Writing while the batched read is still open would share
        # its database cursor.
        sums: dict[tuple, list[int]] = {}
        count = 0
        for amount, method, confirmed_at in db.session.execute(query):
            entry = sums.setdefault((business_date(confirmed_at), method), [0, 0])
            entry[0] += amount
            entry[1] += 1
            count += 1
        for (day, method), (total, donors) in sorted(sums.items()):
            add_to_daily_total(day, total, method, donors=donors)
        db.session.commit()
        click.echo(f"Rebuilt daily totals from {count} confirmed donations.")

    @app.cli.command("prune-token-blocklist")
    def prune_token_blocklist() -> None:
        """Delete revoked tokens that have expired anyway."""
        result = db.session.execute(
            db.delete(TokenBlocklist).where(TokenBlocklist.expires_at < utcnow())
        )
        db.session.commit()
        click.echo(f"Removed {result.rowcount} expired entries.")
