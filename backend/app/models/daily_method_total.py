"""DailyMethodTotal: pre-computed totals per day AND payment method.

Like DailyTotal, updated in the same transaction that confirms a donation,
so "totals by method this month" reads at most 31 × 3 small rows instead
of summing millions of donations.
"""

from sqlalchemy import BigInteger, UniqueConstraint

from app.extensions import db


class DailyMethodTotal(db.Model):
    __tablename__ = "daily_method_totals"

    id = db.Column(db.Integer, primary_key=True)
    date = db.Column(db.Date, nullable=False, index=True)
    method = db.Column(db.String(10), nullable=False)
    total_amount = db.Column(BigInteger, nullable=False, default=0)
    donor_count = db.Column(db.Integer, nullable=False, default=0)

    __table_args__ = (UniqueConstraint("date", "method", name="uq_daily_method"),)
