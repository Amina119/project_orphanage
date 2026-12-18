"""Input validation (marshmallow). All messages are in French.

Rules:
- amount: integer from 100 to 5,000,000 FCFA (no decimals, no strings)
- method: orange | mtn | paypal
- phone: required for orange/mtn; Cameroonian mobile number (9 digits
  starting with 6, optional +237 / 237 prefix), normalised to 237XXXXXXXXX
- donor_name: 2-40 characters: letters (accents allowed), spaces, hyphens,
  apostrophes; surrounding spaces are trimmed
"""

import re

from marshmallow import (
    EXCLUDE,
    Schema,
    ValidationError,
    fields,
    post_load,
    pre_load,
    validates_schema,
)
from marshmallow.validate import OneOf, Range

from app.models import PaymentMethod

MIN_AMOUNT = 100
MAX_AMOUNT = 5_000_000
DEFAULT_PAGE_SIZE = 20
MAX_PAGE_SIZE = 50
MOBILE_MONEY_METHODS ={PaymentMethod.ORANGE.value, PaymentMethod.MTN.value}

# Optional +237 or 237, then 6 followed by 8 digits.
PHONE_RE = re.compile(r"^(?:\+?237)?(6\d{8})$")
NAME_ALLOWED_PUNCTUATION = set(" -'’")

REQUIRED = "Ce champ est obligatoire."
NOT_NULL = "Ce champ ne peut pas être vide."


class StrictInteger(fields.Integer):
    """An integer that refuses booleans, strings and decimals."""

    def __init__(self, **kwargs):
        super().__init__(strict=True, **kwargs)

    def _deserialize(self, value, attr, data, **kwargs):
        if isinstance(value, bool):
            raise ValidationError("Doit être un nombre entier.")
        return super()._deserialize(value, attr, data, **kwargs)


def normalize_phone(raw: str) -> str:
    """'+237 6 77-12 34 56' -> '237677123456'. Raises ValidationError."""
    compact = re.sub(r"[\s.\-()]", "", raw)
    match = PHONE_RE.match(compact)
    if not match:
        raise ValidationError(
            "Numéro camerounais invalide : 9 chiffres commençant par 6, "
            "avec ou sans +237."
        )
    return "237" + match.group(1)


def clean_donor_name(raw: str) -> str:
    name = " ".join(raw.split())  # trim + collapse inner spaces
    if not 2 <= len(name) <= 40:
        raise ValidationError("Le nom doit contenir entre 2 et 40 caractères.")
    if not all(ch.isalpha() or ch in NAME_ALLOWED_PUNCTUATION for ch in name):
        raise ValidationError(
            "Le nom ne peut contenir que des lettres, des espaces, "
            "des tirets et des apostrophes."
        )
    if not any(ch.isalpha() for ch in name):
        raise ValidationError("Le nom doit contenir des lettres.")
    return name


class CreateDonationSchema(Schema):
    class Meta:
        unknown = EXCLUDE  # ignore extra keys instead of failing

    amount = StrictInteger(
        required=True,
        validate=Range(
            min=MIN_AMOUNT,
            max=MAX_AMOUNT,
            error=f"Le montant doit être compris entre {MIN_AMOUNT} et "
                  f"{MAX_AMOUNT:,} FCFA.".replace(",", " "),
        ),
        error_messages={"required": REQUIRED, "null": NOT_NULL,
                        "invalid": "Doit être un nombre entier."},
    )
    method = fields.String(
        required=True,
        validate=OneOf(
            [m.value for m in PaymentMethod],
            error="Moyen de paiement invalide : orange, mtn ou paypal.",
        ),
        error_messages={"required": REQUIRED, "null": NOT_NULL,
                        "invalid": "Doit être un texte."},
    )
    phone = fields.String(
        load_default=None,
        allow_none=True,
        error_messages={"invalid": "Doit être un texte."},
    )

    @pre_load
    def lowercase_method(self, data, **kwargs):
        if isinstance(data, dict) and isinstance(data.get("method"), str):
            data = {**data, "method": data["method"].strip().lower()}
        return data

    @validates_schema
    def check_phone(self, data, **kwargs):
        method = data.get("method")
        phone = data.get("phone")
        if method in MOBILE_MONEY_METHODS and not (phone and phone.strip()):
            raise ValidationError(
                "Le numéro de téléphone est obligatoire pour Orange Money et "
                "MTN Mobile Money.",
                field_name="phone",
            )
        if phone and phone.strip():
            try:
                normalize_phone(phone)
            except ValidationError as err:
                raise ValidationError(err.messages, field_name="phone") from None

    @post_load
    def normalize(self, data, **kwargs):
        phone = data.get("phone")
        data["phone"] = normalize_phone(phone) if phone and phone.strip() else None
        return data


class DonorNameSchema(Schema):
    """PATCH body: {"donor_name": "..."} or {"is_anonymous": true}."""

    class Meta:
        unknown = EXCLUDE

    donor_name = fields.String(
        load_default=None,
        allow_none=True,
        error_messages={"invalid": "Doit être un texte."},
    )
    is_anonymous = fields.Boolean(
        load_default=None,
        allow_none=True,
        truthy={True},
        falsy={False},
        error_messages={"invalid": "Doit être true ou false."},
    )

    @validates_schema
    def check_choice(self, data, **kwargs):
        name = data.get("donor_name")
        anonymous = data.get("is_anonymous")
        if anonymous is True and name:
            raise ValidationError(
                "Choisissez soit un nom, soit l'anonymat, pas les deux.",
                field_name="_schema",
            )
        if anonymous is not True and not name:
            raise ValidationError(
                "Indiquez donor_name, ou is_anonymous à true.",
                field_name="_schema",
            )
        if name:
            try:
                clean_donor_name(name)
            except ValidationError as err:
                raise ValidationError(err.messages, field_name="donor_name") from None

    @post_load
    def normalize(self, data, **kwargs):
        if data.get("donor_name"):
            return {"donor_name": clean_donor_name(data["donor_name"]),
                    "is_anonymous": False}
        return {"donor_name": None, "is_anonymous": True}


class ListDonationsQuerySchema(Schema):
    class Meta:
        unknown = EXCLUDE

    limit = fields.Integer(
        load_default=DEFAULT_PAGE_SIZE,
        validate=Range(min=1, error="limit doit être au moins 1."),
        error_messages={"invalid": "limit doit être un nombre entier."},
    )
    before = fields.Integer(
        load_default=None,
        validate=Range(min=1, error="before doit être un identifiant positif."),
        error_messages={"invalid": "before doit être un nombre entier."},
    )

    @post_load
    def cap_limit(self, data, **kwargs):
        # Asking for more than the maximum is not an error: we just cap it.
        data["limit"] = min(data["limit"], MAX_PAGE_SIZE)
        return data
