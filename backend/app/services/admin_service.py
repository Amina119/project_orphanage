"""Admin features: donation search, CSV export, statistics, admin accounts.

Everything here reads pre-computed totals or uses indexed, paginated
queries: nothing loads all donations in memory.
"""

import csv
import io
from collections.abc import Iterator
from datetime import date, datetime, time, timedelta

from flask import current_app
from sqlalchemy import func

from app.errors import ApiError, ConflictError, NotFoundError
from app.extensions import db
from app.models import (
    Admin,
    AuditAction,
    AuditLog,
    DailyMethodTotal,
    DailyTotal,
    Donation,
    PaymentMethod,
)
from app.services import audit_service
from app.services.auth_service import find_by_email, normalize_email
from app.utils.masking import mask_phone
from app.utils.time import business_date, business_tz, to_iso

# ---- Serialisation ------------------------------------------------------


def admin_to_dict(admin: Admin) -> dict:
    """Never includes password_hash or totp_secret."""
    return {
        "id": admin.id,
        "email": admin.email,
        "role": admin.role,
        "is_active": admin.is_active,
        "totp_enabled": admin.totp_enabled,
        "last_login_at": to_iso(admin.last_login_at),
        "created_at": to_iso(admin.created_at),
    }


def donation_to_admin_dict(d: Donation) -> dict:
    """The admin view: real name even if anonymous (with the flag), phone
    always masked."""
    return {
        "id": d.id,
        "reference": d.reference,
        "amount": d.amount,
        "currency": d.currency,
        "method": d.method,
        "status": d.status,
        "phone": mask_phone(d.phone),
        "donor_name": d.donor_name,
        "anonymous": d.is_anonymous,
        "name_hidden": d.name_hidden,
        "hidden_by_admin_id": d.hidden_by_admin_id,
        "public_name": d.display_name,
        "created_at": to_iso(d.created_at),
        "confirmed_at": to_iso(d.confirmed_at),
    }


def audit_to_dict(entry: AuditLog) -> dict:
    return {
        "id": entry.id,
        "admin_id": entry.admin_id,
        "action": entry.action,
        "target_type": entry.target_type,
        "target_id": entry.target_id,
        "details": entry.details,
        "ip_address": entry.ip_address,
        "created_at": to_iso(entry.created_at),
    }


# ---- Donations search ------------------------------------------------------


def _day_start_utc(day: date) -> datetime:
    """Midnight in Cameroon, as a UTC instant."""
    return datetime.combine(day, time.min, tzinfo=business_tz())


def filtered_donations(filters: dict):
    """SELECT for the admin filters. Dates are Cameroon calendar days, on
    the creation date (so pending and failed donations are found too)."""
    query = db.select(Donation)
    if filters.get("date_from"):
        query = query.where(Donation.created_at >= _day_start_utc(filters["date_from"]))
    if filters.get("date_to"):
        end = _day_start_utc(filters["date_to"] + timedelta(days=1))
        query = query.where(Donation.created_at < end)
    if filters.get("status"):
        query = query.where(Donation.status == filters["status"])
    if filters.get("method"):
        query = query.where(Donation.method == filters["method"])
    if filters.get("reference"):
        query = query.where(Donation.reference == filters["reference"])
    if filters.get("min_amount") is not None:
        query = query.where(Donation.amount >= filters["min_amount"])
    if filters.get("max_amount") is not None:
        query = query.where(Donation.amount <= filters["max_amount"])
    return query


def page(query, id_column, limit: int, before: int | None) -> tuple[list, int | None]:
    """Keyset pagination, newest first. Fetches limit+1 rows to know for
    sure whether another page exists."""
    if before is not None:
        query = query.where(id_column < before)
    rows = list(
        db.session.execute(query.order_by(id_column.desc()).limit(limit + 1)).scalars()
    )
    has_more = len(rows) > limit
    rows = rows[:limit]
    return rows, (rows[-1].id if has_more else None)


def get_donation(donation_id: int) -> Donation:
    donation = db.session.get(Donation, donation_id)
    if donation is None:
        raise NotFoundError("Don introuvable.")
    return donation


def set_name_hidden(donation_id: int, hidden: bool, admin: Admin) -> Donation:
    donation = get_donation(donation_id)
    donation.name_hidden = hidden
    donation.hidden_by_admin_id = admin.id if hidden else None
    audit_service.record(
        AuditAction.NAME_HIDDEN if hidden else AuditAction.NAME_UNHIDDEN,
        admin_id=admin.id,
        target_type="donation",
        target_id=donation.id,
        details={"reference": donation.reference},
    )
    db.session.commit()
    return donation


# ---- CSV export --------------------------------------------------------

CSV_COLUMNS = [
    "id", "reference", "created_at", "confirmed_at", "amount", "currency",
    "method", "status", "phone", "donor_name", "anonymous", "name_hidden",
]


def _csv_safe(value) -> str:
    """Neutralises spreadsheet formulas ("=HYPERLINK(...)"): a cell starting
    with = + - @ is prefixed with a quote so Excel shows it as text."""
    text = "" if value is None else str(value)
    if text and text[0] in "=+-@\t\r":
        return "'" + text
    return text


