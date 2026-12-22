"""AuditLog: who did what, when, from where. APPEND-ONLY.

The application never updates or deletes an entry: the event listeners
below refuse it at the ORM level, so a bug (or a compromised admin account
using the API) cannot rewrite history. For full protection in production,
also give the app's database user INSERT/SELECT rights only on this table.
"""

from sqlalchemy import BigInteger, Integer, event

from app.extensions import db
from app.utils.time import utcnow

BigIntId = BigInteger().with_variant(Integer(), "sqlite")


class AuditAction:
    """Every action we record. Plain strings in the database."""

    LOGIN_SUCCESS = "login_success"
    LOGIN_FAILED = "login_failed"
    ACCOUNT_LOCKED = "account_locked"
    LOGOUT = "logout"
    TWO_FA_SETUP_STARTED = "2fa_setup_started"
    TWO_FA_ENABLED = "2fa_enabled"
    TWO_FA_DISABLED = "2fa_disabled"
    TWO_FA_RESET = "2fa_reset"
    NAME_HIDDEN = "name_hidden"
    NAME_UNHIDDEN = "name_unhidden"
    SETTINGS_CHANGED = "settings_changed"
    CSV_EXPORT = "csv_export"
    ADMIN_CREATED = "admin_created"
    ADMIN_UPDATED = "admin_updated"


class AuditLog(db.Model):
    __tablename__ = "audit_logs"

    id = db.Column(BigIntId, primary_key=True)
    # Null for failed logins with an unknown email, and for CLI actions.
    admin_id = db.Column(
        db.Integer, db.ForeignKey("admins.id"), nullable=True, index=True
    )
    action = db.Column(db.String(50), nullable=False, index=True)
    target_type = db.Column(db.String(30), nullable=True)
    target_id = db.Column(db.String(64), nullable=True)
    # Extra context. Never passwords, tokens, TOTP secrets or full phones.
    details = db.Column(db.JSON, nullable=True)
    ip_address = db.Column(db.String(45), nullable=True)  # IPv6 fits in 45
    created_at = db.Column(
        db.DateTime(timezone=True), nullable=False, default=utcnow, index=True
    )

    def __repr__(self) -> str:
        return f"<AuditLog {self.action} admin={self.admin_id}>"


class AppendOnlyError(RuntimeError):
    pass


@event.listens_for(AuditLog, "before_update")
def _refuse_update(mapper, connection, target):
    raise AppendOnlyError("Audit log entries cannot be modified.")


@event.listens_for(AuditLog, "before_delete")
def _refuse_delete(mapper, connection, target):
    raise AppendOnlyError("Audit log entries cannot be deleted.")
