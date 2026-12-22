"""Admin donations, export, stats, settings, audit log and admin accounts."""

import csv
import io
from datetime import date, timedelta

import pytest

from app.extensions import db
from app.models import AuditLog, Donation
from app.models.audit_log import AppendOnlyError
from app.utils.time import business_date, utcnow


@pytest.fixture()
def donations(make_donation):
    """5 confirmed (orange 1000, mtn 2000, paypal 3000, orange 4000,
    mtn 5000) and 1 pending donation."""
    out = []
    for amount, method in [(1000, "orange"), (2000, "mtn"), (3000, "paypal"),
                           (4000, "orange"), (5000, "mtn")]:
        phone = None if method == "paypal" else "677123445"
        out.append(make_donation(amount=amount, method=method, phone=phone, confirm=True))
    out.append(make_donation(amount=9000, method="orange", phone="699887766"))
    return out


def actions():
    return [e.action for e in db.session.execute(db.select(AuditLog)).scalars()]


# ---- Donations list --------------------------------------------------------


def test_list_masks_phones_and_shows_real_names(client, login, donations):
    headers, _, _ = login()
    d = donations[0]
    client.patch(f"/api/donations/{d['id']}/donor", json={"donor_name": "Awa Bello"})
    client.patch(f"/api/donations/{d['id']}/donor", json={"is_anonymous": True})
    # Simulate a donor who gave a name then chose anonymity: the admin still
    # sees the name with the anonymous flag.
    donation = db.session.get(Donation, d["id"])
    donation.donor_name = "Awa Bello"
    db.session.commit()

    res = client.get("/api/admin/donations", headers=headers)
    assert res.status_code == 200
    items = res.get_json()["items"]
    assert len(items) == 6
    awa = next(i for i in items if i["id"] == d["id"])
    assert awa["donor_name"] == "Awa Bello"
    assert awa["anonymous"] is True
    assert awa["public_name"] == "Anonyme"
    assert awa["phone"] == "6XX XX XX 45"

    text = res.get_data(as_text=True)
    assert "677123445" not in text and "699887766" not in text


def test_filters(client, login, donations):
    headers, _, _ = login()

    def ids(query):
        res = client.get(f"/api/admin/donations?{query}", headers=headers)
        assert res.status_code == 200, res.get_json()
        return sorted(i["amount"] for i in res.get_json()["items"])

    today = business_date().isoformat()
    assert ids("status=pending") == [9000]
    assert ids("method=mtn") == [2000, 5000]
    assert ids("min_amount=2000&max_amount=4000") == [2000, 3000, 4000]
    assert ids(f"date_from={today}&date_to={today}") == [1000, 2000, 3000, 4000, 5000, 9000]
    tomorrow = (business_date() + timedelta(days=1)).isoformat()
    assert ids(f"date_from={tomorrow}") == []
    assert ids(f"reference={donations[2]['reference']}") == [3000]


def test_invalid_filters(client, login):
    headers, _, _ = login()
    for query in ("status=lost", "method=wave", "date_from=21-12-2026",
                  "min_amount=500&max_amount=100", "date_from=2026-12-10&date_to=2026-12-01"):
        assert client.get(f"/api/admin/donations?{query}", headers=headers).status_code == 400


def test_cursor_pagination_and_limit_cap(client, login, donations):
    headers, _, _ = login()
    page1 = client.get("/api/admin/donations?limit=4", headers=headers).get_json()
    assert len(page1["items"]) == 4
    page2 = client.get(f"/api/admin/donations?limit=4&before={page1['next_before']}",
                       headers=headers).get_json()
    assert len(page2["items"]) == 2
    assert page2["next_before"] is None
    all_ids = [i["id"] for i in page1["items"] + page2["items"]]
    assert all_ids == sorted(all_ids, reverse=True) and len(set(all_ids)) == 6

    # limit is capped at 100, not rejected
    assert client.get("/api/admin/donations?limit=5000", headers=headers).status_code == 200


def test_detail(client, login, donations):
    headers, _, _ = login()
    res = client.get(f"/api/admin/donations/{donations[0]['id']}", headers=headers)
    assert res.get_json()["phone"] == "6XX XX XX 45"
    assert client.get("/api/admin/donations/99999", headers=headers).status_code == 404


# ---- Hide name -----------------------------------------------------------------


