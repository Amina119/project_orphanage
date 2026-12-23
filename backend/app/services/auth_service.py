"""Admin login, lockout and two-factor authentication (TOTP).

Login rules:
- One generic message for an unknown email, a wrong password or an inactive
  account, so an attacker cannot learn which emails exist.
- A locked account gets its own answer (423 + ACCOUNT_LOCKED) so the admin
  knows to wait instead of retrying. Trade-off: after 5 failures, an
  attacker learns that the email exists; the lock still stops guessing.
- 5 failed attempts → the account is locked for 15 minutes.
- With 2FA enabled, the password alone is not enough: the first call
  answers {requires_2fa: true}, and the app sends the same request again
  with the 6-digit code from Google Authenticator.
"""

import base64
import re

import pyotp
import qrcode
import qrcode.image.svg
from flask import current_app
from werkzeug.security import check_password_hash, generate_password_hash

from app.errors import ApiError
from app.extensions import db
from app.models import Admin, AuditAction
from app.services import audit_service
from app.utils.crypto import decrypt, encrypt
from app.utils.time import utcnow

GENERIC_LOGIN_ERROR = "Email ou mot de passe incorrect."
INVALID_TOTP = "Code de vérification invalide."
ACCOUNT_LOCKED = "Compte bloqué pendant 15 minutes. Réessayez plus tard."

# Hash checked when the email is unknown, so the answer takes as long as
# for a real account (no timing difference revealing which emails exist).
_DUMMY_HASH = generate_password_hash("timing-equaliser-not-a-real-password")


def normalize_email(email: str) -> str:
    return email.strip().lower()


def find_by_email(email: str) -> Admin | None:
    return db.session.execute(
        db.select(Admin).filter_by(email=normalize_email(email))
    ).scalar_one_or_none()


