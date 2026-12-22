"""Public donations API.

Routes only parse input, call a service and shape the output.
Business rules live in app/services/.
"""

from flask import Blueprint, abort, current_app, jsonify, request

from app.errors import ApiError
from app.models import DAILY_GOAL_KEY, DailyTotal, Donation, Setting
from app.schemas import CreateDonationSchema, DonorNameSchema, ListDonationsQuerySchema
from app.services import donation_service
from app.services.payment_service import get_payment_service
from app.extensions import db, limiter
from app.utils.time import business_date, to_iso

bp = Blueprint("donations", __name__, url_prefix="/api")

create_schema = CreateDonationSchema()
donor_schema = DonorNameSchema()
list_query_schema = ListDonationsQuerySchema()


def _json_body() -> dict:
    """The request body as a JSON object, or a clear 400."""
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        raise ApiError("Le corps de la requête doit être un objet JSON.")
    return data


def _status_payload(donation: Donation) -> dict:
    return {"id": donation.id, "reference": donation.reference, "status": donation.status}


def _public_payload(donation: Donation) -> dict:
    """What anyone may see. The phone number is deliberately absent."""
    return {
        "id": donation.id,
        "display_name": donation.display_name,
        "amount": donation.amount,
        "method": donation.method,
        "confirmed_at": to_iso(donation.confirmed_at),
    }


@bp.post("/donations")
# Limit per client IP, read from config so tests and deployments can tune it.
@limiter.limit(lambda: current_app.config["DONATION_RATE_LIMIT"])
def create_donation():
    data = create_schema.load(_json_body())
    donation = donation_service.create_donation(**data)
    get_payment_service().initiate_payment(donation)
    return jsonify(_status_payload(donation)), 201


@bp.get("/donations/<reference>/status")
def donation_status(reference: str):
    """Payment status, polled by the app while the donor confirms on their
    phone. Only the status: no amount, phone or name, since the reference
    may be seen by others (logs, shared screens)."""
    donation = donation_service.get_by_reference(reference)
    return jsonify({"reference": donation.reference, "status": donation.status}), 200


@bp.post("/donations/<reference>/simulate-pay")
def simulate_pay(reference: str):
    # Only exists with the fake provider: real payments are confirmed by the
    # provider's webhook (Step 8), never by a public URL.
    if current_app.config["PAYMENT_PROVIDER"] != "fake":
        abort(404)

    donation = donation_service.get_by_reference(reference)
    provider_status = get_payment_service().get_status(donation.reference)
    if provider_status == "confirmed":
        donation = donation_service.confirm_donation(donation.reference)
    return jsonify(_status_payload(donation)), 200


@bp.patch("/donations/<int:donation_id>/donor")
def set_donor(donation_id: int):
    data = donor_schema.load(_json_body())
    donation = donation_service.set_donor_name(donation_id, **data)
    return jsonify({
        "id": donation.id,
        "display_name": donation.display_name,
        "is_anonymous": donation.is_anonymous,
    }), 200


@bp.get("/donations")
def list_donations():
    params = list_query_schema.load(request.args)
    donations = donation_service.list_confirmed(params["limit"], params["before"])
    # Cursor for the next page: pass it back as ?before=<next_before>.
    next_before = donations[-1].id if len(donations) == params["limit"] else None
    return jsonify({
        "items": [_public_payload(d) for d in donations],
        "next_before": next_before,
    }), 200


@bp.get("/stats/today")
def stats_today():
    today = business_date()
    row = db.session.execute(
        db.select(DailyTotal).filter_by(date=today)
    ).scalar_one_or_none()
    return jsonify({
        "date": today.isoformat(),
        "total_amount": row.total_amount if row else 0,
        "donor_count": row.donor_count if row else 0,
        "daily_goal": Setting.get_int(
            DAILY_GOAL_KEY, current_app.config["DEFAULT_DAILY_GOAL"]
        ),
    }), 200
