from app.extensions import db
from app.models import DAILY_GOAL_KEY, Setting
from app.utils.time import business_date


def test_list_contains_only_confirmed_and_never_phone(client, make_donation):
    confirmed = make_donation(phone="677000001", confirm=True)
    make_donation(phone="677000002")  # stays pending

    res = client.get("/api/donations")
    assert res.status_code == 200
    body = res.get_json()

    assert [item["id"] for item in body["items"]] == [confirmed["id"]]
    item = body["items"][0]
    assert set(item) == {"id", "display_name", "amount", "method", "confirmed_at"}
    assert item["display_name"] == "Anonyme"
    assert item["confirmed_at"].endswith("Z")
    # No phone number anywhere in the response, in any form.
    assert "677000001" not in res.get_data(as_text=True)
    assert "phone" not in res.get_data(as_text=True)


def test_cursor_pagination(client, make_donation):
    ids = [make_donation(confirm=True)["id"] for _ in range(5)]
    newest_first = list(reversed(ids))

    page1 = client.get("/api/donations?limit=2").get_json()
    assert [i["id"] for i in page1["items"]] == newest_first[:2]
    assert page1["next_before"] == newest_first[1]

    page2 = client.get(f"/api/donations?limit=2&before={page1['next_before']}").get_json()
    assert [i["id"] for i in page2["items"]] == newest_first[2:4]

    page3 = client.get(f"/api/donations?limit=2&before={page2['next_before']}").get_json()
    assert [i["id"] for i in page3["items"]] == newest_first[4:]
    assert page3["next_before"] is None  # last page


def test_limit_is_capped_at_50(client, make_donation):
    for _ in range(55):
        make_donation(confirm=True)
    body = client.get("/api/donations?limit=500").get_json()
    assert len(body["items"]) == 50
    assert len(client.get("/api/donations").get_json()["items"]) == 20  # default


def test_invalid_pagination_params(client):
    assert client.get("/api/donations?limit=abc").status_code == 400
    assert client.get("/api/donations?limit=0").status_code == 400
    assert client.get("/api/donations?before=-1").status_code == 400


def test_stats_today_empty(client):
    body = client.get("/api/stats/today").get_json()
    assert body == {
        "date": business_date().isoformat(),
        "total_amount": 0,
        "donor_count": 0,
        "daily_goal": 50000,  # default when no setting exists
    }


def test_stats_today_after_donations(client, make_donation):
    db.session.add(Setting(key=DAILY_GOAL_KEY, value="75000"))
    db.session.commit()
    make_donation(amount=1000, confirm=True)
    make_donation(amount=4000, confirm=True)
    make_donation(amount=9000)  # pending: not counted

    body = client.get("/api/stats/today").get_json()
    assert body["total_amount"] == 5000
    assert body["donor_count"] == 2
    assert body["daily_goal"] == 75000
