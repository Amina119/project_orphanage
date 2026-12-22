"""Admin user. Only a password hash is stored, never the password itself:
if the database leaks, the attacker cannot read the passwords."""

import enum
from datetime import datetime

import sqlalchemy as sa
from werkzeug.security import check_password_hash, generate_password_hash

from app.extensions import db
from app.utils.time import as_utc, utcnow


class AdminRole(str, enum.Enum):
    ADMIN = "admin"  # reads and changes everything
    VIEWER = "viewer"  # reads only


class Admin(db.Model):
    __tablename__ = "admins"

    id = db.Column(db.Integer, primary_key=True)
    email = db.Column(db.String(255), nullable=False, unique=True)
    password_hash = db.Column(db.String(255), nullable=False)
    created_at = db.Column(db.DateTime(timezone=True), nullable=False, default=utcnow)

    # ---- Step 6 ------------------------------------------------------------
    # server_default values fill rows that existed before the migration.
    role = db.Column(
        db.String(10),
        nullable=False,
        default=AdminRole.VIEWER.value,
        server_default=AdminRole.VIEWER.value,
    )
    is_active = db.Column(
        db.Boolean, nullable=False, default=True, server_default=sa.true()
    )

    # TOTP secret, ENCRYPTED with TOTP_ENCRYPTION_KEY (see app/utils/crypto.py).
    # Set by /2fa/setup; 2FA only counts once totp_enabled is true.
    totp_secret = db.Column(db.String(255), nullable=True)
    totp_enabled = db.Column(
        db.Boolean, nullable=False, default=False, server_default=sa.false()
    )

    # Brute-force protection.
    failed_login_count = db.Column(
        db.Integer, nullable=False, default=0, server_default="0"
    )
    locked_until = db.Column(db.DateTime(timezone=True), nullable=True)
    last_login_at = db.Column(db.DateTime(timezone=True), nullable=True)

    def set_password(self, password: str) -> None:
        self.password_hash = generate_password_hash(password)

    def check_password(self, password: str) -> bool:
        return check_password_hash(self.password_hash, password)

    @property
    def is_admin(self) -> bool:
        return self.role == AdminRole.ADMIN.value

    def is_locked(self, now: datetime | None = None) -> bool:
        if self.locked_until is None:
            return False
        return as_utc(self.locked_until) > (now or utcnow())

    def __repr__(self) -> str:
        return f"<Admin {self.email} {self.role}>"
