"""Donation model: one payment attempt by a donor."""

import enum

import sqlalchemy as sa
from sqlalchemy import BigInteger, Index, Integer

from app.extensions import db
from app.utils.time import utcnow

# BIGINT ids in PostgreSQL (room for billions of rows). SQLite only
# auto-increments a column declared exactly as INTEGER, hence the variant.
BigIntId = BigInteger().with_variant(Integer(), "sqlite")


class DonationStatus(str, enum.Enum):
    PENDING = "pending"
    CONFIRMED = "confirmed"
    FAILED = "failed"


class PaymentMethod(str, enum.Enum):
    ORANGE = "orange"
    MTN = "mtn"
    PAYPAL = "paypal"


class Donation(db.Model):
    __tablename__ = "donations"

    id = db.Column(BigIntId, primary_key=True)
    # Our public, unguessable identifier (also sent to the payment provider).
    # UNIQUE: a webhook arriving twice can never create a second donation.
    reference = db.Column(db.String(40), nullable=False, unique=True, index=True)
    # Whole FCFA. Never a float: 0.1 + 0.2 != 0.3 in binary floating point,
    # and money must add up exactly. XAF has no cents, so an integer is exact.
    amount = db.Column(db.Integer, nullable=False)
    currency = db.Column(db.String(3), nullable=False, default="XAF")
    # Stored as plain strings (validated in the app) so adding a provider
    # later does not require altering a database enum type.
    method = db.Column(db.String(10), nullable=False)
    # Normalised as 237XXXXXXXXX. Private: never returned by public endpoints.
    # Nullable because PayPal donations have no phone number.
    phone = db.Column(db.String(15), nullable=True)
    donor_name = db.Column(db.String(40), nullable=True)
    is_anonymous = db.Column(db.Boolean, nullable=False, default=True)
    status = db.Column(
        db.String(10), nullable=False, default=DonationStatus.PENDING.value, index=True
    )
    created_at = db.Column(
        db.DateTime(timezone=True), nullable=False, default=utcnow, index=True
    )
    confirmed_at = db.Column(db.DateTime(timezone=True), nullable=True)

    # Moderation (Step 6): an admin can hide an inappropriate public name.
    # The donation itself is never deleted: the money and the accounting
    # must stay intact. server_default fills existing rows in the migration.
    name_hidden = db.Column(
        db.Boolean, nullable=False, default=False, server_default=sa.false()
    )
    hidden_by_admin_id = db.Column(
        db.Integer, db.ForeignKey("admins.id"), nullable=True
    )

    __table_args__ = (
        # Public feed: "confirmed donations, newest first".
        Index("ix_donations_status_created_at", "status", "created_at"),
        # Cursor pagination on the feed: WHERE status = ? AND id < ? ORDER BY id DESC.
        Index("ix_donations_status_id", "status", "id"),
    )

    @property
    def display_name(self) -> str:
        """The name shown publicly: "Anonyme" if the donor chose so, if no
        name was given, or if an admin hid it."""
        if self.is_anonymous or self.name_hidden or not self.donor_name:
            return "Anonyme"
        return self.donor_name

    def __repr__(self) -> str:
        return f"<Donation {self.reference} {self.amount} {self.status}>"
