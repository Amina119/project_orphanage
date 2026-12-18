import pytest


def test_name_cannot_be_set_on_pending_donation(client, make_donation):
    d = make_donation()
    res = client.patch(f"/api/donations/{d['id']}/donor", json={"donor_name": "Awa"})
    assert res.status_code == 409
    assert "error" in res.get_json()


def test_set_name_on_confirmed_donation(client, make_donation):
    d = make_donation(confirm=True)
    res = client.patch(
        f"/api/donations/{d['id']}/donor",
        json={"donor_name": "  Jean-Paul   N'Diaye  "},
    )
    assert res.status_code == 200
    assert res.get_json() == {
        "id": d["id"],
        "display_name": "Jean-Paul N'Diaye",  # trimmed, inner spaces collapsed
        "is_anonymous": False,
    }


def test_accented_names_are_allowed(client, make_donation):
    d = make_donation(confirm=True)
    res = client.patch(f"/api/donations/{d['id']}/donor", json={"donor_name": "Aïssatou Éloïse"})
    assert res.status_code == 200


def test_switch_back_to_anonymous(client, make_donation):
    d = make_donation(confirm=True)
    client.patch(f"/api/donations/{d['id']}/donor", json={"donor_name": "Awa"})
    res = client.patch(f"/api/donations/{d['id']}/donor", json={"is_anonymous": True})
    assert res.status_code == 200
    assert res.get_json()["display_name"] == "Anonyme"


@pytest.mark.parametrize(
    "body",
    [
        {"donor_name": "A"},  # too short
        {"donor_name": "x" * 41},  # too long
        {"donor_name": "Awa123"},  # digits
        {"donor_name": "<script>"},  # symbols
        {"donor_name": "Awa", "is_anonymous": True},  # both
        {},  # neither
    ],
)
def test_invalid_donor_payloads(client, make_donation, body):
    d = make_donation(confirm=True)
    res = client.patch(f"/api/donations/{d['id']}/donor", json=body)
    assert res.status_code == 400
    assert "fields" in res.get_json()


def test_unknown_donation(client):
    res = client.patch("/api/donations/999/donor", json={"donor_name": "Awa"})
    assert res.status_code == 404
