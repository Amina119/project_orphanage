"""Validation of admin requests (marshmallow). Messages in French."""

import re

from flask import current_app
from marshmallow import (
    EXCLUDE,
    Schema,
    ValidationError,
    fields,
    post_load,
    validates_schema,
)
from marshmallow.validate import Length, OneOf, Range

from app.models import AdminRole, DonationStatus, PaymentMethod
from app.schemas import NOT_NULL, REQUIRED, StrictInteger

EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
ROLES = [r.value for r in AdminRole]


class _Base(Schema):
    class Meta:
        unknown = EXCLUDE


def _text(required: bool = True, **kwargs) -> fields.String:
    return fields.String(
        required=required,
        error_messages={"required": REQUIRED, "null": NOT_NULL,
                        "invalid": "Doit être un texte."},
        **kwargs,
    )


class LoginSchema(_Base):
    email = _text(validate=Length(max=255))
    password = _text(validate=Length(max=128))
    # Only needed when 2FA is enabled.
    totp_code = _text(required=False, load_default=None, allow_none=True)


class TotpCodeSchema(_Base):
    code = _text()


class DisableTotpSchema(_Base):
    password = _text()
    code = _text()


class LogoutSchema(_Base):
    # Optional: also revoke the refresh token.
    refresh_token = _text(required=False, load_default=None, allow_none=True)


def _date(required: bool = False) -> fields.Date:
    messages = {"invalid": "Date invalide (format AAAA-MM-JJ)."}
    if required:
        messages["required"] = REQUIRED
        return fields.Date(required=True, error_messages=messages)
    return fields.Date(load_default=None, error_messages=messages)


def _amount() -> fields.Integer:
    return fields.Integer(
        load_default=None,
        validate=Range(min=0, error="Le montant doit être positif."),
        error_messages={"invalid": "Doit être un nombre entier."},
    )


class DonationFilterSchema(_Base):
    """Query string of GET /api/admin/donations."""

    date_from = _date()
    date_to = _date()
    status = fields.String(
        load_default=None,
        validate=OneOf([s.value for s in DonationStatus],
                       error="Statut invalide : pending, confirmed ou failed."),
    )
    method = fields.String(
        load_default=None,
        validate=OneOf([m.value for m in PaymentMethod],
                       error="Moyen de paiement invalide : orange, mtn ou paypal."),
    )
    reference = fields.String(load_default=None, validate=Length(max=40))
    min_amount = _amount()
    max_amount = _amount()
    limit = fields.Integer(
        load_default=50,
        validate=Range(min=1, error="limit doit être au moins 1."),
        error_messages={"invalid": "limit doit être un nombre entier."},
    )
    before = fields.Integer(
        load_default=None,
        validate=Range(min=1, error="before doit être un identifiant positif."),
        error_messages={"invalid": "before doit être un nombre entier."},
    )

    @validates_schema
    def check_ranges(self, data, **kwargs):
        if data.get("date_from") and data.get("date_to") and \
                data["date_from"] > data["date_to"]:
            raise ValidationError("date_from doit précéder date_to.", "date_to")
        lo, hi = data.get("min_amount"), data.get("max_amount")
        if lo is not None and hi is not None and lo > hi:
            raise ValidationError("min_amount doit être inférieur à max_amount.",
                                  "max_amount")

    @post_load
    def cap_limit(self, data, **kwargs):
        data["limit"] = min(data["limit"], current_app.config["ADMIN_PAGE_MAX"])
        return data


class ExportSchema(DonationFilterSchema):
    """Same filters, but a date range is required and limited to one year,
    so an export stays a bounded amount of work."""

    date_from = _date(required=True)
    date_to = _date(required=True)

    @validates_schema
    def check_span(self, data, **kwargs):
        start, end = data.get("date_from"), data.get("date_to")
        if start and end:
            days = (end - start).days + 1
            if days > current_app.config["EXPORT_MAX_DAYS"]:
                raise ValidationError(
                    "Un export couvre au maximum 1 an. Réduisez la période.",
                    "date_to",
                )


class SettingsSchema(_Base):
    daily_goal = StrictInteger(
        required=True,
        validate=Range(
            min=1_000, max=100_000_000,
            error="L'objectif doit être compris entre 1 000 et 100 000 000 FCFA.",
        ),
        error_messages={"required": REQUIRED, "null": NOT_NULL,
                        "invalid": "Doit être un nombre entier."},
    )


class AuditQuerySchema(_Base):
    admin_id = fields.Integer(load_default=None,
                              error_messages={"invalid": "admin_id invalide."})
    action = fields.String(load_default=None, validate=Length(max=50))
    limit = fields.Integer(load_default=50, validate=Range(min=1))
    before = fields.Integer(load_default=None, validate=Range(min=1))

    @post_load
    def cap_limit(self, data, **kwargs):
        data["limit"] = min(data["limit"], current_app.config["ADMIN_PAGE_MAX"])
        return data


class CreateAdminSchema(_Base):
    email = _text(validate=Length(max=255))
    password = _text(validate=Length(max=128))
    role = fields.String(
        required=True,
        validate=OneOf(ROLES, error="Rôle invalide : admin ou viewer."),
        error_messages={"required": REQUIRED},
    )

    @validates_schema
    def check(self, data, **kwargs):
        if data.get("email") and not EMAIL_RE.match(data["email"].strip()):
            raise ValidationError("Email invalide.", "email")
        minimum = current_app.config["PASSWORD_MIN_LENGTH"]
        if data.get("password") is not None and len(data["password"]) < minimum:
            raise ValidationError(
                f"Le mot de passe doit contenir au moins {minimum} caractères.",
                "password",
            )


class UpdateAdminSchema(_Base):
    role = fields.String(
        validate=OneOf(ROLES, error="Rôle invalide : admin ou viewer.")
    )
    is_active = fields.Boolean(
        truthy={True}, falsy={False},
        error_messages={"invalid": "Doit être true ou false."},
    )

    @validates_schema
    def at_least_one(self, data, **kwargs):
        if not data:
            raise ValidationError("Indiquez role et/ou is_active.", "_schema")
