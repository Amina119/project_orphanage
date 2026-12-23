"""Admin authentication: login, lockout, 2FA, tokens, logout, roles."""

from datetime import timedelta

import pyotp
import pytest
from flask_jwt_extended import create_access_token

from app import create_app
from app.extensions import db
from app.models import Admin, AuditLog
from tests.conftest import PASSWORD

GENERIC = "Email ou mot de passe incorrect."
LOCKED = "Compte bloqué pendant 15 minutes. Réessayez plus tard."
LOGIN = "/api/admin/auth/login"
ME = "/api/admin/auth/me"


def actions():
    return [e.action for e in db.session.execute(
        db.select(AuditLog).order_by(AuditLog.id)).scalars()]


# ---- Login -------------------------------------------------------------------


def test_login_success_returns_tokens_and_safe_admin(client, make_admin):
    make_admin()
    res = client.post(LOGIN, json={"email": " Admin@Example.com ", "password": PASSWORD})

    assert res.status_code == 200
    body = res.get_json()
    assert body["access_token"] and body["refresh_token"]
    assert body["admin"]["email"] == "admin@example.com"
    assert body["admin"]["role"] == "admin"
    text = res.get_data(as_text=True)
    assert "password" not in text and "totp_secret" not in text
    assert "login_success" in actions()


def test_wrong_password_and_unknown_email_same_message(client, make_admin):
    make_admin()
    wrong = client.post(LOGIN, json={"email": "admin@example.com", "password": "nope-nope-nope"})
    unknown = client.post(LOGIN, json={"email": "who@example.com", "password": "nope-nope-nope"})

    assert wrong.status_code == unknown.status_code == 401
    assert wrong.get_json() == unknown.get_json() == {"error": GENERIC}
    assert actions().count("login_failed") == 2


def test_inactive_admin_cannot_log_in(client, make_admin):
    make_admin(active=False)
    res = client.post(LOGIN, json={"email": "admin@example.com", "password": PASSWORD})
    assert res.status_code == 401
    assert res.get_json() == {"error": GENERIC}


def test_lockout_after_5_failures(client, make_admin):
    admin, _ = make_admin()
    codes = [client.post(LOGIN, json={"email": admin.email, "password": "bad-password-x"})
             .status_code for _ in range(5)]
    assert codes == [401, 401, 401, 401, 423]  # the 5th failure locks

    # Even the right password is refused while locked.
    res = client.post(LOGIN, json={"email": admin.email, "password": PASSWORD})
    assert res.status_code == 423
    assert res.get_json() == {"error": LOCKED}
    assert "account_locked" in actions()

    db.session.refresh(admin)
    assert admin.locked_until is not None

    # After the lock expires, the right password works again.
    admin.locked_until = admin.locked_until - timedelta(minutes=16)
    db.session.commit()
    assert client.post(LOGIN, json={"email": admin.email,
                                    "password": PASSWORD}).status_code == 200


def test_login_with_2fa(client, make_admin):
    admin, secret = make_admin(totp=True)

    first = client.post(LOGIN, json={"email": admin.email, "password": PASSWORD})
    assert first.status_code == 200
    assert first.get_json() == {"requires_2fa": True}

    code = pyotp.TOTP(secret).now()
    second = client.post(LOGIN, json={"email": admin.email, "password": PASSWORD,
                                      "totp_code": code})
    assert second.status_code == 200
    assert "access_token" in second.get_json()


def test_wrong_totp_code_is_refused_and_counted(client, make_admin):
    admin, secret = make_admin(totp=True)
    wrong = "000000" if pyotp.TOTP(secret).now() != "000000" else "111111"

    res = client.post(LOGIN, json={"email": admin.email, "password": PASSWORD,
                                   "totp_code": wrong})
    assert res.status_code == 401
    assert res.get_json() == {"error": "Code de vérification invalide."}
    db.session.refresh(admin)
    assert admin.failed_login_count == 1


def test_login_needs_email_and_password(client):
    res = client.post(LOGIN, json={"email": "a@b.c"})
    assert res.status_code == 400
    assert "password" in res.get_json()["fields"]


def test_login_is_rate_limited_per_ip():
    app = create_app("testing", {"RATELIMIT_ENABLED": True})
    with app.app_context():
        db.create_all()
        client = app.test_client()
        codes = [client.post(LOGIN, json={"email": "x@y.z", "password": "whatever-123"})
                 .status_code for _ in range(6)]
        db.session.remove()
        db.drop_all()
    assert codes[:5] == [401] * 5
    assert codes[5] == 429


# ---- 2FA setup ---------------------------------------------------------------


