from app.extensions import db
from app.models import DailyTotal, Donation
from app.services import donation_service
from app.utils.time import business_date


def _today_total():
    return db.session.execute(
        db.select(DailyTotal).filter_by(date=business_date())
    ).scalar_one_or_none()


def test_confirming_updates_daily_total(client, make_donation):
    first = make_donation(amount=1500)
    second = make_donation(amount=2500)
    assert _today_total() is None  # pending donations count for nothing

    for d in (first, second):
        res = client.post(f"/api/donations/{d['reference']}/simulate-pay")
        assert res.status_code == 200
        assert res.get_json()["status"] == "confirmed"

    total = _today_total()
    assert total.total_amount == 4000
    assert total.donor_count == 2
    assert db.session.get(Donation, first["id"]).confirmed_at is not None


def test_confirming_twice_counts_once(client, make_donation):
    d = make_donation(amount=3000)
    for _ in range(3):
        res = client.post(f"/api/donations/{d['reference']}/simulate-pay")
        assert res.status_code == 200

    # Calling the service directly (as a retried webhook would) changes nothing.
    donation_service.confirm_donation(d["reference"])

    total = _today_total()
    assert total.total_amount == 3000
    assert total.donor_count == 1


def test_failed_donation_cannot_be_confirmed(client, make_donation):
    d = make_donation()
    donation = db.session.get(Donation, d["id"])
    donation.status = "failed"
    db.session.commit()

    res = client.post(f"/api/donations/{d['reference']}/simulate-pay")
    assert res.status_code == 409
    assert _today_total() is None


def test_simulate_pay_unknown_reference(client):
    res = client.post("/api/donations/DON-doesnotexist/simulate-pay")
    assert res.status_code == 404


def test_simulate_pay_disabled_with_real_provider(app, client, make_donation):
    d = make_donation()
    app.config["PAYMENT_PROVIDER"] = "campay"
    res = client.post(f"/api/donations/{d['reference']}/simulate-pay")
    assert res.status_code == 404
