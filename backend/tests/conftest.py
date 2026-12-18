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