def test_hide_name_shows_anonyme_publicly(client, login, donations):
    headers, _, admin = login()
    d = donations[0]
    client.patch(f"/api/donations/{d['id']}/donor", json={"donor_name": "Nom Choquant"})

    res = client.patch(f"/api/admin/donations/{d['id']}/hide-name", headers=headers)
    assert res.status_code == 200
    assert res.get_json()["name_hidden"] is True
    assert res.get_json()["hidden_by_admin_id"] == admin.id

    public = client.get("/api/donations?limit=50").get_json()["items"]
    shown = next(i for i in public if i["id"] == d["id"])
    assert shown["display_name"] == "Anonyme"
    assert "Nom Choquant" not in client.get("/api/donations?limit=50").get_data(as_text=True)
    # The donation still exists and still counts.
    assert db.session.get(Donation, d["id"]) is not None
    assert client.get("/api/stats/today").get_json()["total_amount"] == 15000

    client.patch(f"/api/admin/donations/{d['id']}/unhide-name", headers=headers)
    public = client.get("/api/donations?limit=50").get_json()["items"]
    assert next(i for i in public if i["id"] == d["id"])["display_name"] == "Nom Choquant"
    assert {"name_hidden", "name_unhidden"} <= set(actions())


# ---- CSV export -----------------------------------------------------------------


def _read_csv(res):
    text = res.get_data(as_text=True).lstrip("\ufeff")
    return list(csv.reader(io.StringIO(text)))


def test_csv_export(client, login, donations):
    headers, _, _ = login(role="viewer")  # export is a read action
    today = business_date().isoformat()
    res = client.get(f"/api/admin/donations/export.csv?date_from={today}&date_to={today}",
                     headers=headers)

    assert res.status_code == 200
    assert res.mimetype == "text/csv"
    assert "attachment" in res.headers["Content-Disposition"]
    rows = _read_csv(res)
    assert rows[0] == ["id", "reference", "created_at", "confirmed_at", "amount",
                       "currency", "method", "status", "phone", "donor_name",
                       "anonymous", "name_hidden"]
    assert len(rows) == 7
    phones = {r[8] for r in rows[1:]}
    assert phones == {"6XX XX XX 45", "6XX XX XX 66", ""}
    assert "677123445" not in res.get_data(as_text=True)
    assert "csv_export" in actions()


def test_csv_export_is_limited_to_one_year(client, login):
    headers, _, _ = login()
    url = "/api/admin/donations/export.csv"
    too_long = client.get(f"{url}?date_from=2025-01-01&date_to=2026-06-01", headers=headers)
    assert too_long.status_code == 400
    assert "1 an" in too_long.get_json()["fields"]["date_to"][0]
    missing = client.get(url, headers=headers)
    assert missing.status_code == 400
    one_year = client.get(f"{url}?date_from=2025-01-01&date_to=2025-12-31", headers=headers)
    assert one_year.status_code == 200


def test_csv_neutralises_formulas(client, login, make_donation):
    headers, _, _ = login()
    d = make_donation(confirm=True)
    donation = db.session.get(Donation, d["id"])
    donation.donor_name = "-Awa"  # a hyphen is a valid first character
    db.session.commit()
    today = business_date().isoformat()
    rows = _read_csv(client.get(
        f"/api/admin/donations/export.csv?date_from={today}&date_to={today}",
        headers=headers))
    assert rows[1][9] == "'-Awa"


# ---- Stats ---------------------------------------------------------------------


def test_stats_match_the_data(client, login, donations):
    headers, _, _ = login()
    s = client.get("/api/admin/stats", headers=headers).get_json()

    assert s["today"] == {"date": business_date().isoformat(),
                          "total_amount": 15000, "donor_count": 5}
    assert s["yesterday"]["total_amount"] == 0
    assert s["this_month"]["total_amount"] == 15000
    assert s["all_time"] == {"total_amount": 15000, "donor_count": 5}
    assert s["by_method_this_month"] == {
        "orange": {"total_amount": 5000, "donor_count": 2},
        "mtn": {"total_amount": 7000, "donor_count": 2},
        "paypal": {"total_amount": 3000, "donor_count": 1},
    }
    days = s["last_30_days"]
    assert len(days) == 30
    assert days[-1]["date"] == business_date().isoformat()
    assert days[-1]["total_amount"] == 15000
    assert sum(d["total_amount"] for d in days[:-1]) == 0


def test_rebuild_daily_totals_matches(app, client, login, donations):
    headers, _, _ = login()
    before = client.get("/api/admin/stats", headers=headers).get_json()
    result = app.test_cli_runner().invoke(args=["rebuild-daily-totals"])
    assert "from 5 confirmed" in result.output
    after = client.get("/api/admin/stats", headers=headers).get_json()
    assert after == before


# ---- Settings ---------------------------------------------------------------------


def test_settings_read_and_update(client, login):
    headers, _, _ = login()
    assert client.get("/api/admin/settings", headers=headers).get_json() == {"daily_goal": 50000}

    res = client.put("/api/admin/settings", headers=headers, json={"daily_goal": 75000})
    assert res.get_json() == {"daily_goal": 75000}
    assert client.get("/api/stats/today").get_json()["daily_goal"] == 75000

    for bad in (999, 100_000_001, "75000", 75000.5):
        assert client.put("/api/admin/settings", headers=headers,
                          json={"daily_goal": bad}).status_code == 400
    entry = db.session.execute(
        db.select(AuditLog).filter_by(action="settings_changed")).scalar_one()
    assert entry.details == {"daily_goal": {"before": 50000, "after": 75000}}
    assert entry.ip_address == "127.0.0.1"


