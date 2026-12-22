"""Import every model here so Flask-Migrate sees them all."""

from app.models.admin import Admin, AdminRole
from app.models.audit_log import AuditAction, AuditLog
from app.models.daily_method_total import DailyMethodTotal
from app.models.daily_total import DailyTotal
from app.models.donation import Donation, DonationStatus, PaymentMethod
from app.models.setting import DAILY_GOAL_KEY, Setting
from app.models.token_blocklist import TokenBlocklist

__all__ = [
    "Admin",
    "AdminRole",
    "AuditAction",
    "AuditLog",
    "DailyMethodTotal",
    "DailyTotal",
    "Donation",
    "DonationStatus",
    "PaymentMethod",
    "Setting",
    "TokenBlocklist",
    "DAILY_GOAL_KEY",
]
