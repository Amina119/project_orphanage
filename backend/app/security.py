"""JWT setup, role checks and security headers.

- Every protected route uses @roles_required(...). It needs a valid access
  token that is not revoked, for an admin that still exists and is active.
- Roles are read from the DATABASE on each request (not trusted from the
  token), so demoting or deactivating an admin takes effect immediately.
"""

from datetime import datetime, timezone
from functools import wraps

from flask import Flask, jsonify, request
from flask_jwt_extended import current_user, jwt_required

from app.errors import ApiError
from app.extensions import db, jwt
from app.models import Admin, AdminRole, TokenBlocklist

MSG_UNAUTHORIZED = "Authentification requise."
MSG_TOKEN_EXPIRED = "Votre session a expiré. Reconnectez-vous."
MSG_TOKEN_INVALID = "Jeton d'authentification invalide."
MSG_TOKEN_REVOKED = "Cette session a été fermée. Reconnectez-vous."
MSG_FORBIDDEN = "Vous n'avez pas les droits pour cette action."


def _error(message: str, status: int):
    return jsonify({"error": message}), status


def register_jwt(app: Flask) -> None:
    jwt.init_app(app)

    @jwt.user_lookup_loader
    def load_admin(_header, payload) -> Admin | None:
        # None (deleted or deactivated admin) → 401 via user_lookup_error.
        admin = db.session.get(Admin, int(payload["sub"]))
        return admin if admin is not None and admin.is_active else None

    @jwt.token_in_blocklist_loader
    def is_revoked(_header, payload) -> bool:
        return (
            db.session.execute(
                db.select(TokenBlocklist.id).filter_by(jti=payload["jti"])
            ).first()
            is not None
        )

    @jwt.unauthorized_loader
    def missing_token(_reason):
        return _error(MSG_UNAUTHORIZED, 401)

    @jwt.invalid_token_loader
    def invalid_token(_reason):
        return _error(MSG_TOKEN_INVALID, 401)

    @jwt.expired_token_loader
    def expired_token(_header, _payload):
        return _error(MSG_TOKEN_EXPIRED, 401)

    @jwt.revoked_token_loader
    def revoked_token(_header, _payload):
        return _error(MSG_TOKEN_REVOKED, 401)

    @jwt.user_lookup_error_loader
    def unknown_admin(_header, _payload):
        return _error(MSG_UNAUTHORIZED, 401)


def roles_required(*roles: str, refresh: bool = False):
    """Valid token + one of [roles]. No roles given = any admin role."""
    allowed = set(roles) or {r.value for r in AdminRole}

    def decorator(fn):
        @wraps(fn)
        @jwt_required(refresh=refresh)
        def wrapper(*args, **kwargs):
            if current_user.role not in allowed:
                raise ApiError(MSG_FORBIDDEN, 403)
            return fn(*args, **kwargs)

        return wrapper

    return decorator


#: Read access: admins and viewers.
any_admin = roles_required()
#: Write access: admins only.
admin_only = roles_required(AdminRole.ADMIN.value)


def revoke_token(jti: str, expires: int) -> None:
    """Add a token to the blocklist (caller commits)."""
    db.session.add(
        TokenBlocklist(
            jti=jti, expires_at=datetime.fromtimestamp(expires, tz=timezone.utc)
        )
    )


def register_security_headers(app: Flask) -> None:
    """Basic hardening headers on every response."""

    @app.after_request
    def add_headers(response):
        response.headers.setdefault("X-Content-Type-Options", "nosniff")
        response.headers.setdefault("X-Frame-Options", "DENY")
        response.headers.setdefault("Referrer-Policy", "no-referrer")
        # Admin data must never be cached by a browser or proxy.
        if request.path.startswith("/api/admin"):
            response.headers["Cache-Control"] = "no-store"
        return response