# ---- Audit log ------------------------------------------------------------------------


def test_audit_log_list_and_filters(client, login, make_admin):
    headers, _, admin = login()
    client.post("/api/admin/auth/login", json={"email": "admin@example.com",
                                                "password": "wrong-password"})
    res = client.get("/api/admin/audit-logs?action=login_failed", headers=headers)
    items = res.get_json()["items"]
    assert len(items) == 1 and items[0]["admin_id"] == admin.id
    assert items[0]["ip_address"] == "127.0.0.1"
    everything = client.get(f"/api/admin/audit-logs?admin_id={admin.id}",
                            headers=headers).get_json()["items"]
    assert {"login_success", "login_failed"} <= {i["action"] for i in everything}


def test_audit_log_is_append_only(app, login):
    login()
    entry = db.session.execute(db.select(AuditLog)).scalars().first()
    entry.action = "tampered"
    with pytest.raises(AppendOnlyError):
        db.session.commit()
    db.session.rollback()
    db.session.delete(db.session.execute(db.select(AuditLog)).scalars().first())
    with pytest.raises(AppendOnlyError):
        db.session.commit()
    db.session.rollback()


# ---- Admin accounts ----------------------------------------------------------------------


def test_create_list_and_update_admins(client, login):
    headers, _, me = login()

    created = client.post("/api/admin/admins", headers=headers, json={
        "email": "New@Example.com", "password": "long-enough-pass", "role": "viewer"})
    assert created.status_code == 201
    new = created.get_json()
    assert new["email"] == "new@example.com" and new["role"] == "viewer"
    assert "password" not in created.get_data(as_text=True)

    dup = client.post("/api/admin/admins", headers=headers, json={
        "email": "new@example.com", "password": "long-enough-pass", "role": "viewer"})
    assert dup.status_code == 409
    short = client.post("/api/admin/admins", headers=headers, json={
        "email": "b@example.com", "password": "short", "role": "viewer"})
    assert short.status_code == 400

    listing = client.get("/api/admin/admins", headers=headers).get_json()["items"]
    assert [a["email"] for a in listing] == ["admin@example.com", "new@example.com"]

    promoted = client.patch(f"/api/admin/admins/{new['id']}", headers=headers,
                            json={"role": "admin"})
    assert promoted.get_json()["role"] == "admin"
    off = client.patch(f"/api/admin/admins/{new['id']}", headers=headers,
                       json={"is_active": False})
    assert off.get_json()["is_active"] is False

    # Not on yourself.
    assert client.patch(f"/api/admin/admins/{me.id}", headers=headers,
                        json={"is_active": False}).status_code == 400
    assert client.patch(f"/api/admin/admins/{me.id}", headers=headers,
                        json={"role": "viewer"}).status_code == 400
    assert {"admin_created", "admin_updated"} <= set(actions())


def test_cli_create_admin_and_reset_2fa(app, make_admin):
    runner = app.test_cli_runner()
    result = runner.invoke(args=["create-admin", "--email", "cli@example.com",
                                 "--password", "long-enough-pass", "--role", "viewer"])
    assert result.exit_code == 0, result.output
    weak = runner.invoke(args=["create-admin", "--email", "w@example.com",
                               "--password", "short", "--role", "viewer"])
    assert weak.exit_code != 0

    admin, _ = make_admin(email="lost@example.com", totp=True)
    runner.invoke(args=["reset-admin-2fa", "lost@example.com"])
    db.session.refresh(admin)
    assert admin.totp_enabled is False and admin.totp_secret is None

    runner.invoke(args=["deactivate-admin", "lost@example.com"])
    db.session.refresh(admin)
    assert admin.is_active is False


def test_seed_creates_admin_and_viewer(app):
    result = app.test_cli_runner().invoke(args=["seed"])
    assert "admin@example.com" in result.output and "viewer@example.com" in result.output
    from app.services.auth_service import find_by_email
    assert find_by_email("viewer@example.com").role == "viewer"


def test_prune_token_blocklist(app, client, login):
    headers, _, _ = login()
    client.post("/api/admin/auth/logout", headers=headers)
    from app.models import TokenBlocklist
    entry = db.session.execute(db.select(TokenBlocklist)).scalar_one()
    entry.expires_at = utcnow() - timedelta(minutes=1)
    db.session.commit()
    result = app.test_cli_runner().invoke(args=["prune-token-blocklist"])
    assert "Removed 1" in result.output


def test_dates_are_cameroon_days(app):
    # Guard for the helper used by the date filters.
    from app.services.admin_service import _day_start_utc
    start = _day_start_utc(date(2026, 12, 22))
    assert start.utcoffset() == timedelta(hours=1)