def _register_failure(admin: Admin, reason: str) -> bool:
    """Count a failed attempt; lock the account at the limit. Commits.
    Returns True if this failure locked the account."""
    cfg = current_app.config
    admin.failed_login_count += 1
    audit_service.record(
        AuditAction.LOGIN_FAILED,
        admin_id=admin.id,
        target_type="admin",
        target_id=admin.id,
        details={"reason": reason, "failed_count": admin.failed_login_count},
    )
    if admin.failed_login_count >= cfg["LOGIN_MAX_FAILURES"]:
        admin.locked_until = utcnow() + cfg["LOGIN_LOCK_DURATION"]
        admin.failed_login_count = 0
        audit_service.record(
            AuditAction.ACCOUNT_LOCKED,
            admin_id=admin.id,
            target_type="admin",
            target_id=admin.id,
            details={"minutes": int(cfg["LOGIN_LOCK_DURATION"].total_seconds() // 60)},
        )
        db.session.commit()
        return True
    db.session.commit()
    return False


def authenticate(email: str, password: str, totp_code: str | None) -> Admin | None:
    """Check the credentials.

    Returns the admin on success, None when the password is right but a
    2FA code is still needed. Raises ApiError(401) otherwise.
    """
    admin = find_by_email(email)

    if admin is None:
        check_password_hash(_DUMMY_HASH, password)  # same duration as a real check
        audit_service.record(
            AuditAction.LOGIN_FAILED,
            details={"reason": "unknown_email", "email": normalize_email(email)},
            commit=True,
        )
        raise ApiError(GENERIC_LOGIN_ERROR, 401)

    if admin.is_locked():
        # Not counted again (the lock would never end), but recorded.
        audit_service.record(
            AuditAction.LOGIN_FAILED,
            admin_id=admin.id,
            target_type="admin",
            target_id=admin.id,
            details={"reason": "locked"},
            commit=True,
        )
        raise ApiError(ACCOUNT_LOCKED, 423)

    if not admin.check_password(password):
        if _register_failure(admin, "wrong_password"):
            raise ApiError(ACCOUNT_LOCKED, 423)
        raise ApiError(GENERIC_LOGIN_ERROR, 401)

    if not admin.is_active:
        audit_service.record(
            AuditAction.LOGIN_FAILED,
            admin_id=admin.id,
            target_type="admin",
            target_id=admin.id,
            details={"reason": "inactive"},
            commit=True,
        )
        raise ApiError(GENERIC_LOGIN_ERROR, 401)

    if admin.totp_enabled:
        if not totp_code:
            return None  # password OK: ask for the code (not a failure)
        if not verify_totp(admin, totp_code):
            if _register_failure(admin, "wrong_totp"):
                raise ApiError(ACCOUNT_LOCKED, 423)
            raise ApiError(INVALID_TOTP, 401)

    admin.failed_login_count = 0
    admin.locked_until = None
    admin.last_login_at = utcnow()
    audit_service.record(
        AuditAction.LOGIN_SUCCESS, admin_id=admin.id, target_type="admin",
        target_id=admin.id,
    )
    db.session.commit()
    return admin


# ---- TOTP (Google Authenticator) -----------------------------------------

_CODE_RE = re.compile(r"^\d{6}$")


def verify_totp(admin: Admin, code: str) -> bool:
    """Checks a 6-digit code. Accepts the previous/next 30-second window
    to tolerate a phone clock slightly off."""
    code = (code or "").replace(" ", "")
    if not admin.totp_secret or not _CODE_RE.match(code):
        return False
    return pyotp.TOTP(decrypt(admin.totp_secret)).verify(code, valid_window=1)


def start_totp_setup(admin: Admin) -> dict:
    """Creates a new secret (stored encrypted, NOT yet enabled) and returns
    what the authenticator app needs. Calling it again replaces the secret."""
    if admin.totp_enabled:
        raise ApiError("La double authentification est déjà activée.", 409)
    secret = pyotp.random_base32()
    admin.totp_secret = encrypt(secret)
    uri = pyotp.TOTP(secret).provisioning_uri(
        name=admin.email, issuer_name=current_app.config["TOTP_ISSUER"]
    )
    audit_service.record(
        AuditAction.TWO_FA_SETUP_STARTED, admin_id=admin.id,
        target_type="admin", target_id=admin.id,
    )
    db.session.commit()
    return {
        "secret": secret,  # for manual entry in the app
        "provisioning_uri": uri,
        "qr_code_svg": _qr_svg_data_uri(uri),
    }


def confirm_totp_setup(admin: Admin, code: str) -> None:
    if admin.totp_enabled:
        raise ApiError("La double authentification est déjà activée.", 409)
    if not admin.totp_secret:
        raise ApiError("Lancez d'abord la configuration (2fa/setup).", 409)
    if not verify_totp(admin, code):
        raise ApiError(INVALID_TOTP, 400)
    admin.totp_enabled = True
    audit_service.record(
        AuditAction.TWO_FA_ENABLED, admin_id=admin.id, target_type="admin",
        target_id=admin.id,
    )
    db.session.commit()


def disable_totp(admin: Admin, password: str, code: str) -> None:
    """Needs the password AND a valid code: a stolen session alone cannot
    remove the second factor."""
    if not admin.totp_enabled:
        raise ApiError("La double authentification n'est pas activée.", 409)
    if not admin.check_password(password) or not verify_totp(admin, code):
        raise ApiError("Mot de passe ou code de vérification incorrect.", 400)
    admin.totp_enabled = False
    admin.totp_secret = None
    audit_service.record(
        AuditAction.TWO_FA_DISABLED, admin_id=admin.id, target_type="admin",
        target_id=admin.id,
    )
    db.session.commit()


def _qr_svg_data_uri(uri: str) -> str:
    """QR code as an SVG data URI, displayable directly in an <img>/Image."""
    image = qrcode.make(uri, image_factory=qrcode.image.svg.SvgPathImage)
    svg = image.to_string()
    return "data:image/svg+xml;base64," + base64.b64encode(svg).decode()
