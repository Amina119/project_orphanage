"""Donation business logic. Routes stay thin and call these functions.

Money rules enforced here:
- A donation only counts once it is confirmed.
- Confirming is idempotent: a second confirmation (a webhook retried by the
  provider, a double click...) changes nothing and counts nothing.
- The donation's status and the day's total change in ONE transaction:
  either both are saved, or neither is.
"""

import uuid
from datetime import date

from sqlalchemy import update
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert

from app.errors import ConflictError, NotFoundError
from app.extensions import db
from app.models import DailyMethodTotal, DailyTotal, Donation, DonationStatus
from app.utils.time import business_date, utcnow


def generate_reference() -> str:
    """Unique and unguessable, e.g. DON-3f9a1c0e8b6d4e2fa7c51d9e0b4a6c2f."""
    return "DON-" + uuid.uuid4().hex


def create_donation(amount: int, method: str, phone: str | None) -> Donation:
    """Create a pending donation. Inputs are already validated."""
    donation = Donation(
        reference=generate_reference(),
        amount=amount,
        currency="XAF",
        method=method,
        phone=phone,
        is_anonymous=True,
        status=DonationStatus.PENDING.value,
    )
    db.session.add(donation)
    db.session.commit()
    return donation


def get_by_reference(reference: str) -> Donation:
    donation = db.session.execute(
        db.select(Donation).filter_by(reference=reference)
    ).scalar_one_or_none()
    if donation is None:
        raise NotFoundError("Don introuvable.")
    return donation


def add_to_daily_total(
    day: date, amount: int, method: str | None = None, donors: int = 1
) -> None:
    """Atomically add to a day's totals, creating the row if needed.
    With [method], the per-method row (DailyMethodTotal) is updated too.

    Uses INSERT ... ON CONFLICT (date) DO UPDATE SET total = total + x: the
    database does the addition itself, so two donations confirmed at the same
    moment cannot overwrite each other ("lost update"), and the first
    donation of the day cannot create two rows.
    Does not commit: the caller owns the transaction.
    """
    dialect = db.session.get_bind().dialect.name
    insert = pg_insert if dialect == "postgresql" else sqlite_insert
    stmt = insert(DailyTotal).values(date=day, total_amount=amount, donor_count=donors)
    stmt = stmt.on_conflict_do_update(
        index_elements=[DailyTotal.date],
        set_={
            "total_amount": DailyTotal.total_amount + stmt.excluded.total_amount,
            "donor_count": DailyTotal.donor_count + stmt.excluded.donor_count,
        },
    )
    db.session.execute(stmt)

    if method is not None:
        mstmt = insert(DailyMethodTotal).values(
            date=day, method=method, total_amount=amount, donor_count=donors
        )
        mstmt = mstmt.on_conflict_do_update(
            index_elements=[DailyMethodTotal.date, DailyMethodTotal.method],
            set_={
                "total_amount": DailyMethodTotal.total_amount
                + mstmt.excluded.total_amount,
                "donor_count": DailyMethodTotal.donor_count
                + mstmt.excluded.donor_count,
            },
        )
        db.session.execute(mstmt)


def confirm_donation(reference: str) -> Donation:
    """Mark a donation as confirmed and add it to the day's total.

    Idempotent and safe under concurrency:
    1. SELECT ... FOR UPDATE locks the row (PostgreSQL), so a second
       confirmation of the same donation waits for the first to finish.
    2. The UPDATE only applies WHERE status = 'pending'. If it changed no
       row, another request already confirmed it: we count nothing.
       This second guard also protects SQLite, which ignores FOR UPDATE.
    """
    try:
        donation = db.session.execute(
            db.select(Donation).filter_by(reference=reference).with_for_update()
        ).scalar_one_or_none()
        if donation is None:
            raise NotFoundError("Don introuvable.")

        if donation.status == DonationStatus.CONFIRMED.value:
            db.session.rollback()  # release the lock; nothing to do
            return donation
        if donation.status == DonationStatus.FAILED.value:
            raise ConflictError("Ce don a échoué et ne peut pas être confirmé.")

        now = utcnow()
        result = db.session.execute(
            update(Donation)
            .where(
                Donation.id == donation.id,
                Donation.status == DonationStatus.PENDING.value,
            )
            .values(status=DonationStatus.CONFIRMED.value, confirmed_at=now)
            .execution_options(synchronize_session=False)
        )
        if result.rowcount == 1:
            add_to_daily_total(business_date(now), donation.amount, donation.method)
        db.session.commit()
    except Exception:
        db.session.rollback()
        raise

    db.session.refresh(donation)
    return donation


def set_donor_name(donation_id: int, donor_name: str | None,
                   is_anonymous: bool) -> Donation:
    """Show a name on the public list, or stay anonymous. Confirmed only."""
    donation = db.session.get(Donation, donation_id)
    if donation is None:
        raise NotFoundError("Don introuvable.")
    if donation.status != DonationStatus.CONFIRMED.value:
        raise ConflictError(
            "Le nom ne peut être ajouté qu'après la confirmation du paiement."
        )
    donation.donor_name = None if is_anonymous else donor_name
    donation.is_anonymous = is_anonymous
    db.session.commit()
    return donation


def list_confirmed(limit: int, before: int | None = None) -> list[Donation]:
    """Newest confirmed donations, with keyset (cursor) pagination.

    WHERE status = 'confirmed' AND id < :before ORDER BY id DESC LIMIT n
    uses the (status, id) index and stays fast at any depth, unlike OFFSET,
    which must scan and throw away every skipped row.
    """
    query = db.select(Donation).where(Donation.status == DonationStatus.CONFIRMED.value)
    if before is not None:
        query = query.where(Donation.id < before)
    query = query.order_by(Donation.id.desc()).limit(limit)
    return list(db.session.execute(query).scalars())
