"""Admin API (/api/admin). Every route needs a valid access token.

Read routes accept both roles (admin, viewer); write routes need "admin".
Routes parse input, call a service and shape the output.
"""

from datetime import date

from flask import Blueprint, Response, current_app, jsonify, request, stream_with_context
from flask_jwt_extended import (
    create_access_token,
    create_refresh_token,
    current_user,
    decode_token,
    get_jwt,
)

from app.admin_schemas import (
    AuditQuerySchema,
    CreateAdminSchema,
    DisableTotpSchema,
    DonationFilterSchema,
    ExportSchema,
    LoginSchema,
    LogoutSchema,
    SettingsSchema,
    TotpCodeSchema,
    UpdateAdminSchema,
)
from app.errors import ApiError
from app.extensions import db, limiter
from app.models import DAILY_GOAL_KEY, Admin, AuditAction, AuditLog, Donation, Setting
from app.security import admin_only, any_admin, revoke_token, roles_required
from app.services import admin_service, audit_service, auth_service

bp = Blueprint("admin", __name__, url_prefix="/api/admin")


def _json_body() -> dict:
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        raise ApiError("Le corps de la requête doit être un objet JSON.")
    return data


def _tokens_for(admin: Admin) -> dict:
    """Identity = admin id. The role is in the token for the client's UI,
    but the server re-checks it from the database on every request."""
    claims = {"role": admin.role}
    return {
        "access_token": create_access_token(str(admin.id), additional_claims=claims),
        "refresh_token": create_refresh_token(str(admin.id), additional_claims=claims),
    }


# ---- Authentication -------------------------------------------------------


@bp.post("/auth/login")
@limiter.limit(lambda: current_app.config["LOGIN_RATE_LIMIT"])
def login():
    data = LoginSchema().load(_json_body())
    admin = auth_service.authenticate(data["email"], data["password"], data["totp_code"])
    if admin is None:
        return jsonify({"requires_2fa": True}), 200
    return jsonify({**_tokens_for(admin), "admin": admin_service.admin_to_dict(admin)}), 200


@bp.post("/auth/refresh")
@roles_required(refresh=True)
def refresh():
    """A new 15-minute access token from the 7-day refresh token."""
    claims = {"role": current_user.role}
    return jsonify({
        "access_token": create_access_token(str(current_user.id), additional_claims=claims)
    }), 200


@bp.post("/auth/logout")
@any_admin
def logout():
    """Revokes the access token, and the refresh token if sent in the body."""
    data = LogoutSchema().load(request.get_json(silent=True) or {})
    token = get_jwt()
    revoke_token(token["jti"], token["exp"])

    refresh_token = data.get("refresh_token")
    if refresh_token:
        try:
            decoded = decode_token(refresh_token, allow_expired=True)
        except Exception:  # invalid token: nothing to revoke
            decoded = None
        if decoded and decoded.get("type") == "refresh" and \
                decoded.get("sub") == str(current_user.id):
            revoke_token(decoded["jti"], decoded["exp"])

    audit_service.record(AuditAction.LOGOUT, admin_id=current_user.id,
                         target_type="admin", target_id=current_user.id)
    db.session.commit()
    return jsonify({"message": "Déconnecté."}), 200


@bp.get("/auth/me")
@any_admin
def me():
    return jsonify(admin_service.admin_to_dict(current_user)), 200


@bp.post("/auth/2fa/setup")
@any_admin
def totp_setup():
    return jsonify(auth_service.start_totp_setup(current_user)), 200


@bp.post("/auth/2fa/verify")
@any_admin
def totp_verify():
    data = TotpCodeSchema().load(_json_body())
    auth_service.confirm_totp_setup(current_user, data["code"])
    return jsonify({"totp_enabled": True}), 200


@bp.post("/auth/2fa/disable")
@any_admin
def totp_disable():
    data = DisableTotpSchema().load(_json_body())
    auth_service.disable_totp(current_user, data["password"], data["code"])
    return jsonify({"totp_enabled": False}), 200


# ---- Donations --------------------------------------------------------------


@bp.get("/donations")
@any_admin
def list_donations():
    params = DonationFilterSchema().load(request.args)
    rows, next_before = admin_service.page(
        admin_service.filtered_donations(params), Donation.id,
        params["limit"], params["before"],
    )
    return jsonify({
        "items": [admin_service.donation_to_admin_dict(d) for d in rows],
        "next_before": next_before,
    }), 200


