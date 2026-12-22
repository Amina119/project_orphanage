import pytest

from app import create_app
from app.extensions import db as _db


def test_status_of_pending_then_confirmed(client, make_donation):
    d = make_donation(amount=2000, phone="677123456")

    res = client.get(f"/api/donations/{d['reference']}/status")
    assert res.status_code == 200
    assert res.get_json() == {"reference": d["reference"], "status": "pending"}

    client.post(f"/api/donations/{d['reference']}/simulate-pay")
    res = client.get(f"/api/donations/{d['reference']}/status")
    assert res.get_json()["status"] == "confirmed"


def test_status_reveals_nothing_private(client, make_donation):
    d = make_donation(amount=2000, phone="677123456", confirm=True)
    client.patch(f"/api/donations/{d['id']}/donor", json={"donor_name": "Awa"})

    res = client.get(f"/api/donations/{d['reference']}/status")
    body = res.get_data(as_text=True)
    assert set(res.get_json()) == {"reference", "status"}
    for secret in ("677123456", "2000", "Awa"):
        assert secret not in body


def test_status_unknown_reference(client):
    res = client.get("/api/donations/DON-unknown/status")
    assert res.status_code == 404
    assert res.get_json() == {"error": "Don introuvable."}


@pytest.fixture()
def limited_client():
    """An app with rate limiting ON and a small limit, for speed."""
    app = create_app(
        "testing", {"RATELIMIT_ENABLED": True, "DONATION_RATE_LIMIT": "3 per minute"}
    )
    with app.app_context():
        _db.create_all()
        yield app.test_client()
        _db.session.remove()
        _db.drop_all()


def test_create_donation_is_rate_limited(limited_client):
    body = {"amount": 1000, "method": "paypal"}
    for _ in range(3):
        assert limited_client.post("/api/donations", json=body).status_code == 201

    res = limited_client.post("/api/donations", json=body)
    assert res.status_code == 429
    assert res.get_json() == {
        "error": "Trop de tentatives. Patientez une minute avant de réessayer."
    }
    assert "Retry-After" in res.headers

    # Other endpoints are not limited.
    assert limited_client.get("/api/stats/today").status_code == 200


def test_limit_is_per_ip(limited_client):
    body = {"amount": 1000, "method": "paypal"}
    for _ in range(3):
        limited_client.post("/api/donations", json=body)
    other = limited_client.post(
        "/api/donations", json=body, environ_base={"REMOTE_ADDR": "10.0.0.2"}
    )
    assert other.status_code == 201
