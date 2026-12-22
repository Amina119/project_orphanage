import pytest

from app import create_app
from app.extensions import db as _db


@pytest.fixture()
def app():
    """A fresh app with an empty in-memory SQLite database for each test."""
    app = create_app("testing")
    with app.app_context():
        _db.create_all()
        yield app
        _db.session.remove()
        _db.drop_all()


@pytest.fixture()
def client(app):
    return app.test_client()


@pytest.fixture()
def make_donation(client):
    """Create a donation through the API; optionally confirm it."""

    def _make(amount=1000, method="orange", phone="677123456", confirm=False):
        body = {"amount": amount, "method": method}
        if phone is not None:
            body["phone"] = phone
        res = client.post("/api/donations", json=body)
        assert res.status_code == 201, res.get_json()
        data = res.get_json()
        if confirm:
            pay = client.post(f"/api/donations/{data['reference']}/simulate-pay")
            assert pay.status_code == 200
            data = pay.get_json()
        return data

    return _make


# ---- Admin helpers (Step 6) ------------------------------------------------

PASSWORD = "correct-horse-battery"


@pytest.fixture()
def make_admin(app):
    """Create an admin directly in the database. With totp=True, 2FA is
    enabled and the plain secret is returned to compute valid codes."""
    import pyotp

    from app.models import Admin
    from app.utils.crypto import encrypt

    def _make(email="admin@example.com", role="admin", password=PASSWORD,
              totp=False, active=True):
        admin = Admin(email=email, role=role, is_active=active)
        admin.set_password(password)
        secret = None
        if totp:
            secret = pyotp.random_base32()
            admin.totp_secret = encrypt(secret)
            admin.totp_enabled = True
        _db.session.add(admin)
        _db.session.commit()
        return admin, secret

    return _make


@pytest.fixture()
def login(client, make_admin):
    """Create an admin of [role], log in, return (headers, tokens, admin)."""

    def _login(role="admin", email=None):
        admin, _ = make_admin(email=email or f"{role}@example.com", role=role)
        res = client.post("/api/admin/auth/login",
                          json={"email": admin.email, "password": PASSWORD})
        assert res.status_code == 200, res.get_json()
        tokens = res.get_json()
        headers = {"Authorization": f"Bearer {tokens['access_token']}"}
        return headers, tokens, admin

    return _login
