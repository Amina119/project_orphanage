import pytest

from app.extensions import db
from app.models import Donation


def test_create_valid_donation(client):
    res = client.post(
        "/api/donations",
        json={"amount": 5000, "method": "mtn", "phone": "+237 677 12 34 56"},
    )
    assert res.status_code == 201
    body = res.get_json()
    assert body["status"] == "pending"
    assert body["reference"].startswith("DON-")
    assert set(body) == {"id", "reference", "status"}

    donation = db.session.get(Donation, body["id"])
    assert donation.phone == "237677123456"  # normalised
    assert donation.amount == 5000
    assert donation.currency == "XAF"
    assert donation.confirmed_at is None


def test_paypal_does_not_need_a_phone(client):
    res = client.post("/api/donations", json={"amount": 1000, "method": "PayPal"})
    assert res.status_code == 201
    assert db.session.get(Donation, res.get_json()["id"]).method == "paypal"


def test_references_are_unique(make_donation):
    refs = {make_donation()["reference"] for _ in range(20)}
    assert len(refs) == 20


@pytest.mark.parametrize(
    "body, field",
    [
        ({"method": "orange", "phone": "677123456"}, "amount"),  # missing
        ({"amount": 99, "method": "orange", "phone": "677123456"}, "amount"),
        ({"amount": 5_000_001, "method": "orange", "phone": "677123456"}, "amount"),
        ({"amount": 1000.5, "method": "orange", "phone": "677123456"}, "amount"),
        ({"amount": "1000", "method": "orange", "phone": "677123456"}, "amount"),
        ({"amount": True, "method": "orange", "phone": "677123456"}, "amount"),
        ({"amount": 1000, "method": "wave", "phone": "677123456"}, "method"),
        ({"amount": 1000, "method": "orange"}, "phone"),  # required for mobile money
        ({"amount": 1000, "method": "mtn", "phone": "777123456"}, "phone"),  # not 6...
        ({"amount": 1000, "method": "mtn", "phone": "67712345"}, "phone"),  # 8 digits
        ({"amount": 1000, "method": "mtn", "phone": "+33677123456"}, "phone"),
    ],
)
def test_invalid_inputs_return_400_with_field_errors(client, body, field):
    res = client.post("/api/donations", json=body)
    assert res.status_code == 400
    data = res.get_json()
    assert data["error"] == "Données invalides."
    assert field in data["fields"]
    assert db.session.query(Donation).count() == 0


def test_amount_limits_are_inclusive(client):
    for amount in (100, 5_000_000):
        res = client.post("/api/donations", json={"amount": amount, "method": "paypal"})
        assert res.status_code == 201


def test_body_must_be_json(client):
    res = client.post("/api/donations", data="not json")
    assert res.status_code == 400
    assert "error" in res.get_json()


def test_errors_are_json_not_html(client):
    assert client.get("/api/unknown").get_json() == {"error": "Ressource introuvable."}
    res = client.delete("/api/donations")
    assert res.status_code == 405
    assert "error" in res.get_json()