def test_2fa_setup_verify_disable(client, login):
    headers, _, admin = login()

    setup = client.post("/api/admin/auth/2fa/setup", headers=headers)
    assert setup.status_code == 200
    data = setup.get_json()
    assert data["provisioning_uri"].startswith("otpauth://totp/")
    assert data["qr_code_svg"].startswith("data:image/svg+xml;base64,")

    # Stored encrypted, and not active until verified.
    db.session.refresh(admin)
    assert admin.totp_secret != data["secret"]
    assert admin.totp_enabled is False

    totp = pyotp.TOTP(data["secret"])
    bad = client.post("/api/admin/auth/2fa/verify", headers=headers, json={"code": "12345"})
    assert bad.status_code == 400
    ok = client.post("/api/admin/auth/2fa/verify", headers=headers, json={"code": totp.now()})
    assert ok.get_json() == {"totp_enabled": True}

    # Now the password alone is not enough.
    res = client.post(LOGIN, json={"email": admin.email, "password": PASSWORD})
    assert res.get_json() == {"requires_2fa": True}

    off = client.post("/api/admin/auth/2fa/disable", headers=headers,
                      json={"password": PASSWORD, "code": totp.now()})
    assert off.get_json() == {"totp_enabled": False}
    assert {"2fa_setup_started", "2fa_enabled", "2fa_disabled"} <= set(actions())


# ---- Tokens ------------------------------------------------------------------


def test_missing_token_is_401(client):
    res = client.get(ME)
    assert res.status_code == 401
    assert res.get_json() == {"error": "Authentification requise."}


def test_garbage_token_is_401(client):
    res = client.get(ME, headers={"Authorization": "Bearer not.a.jwt"})
    assert res.status_code == 401


def test_expired_token_is_401(client, make_admin):
    admin, _ = make_admin()
    token = create_access_token(str(admin.id), expires_delta=timedelta(seconds=-5))
    res = client.get(ME, headers={"Authorization": f"Bearer {token}"})
    assert res.status_code == 401
    assert res.get_json() == {"error": "Votre session a expiré. Reconnectez-vous."}


def test_logout_revokes_access_and_refresh_tokens(client, login):
    headers, tokens, _ = login()
    assert client.get(ME, headers=headers).status_code == 200

    out = client.post("/api/admin/auth/logout", headers=headers,
                      json={"refresh_token": tokens["refresh_token"]})
    assert out.status_code == 200

    assert client.get(ME, headers=headers).status_code == 401
    refresh = client.post("/api/admin/auth/refresh",
                          headers={"Authorization": f"Bearer {tokens['refresh_token']}"})
    assert refresh.status_code == 401
    assert "logout" in actions()


def test_refresh_gives_a_new_access_token(client, login):
    _, tokens, _ = login()
    res = client.post("/api/admin/auth/refresh",
                      headers={"Authorization": f"Bearer {tokens['refresh_token']}"})
    assert res.status_code == 200
    new = res.get_json()["access_token"]
    assert client.get(ME, headers={"Authorization": f"Bearer {new}"}).status_code == 200


def test_refresh_token_cannot_be_used_as_access_token(client, login):
    _, tokens, _ = login()
    res = client.get(ME, headers={"Authorization": f"Bearer {tokens['refresh_token']}"})
    assert res.status_code == 401


def test_deactivated_admin_token_stops_working(client, login):
    headers, _, admin = login()
    admin = db.session.get(Admin, admin.id)
    admin.is_active = False
    db.session.commit()
    assert client.get(ME, headers=headers).status_code == 401


# ---- Roles -------------------------------------------------------------------


@pytest.mark.parametrize("method, url, body", [
    ("patch", "/api/admin/donations/1/hide-name", None),
    ("patch", "/api/admin/donations/1/unhide-name", None),
    ("put", "/api/admin/settings", {"daily_goal": 60000}),
    ("get", "/api/admin/audit-logs", None),
    ("get", "/api/admin/admins", None),
    ("post", "/api/admin/admins", {"email": "x@y.zz", "password": "long-enough-1",
                                   "role": "viewer"}),
    ("patch", "/api/admin/admins/1", {"role": "admin"}),
])
def test_viewer_gets_403_on_admin_routes(client, login, method, url, body):
    headers, _, _ = login(role="viewer")
    res = getattr(client, method)(url, headers=headers, json=body)
    assert res.status_code == 403
    assert res.get_json() == {"error": "Vous n'avez pas les droits pour cette action."}


@pytest.mark.parametrize("url", [
    "/api/admin/auth/me", "/api/admin/donations", "/api/admin/stats",
    "/api/admin/settings",
])
def test_viewer_can_read(client, login, url):
    headers, _, _ = login(role="viewer")
    assert client.get(url, headers=headers).status_code == 200


def test_security_headers(client):
    res = client.get("/api/health")
    assert res.headers["X-Content-Type-Options"] == "nosniff"
    assert res.headers["X-Frame-Options"] == "DENY"
    assert res.headers["Referrer-Policy"] == "no-referrer"
    assert client.get(ME).headers["Cache-Control"] == "no-store"
