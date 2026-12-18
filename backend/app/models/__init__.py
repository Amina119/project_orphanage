"""Import every model here so Flask-Migrate sees them all."""

from app.models.admin import Admin
from app.models.daily_total import DailyTotal
from app.models.donation import Donation, DonationStatus, PaymentMethod
from app.models.setting import DAILY_GOAL_KEY, Setting

__all__ = [
    "Admin",
    "DailyTotal",
    "Donation",
    "DonationStatus",
    "PaymentMethod",
    "Setting",
    "DAILY_GOAL_KEY",
]
