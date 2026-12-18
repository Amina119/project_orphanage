"""DailyTotal: pre-computed totals per day (Africa/Douala calendar day).

Updated in the same transaction that confirms a donation, so reading today's
stats is one indexed row lookup instead of SUM() over millions of donations.
"""

from sqlalchemy import BigInteger

from app.extensions import db


class DailyTotal(db.Model):
    __tablename__ = "daily_totals"

    id = db.Column(db.Integer, primary_key=True)
    date = db.Column(db.Date, nullable=False, unique=True)
    # BIGINT: a busy day could exceed the 2.1 billion limit of a 32-bit integer.
    total_amount = db.Column(BigInteger, nullable=False, default=0)
    donor_count = db.Column(db.Integer, nullable=False, default=0)

    def __repr__(self) -> str:
        return f"<DailyTotal {self.date} {self.total_amount} ({self.donor_count})>"
