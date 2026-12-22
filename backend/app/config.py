"""Application configuration.

Every value that changes between machines (secrets, database URL, allowed
origins...) is read from environment variables, which python-dotenv loads
from backend/.env. Secrets never live in the code: the code goes to GitHub,
the .env file does not.

Switching from SQLite to PostgreSQL only requires changing DATABASE_URL.
"""

import base64
import hashlib
import os
from datetime import timedelta
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent  # the backend/ folder


def _database_url(default: str) -> str:
    """Read DATABASE_URL and make it usable by SQLAlchemy + psycopg 3."""
    url = os.getenv("DATABASE_URL") or default
    # Hosting providers often give "postgres://", which SQLAlchemy rejects.
    if url.startswith("postgres://"):
        url = "postgresql://" + url[len("postgres://"):]
    # Use the psycopg 3 driver (installed via requirements.txt).
    if url.startswith("postgresql://"):
        url = "postgresql+psycopg://" + url[len("postgresql://"):]
    return url


def _dev_fernet_key(seed: str) -> str:
    """A stable Fernet key derived from another secret (development only)."""
    return base64.urlsafe_b64encode(hashlib.sha256(seed.encode()).digest()).decode()


def _split_csv(value: str) -> list[str]:
    return [item.strip() for item in value.split(",") if item.strip()]


class Config:
    """Settings shared by every environment."""

    SECRET_KEY = os.getenv("SECRET_KEY")
    SQLALCHEMY_DATABASE_URI = _database_url(f"sqlite:///{BASE_DIR / 'dev.db'}")
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    # Re-check pooled connections before use (PostgreSQL drops idle ones).
    SQLALCHEMY_ENGINE_OPTIONS = {"pool_pre_ping": True}

    # "fake" for now; a real provider (Campay / Notch Pay) in Step 8.
    PAYMENT_PROVIDER = os.getenv("PAYMENT_PROVIDER", "fake")

    # Origins allowed to call the API from a browser (the Flutter web app).
    CORS_ORIGINS = _split_csv(
        os.getenv("CORS_ORIGINS", "http://localhost:3000,http://127.0.0.1:3000")
    )

    # Business timezone: "today" means today in Cameroon.
    BUSINESS_TIMEZONE = "Africa/Douala"
    DEFAULT_DAILY_GOAL = 50_000

    # Max donation creations per client IP (Flask-Limiter syntax).
    DONATION_RATE_LIMIT = "10 per minute"
    RATELIMIT_STORAGE_URI = os.getenv("RATELIMIT_STORAGE_URI", "memory://")
    RATELIMIT_HEADERS_ENABLED = True  # send Retry-After etc.

    # ---- Admin authentication (Step 6) ----------------------------------
    # Signs the admin JWTs. Different from SECRET_KEY so each can be rotated
    # on its own.
    JWT_SECRET_KEY = os.getenv("JWT_SECRET_KEY")
    JWT_ACCESS_TOKEN_EXPIRES = timedelta(minutes=15)
    JWT_REFRESH_TOKEN_EXPIRES = timedelta(days=7)
    JWT_TOKEN_LOCATION = ["headers"]  # "Authorization: Bearer <token>"
    JWT_ERROR_MESSAGE_KEY = "error"  # same error shape as the rest of the API

    # Fernet key that encrypts the admins' TOTP secrets in the database.
    # Generate with:
    #   python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
    TOTP_ENCRYPTION_KEY = os.getenv("TOTP_ENCRYPTION_KEY")
    TOTP_ISSUER = "Repas Solidaires"

    LOGIN_RATE_LIMIT = "5 per minute"
    LOGIN_MAX_FAILURES = 5
    LOGIN_LOCK_DURATION = timedelta(minutes=15)
    PASSWORD_MIN_LENGTH = 10

    # Admin lists and CSV exports.
    ADMIN_PAGE_MAX = 100
    EXPORT_MAX_DAYS = 366

    @classmethod
    def validate(cls) -> None:
        """Hook to refuse unsafe settings at startup (see ProductionConfig)."""


class DevelopmentConfig(Config):
    DEBUG = True
    # A fixed key is acceptable on a developer machine only.
    SECRET_KEY = Config.SECRET_KEY or "dev-only-insecure-key"
    JWT_SECRET_KEY = Config.JWT_SECRET_KEY or "dev-only-insecure-jwt-key-change-me"
    TOTP_ENCRYPTION_KEY = Config.TOTP_ENCRYPTION_KEY or _dev_fernet_key(SECRET_KEY)


class TestingConfig(Config):
    TESTING = True
    SECRET_KEY = "test-key"
    JWT_SECRET_KEY = "test-jwt-key-long-enough-for-hs256-signing"
    TOTP_ENCRYPTION_KEY = _dev_fernet_key("test-totp")
    SQLALCHEMY_DATABASE_URI = "sqlite:///:memory:"
    SQLALCHEMY_ENGINE_OPTIONS = {}
    PAYMENT_PROVIDER = "fake"
    # Most tests create many donations quickly; the rate-limit test turns
    # limiting back on explicitly.
    RATELIMIT_ENABLED = False


class ProductionConfig(Config):
    DEBUG = False

    @classmethod
    def validate(cls) -> None:
        """Refuse to start in production without real secrets."""
        missing = [
            name
            for name in (
                "SECRET_KEY",
                "DATABASE_URL",
                "JWT_SECRET_KEY",
                "TOTP_ENCRYPTION_KEY",
            )
            if not os.getenv(name)
        ]
        if missing:
            raise RuntimeError(
                f"Missing required environment variables: {', '.join(missing)}"
            )
        if cls.PAYMENT_PROVIDER == "fake":
            raise RuntimeError("PAYMENT_PROVIDER=fake is not allowed in production")


CONFIGS = {
    "development": DevelopmentConfig,
    "testing": TestingConfig,
    "production": ProductionConfig,
}
