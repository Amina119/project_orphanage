"""Payment providers behind one interface.

Routes and the donation service only talk to `PaymentService`. In Step 8 a
real provider (Campay or Notch Pay) is added as another subclass and selected
with PAYMENT_PROVIDER in .env, without touching any route.
"""

from __future__ import annotations

from abc import ABC, abstractmethod
from dataclasses import dataclass
from typing import TYPE_CHECKING

from flask import current_app

if TYPE_CHECKING:
    from app.models import Donation


@dataclass(frozen=True)
class PaymentInitiation:
    """What a provider answers when we start a payment."""

    reference: str
    status: str  # "pending" | "confirmed" | "failed"
    message: str = ""


class PaymentService(ABC):
    """Interface every payment provider must implement."""

    name: str

    @abstractmethod
    def initiate_payment(self, donation: Donation) -> PaymentInitiation:
        """Ask the provider to charge the donor (e.g. a USSD push to the phone)."""

    @abstractmethod
    def get_status(self, reference: str) -> str:
        """Return the provider's status for a payment: pending|confirmed|failed."""


class FakePaymentService(PaymentService):
    """Development provider: every payment succeeds immediately.

    Never enabled in production (ProductionConfig refuses it).
    """

    name = "fake"

    def initiate_payment(self, donation: Donation) -> PaymentInitiation:
        return PaymentInitiation(
            reference=donation.reference,
            status="pending",
            message="Paiement simulé : appelez simulate-pay pour le confirmer.",
        )

    def get_status(self, reference: str) -> str:
        return "confirmed"


PROVIDERS: dict[str, type[PaymentService]] = {
    FakePaymentService.name: FakePaymentService,
}


def create_payment_service(provider: str) -> PaymentService:
    try:
        return PROVIDERS[provider]()
    except KeyError:
        raise RuntimeError(
            f"Unknown PAYMENT_PROVIDER '{provider}'. "
            f"Available: {', '.join(sorted(PROVIDERS))}"
        ) from None


def get_payment_service() -> PaymentService:
    """The provider configured for the running app (set up in create_app)."""
    return current_app.extensions["payment_service"]