@bp.get("/donations/export.csv")
@any_admin
def export_donations():
    params = ExportSchema().load(request.args)
    filters = {k: v for k, v in params.items() if k not in ("limit", "before")}
    audit_service.record(
        AuditAction.CSV_EXPORT,
        admin_id=current_user.id,
        target_type="donation",
        details={k: (v.isoformat() if isinstance(v, date) else v)
                 for k, v in filters.items() if v is not None},
        commit=True,
    )
    filename = f"dons_{params['date_from']}_{params['date_to']}.csv"
    return Response(
        stream_with_context(admin_service.export_rows(filters)),
        mimetype="text/csv",
        headers={"Content-Disposition": f'attachment; filename="{filename}"'},
    )


@bp.get("/donations/<int:donation_id>")
@any_admin
def donation_detail(donation_id: int):
    donation = admin_service.get_donation(donation_id)
    return jsonify(admin_service.donation_to_admin_dict(donation)), 200


@bp.patch("/donations/<int:donation_id>/hide-name")
@admin_only
def hide_name(donation_id: int):
    donation = admin_service.set_name_hidden(donation_id, True, current_user)
    return jsonify(admin_service.donation_to_admin_dict(donation)), 200


@bp.patch("/donations/<int:donation_id>/unhide-name")
@admin_only
def unhide_name(donation_id: int):
    donation = admin_service.set_name_hidden(donation_id, False, current_user)
    return jsonify(admin_service.donation_to_admin_dict(donation)), 200


# ---- Stats and settings -----------------------------------------------------


@bp.get("/stats")
@any_admin
def stats():
    return jsonify(admin_service.stats()), 200


def _current_goal() -> int:
    return Setting.get_int(DAILY_GOAL_KEY, current_app.config["DEFAULT_DAILY_GOAL"])


@bp.get("/settings")
@any_admin
def get_settings():
    return jsonify({"daily_goal": _current_goal()}), 200


@bp.put("/settings")
@admin_only
def put_settings():
    data = SettingsSchema().load(_json_body())
    old = _current_goal()
    row = db.session.execute(
        db.select(Setting).filter_by(key=DAILY_GOAL_KEY)
    ).scalar_one_or_none()
    if row is None:
        row = Setting(key=DAILY_GOAL_KEY, value=str(data["daily_goal"]))
        db.session.add(row)
    else:
        row.value = str(data["daily_goal"])
    audit_service.record(
        AuditAction.SETTINGS_CHANGED, admin_id=current_user.id,
        target_type="setting", target_id=DAILY_GOAL_KEY,
        details={"daily_goal": {"before": old, "after": data["daily_goal"]}},
    )
    db.session.commit()
    return jsonify({"daily_goal": data["daily_goal"]}), 200


# ---- Audit log and admin accounts (role admin only) ------------------------


@bp.get("/audit-logs")
@admin_only
def audit_logs():
    params = AuditQuerySchema().load(request.args)
    query = db.select(AuditLog)
    if params["admin_id"] is not None:
        query = query.where(AuditLog.admin_id == params["admin_id"])
    if params["action"]:
        query = query.where(AuditLog.action == params["action"])
    rows, next_before = admin_service.page(
        query, AuditLog.id, params["limit"], params["before"]
    )
    return jsonify({
        "items": [admin_service.audit_to_dict(e) for e in rows],
        "next_before": next_before,
    }), 200


@bp.get("/admins")
@admin_only
def list_admins():
    admins = db.session.execute(db.select(Admin).order_by(Admin.id)).scalars()
    return jsonify({"items": [admin_service.admin_to_dict(a) for a in admins]}), 200


@bp.post("/admins")
@admin_only
def create_admin():
    data = CreateAdminSchema().load(_json_body())
    admin = admin_service.create_admin(
        data["email"], data["password"], data["role"], by=current_user
    )
    return jsonify(admin_service.admin_to_dict(admin)), 201


@bp.patch("/admins/<int:admin_id>")
@admin_only
def update_admin(admin_id: int):
    data = UpdateAdminSchema().load(_json_body())
    admin = admin_service.update_admin(admin_id, data, by=current_user)
    return jsonify(admin_service.admin_to_dict(admin)), 200


