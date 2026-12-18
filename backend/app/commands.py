"""Custom Flask CLI commands.  Usage:  flask seed  [--reset]"""

import random
from datetime import timedelta

import click
from flask import Flask, current_app

from app.extensions import db
from app.models import DAILY_GOAL_KEY, DailyTotal, Donation, DonationStatus, Setting
from app.services.donation_service import add_to_daily_total, generate_reference
from app.utils.time import business_date, utcnow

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
            add_to_daily_total(business_date(confirmed_at), amount)

        goal = db.session.execute(
            db.select(Setting).filter_by(key=DAILY_GOAL_KEY)
        ).scalar_one_or_none()
        if goal is None:
            db.session.add(Setting(
                key=DAILY_GOAL_KEY, value=str(current_app.config["DEFAULT_DAILY_GOAL"])
            ))
        db.session.commit()
        click.echo("Seeded 30 confirmed donations and the daily goal setting.")