def export_rows(filters: dict) -> Iterator[str]:
    """Yields the CSV in chunks. Rows are fetched from the database in
    batches (yield_per), so memory stays flat even for a year of donations."""
    buffer = io.StringIO()
    writer = csv.writer(buffer)
    buffer.write("\ufeff")  # BOM: Excel then reads the accents correctly
    writer.writerow(CSV_COLUMNS)

    query = filtered_donations(filters).order_by(Donation.id)
    result = db.session.execute(query.execution_options(yield_per=1000)).scalars()
    for d in result:
        writer.writerow([
            d.id, d.reference, to_iso(d.created_at), to_iso(d.confirmed_at),
            d.amount, d.currency, d.method, d.status, mask_phone(d.phone),
            _csv_safe(d.donor_name), d.is_anonymous, d.name_hidden,
        ])
        if buffer.tell() > 64 * 1024:
            yield buffer.getvalue()
            buffer.seek(0)
            buffer.truncate()
    yield buffer.getvalue()


# ---- Statistics -----------------------------------------------------------


def stats() -> dict:
    """All figures come from DailyTotal / DailyMethodTotal (one row per day,
    or per day and method), never from a SUM over the donations table."""
    today = business_date()
    yesterday = today - timedelta(days=1)
    month_start = today.replace(day=1)
    first_day = min(month_start, today - timedelta(days=29))

    rows = db.session.execute(
        db.select(DailyTotal).where(DailyTotal.date >= first_day)
    ).scalars()
    by_day = {r.date: r for r in rows}

    def figures(row) -> dict:
        return {
            "total_amount": row.total_amount if row else 0,
            "donor_count": row.donor_count if row else 0,
        }

    month_rows = [r for d, r in by_day.items() if d >= month_start]
    all_time = db.session.execute(
        db.select(
            func.coalesce(func.sum(DailyTotal.total_amount), 0),
            func.coalesce(func.sum(DailyTotal.donor_count), 0),
        )
    ).one()

    method_rows = db.session.execute(
        db.select(
            DailyMethodTotal.method,
            func.sum(DailyMethodTotal.total_amount),
            func.sum(DailyMethodTotal.donor_count),
        )
        .where(DailyMethodTotal.date >= month_start)
        .group_by(DailyMethodTotal.method)
    ).all()
    by_method = {m.value: {"total_amount": 0, "donor_count": 0} for m in PaymentMethod}
    for method, total, count in method_rows:
        by_method[method] = {"total_amount": int(total), "donor_count": int(count)}

    return {
        "today": {"date": today.isoformat(), **figures(by_day.get(today))},
        "yesterday": {"date": yesterday.isoformat(), **figures(by_day.get(yesterday))},
        "this_month": {
            "from": month_start.isoformat(),
            "total_amount": sum(r.total_amount for r in month_rows),
            "donor_count": sum(r.donor_count for r in month_rows),
        },
        "all_time": {"total_amount": int(all_time[0]), "donor_count": int(all_time[1])},
        "by_method_this_month": by_method,
        "last_30_days": [
            {"date": day.isoformat(), **figures(by_day.get(day))}
            for day in (today - timedelta(days=n) for n in range(29, -1, -1))
        ],
    }


# ---- Admin accounts ---------------------------------------------------------


def create_admin(email: str, password: str, role: str, by: Admin | None = None) -> Admin:
    email = normalize_email(email)
    if find_by_email(email) is not None:
        raise ConflictError("Un administrateur avec cet email existe déjà.")
    admin = Admin(email=email, role=role, is_active=True)
    admin.set_password(password)
    db.session.add(admin)
    db.session.flush()  # get the id for the audit entry
    audit_service.record(
        AuditAction.ADMIN_CREATED,
        admin_id=by.id if by else None,
        target_type="admin",
        target_id=admin.id,
        details={"email": email, "role": role, "via": "api" if by else "cli"},
    )
    db.session.commit()
    return admin


def update_admin(admin_id: int, changes: dict, by: Admin) -> Admin:
    admin = db.session.get(Admin, admin_id)
    if admin is None:
        raise NotFoundError("Administrateur introuvable.")
    if admin.id == by.id:
        # Prevents locking yourself out (and the last admin from vanishing).
        if changes.get("is_active") is False:
            raise ApiError("Vous ne pouvez pas désactiver votre propre compte.", 400)
        if "role" in changes and changes["role"] != admin.role:
            raise ApiError("Vous ne pouvez pas changer votre propre rôle.", 400)

    before = {"role": admin.role, "is_active": admin.is_active}
    for key in ("role", "is_active"):
        if key in changes:
            setattr(admin, key, changes[key])
    after = {"role": admin.role, "is_active": admin.is_active}
    if after != before:
        audit_service.record(
            AuditAction.ADMIN_UPDATED,
            admin_id=by.id,
            target_type="admin",
            target_id=admin.id,
            details={"before": before, "after": after},
        )
    db.session.commit()
    return admin


def check_password_policy(password: str) -> None:
    minimum = current_app.config["PASSWORD_MIN_LENGTH"]
    if len(password) < minimum:
        raise ApiError(
            f"Le mot de passe doit contenir au moins {minimum} caractères.", 400
        )
