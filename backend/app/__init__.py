import logging
import os

from dotenv import load_dotenv
from flask import Flask

load_dotenv()


def create_app(config_name: str | None = None, overrides: dict | None = None):
    """Application factory.

    config_name: "development", "testing" or "production".
    Defaults to the APP_ENV environment variable, then "development".
    overrides: extra config values applied last (used by tests).
    """
    from app.config import CONFIGS

    config_name = config_name or os.getenv("APP_ENV", "development")
    config_class = CONFIGS[config_name]
    config_class.validate()

    app = Flask(__name__)
    app.config.from_object(config_class)
    if overrides:
        app.config.update(overrides)
    app.json.sort_keys = False  # keep JSON keys in the order we write them
    logging.basicConfig(level=logging.INFO)

    # Extensions
    from app.extensions import cors, db, limiter, migrate
    from app import models  # noqa: F401  (registers the models for migrations)

    db.init_app(app)
    migrate.init_app(app, db)
    limiter.init_app(app)
    cors.init_app(app, resources={r"/api/*": {"origins": app.config["CORS_ORIGINS"]}})

    # Payment provider, chosen from config (PAYMENT_PROVIDER).
    from app.services.payment_service import create_payment_service

    app.extensions["payment_service"] = create_payment_service(
        app.config["PAYMENT_PROVIDER"]
    )

    # Admin authentication (JWT) and security headers
    from app.security import register_jwt, register_security_headers

    register_jwt(app)
    register_security_headers(app)

    # Blueprints
    from app.routes.health import bp
    from app.routes.donations import bp as donations_bp
    from app.routes.admin import bp as admin_bp

    app.register_blueprint(bp)
    app.register_blueprint(donations_bp)
    app.register_blueprint(admin_bp)

    # JSON errors and CLI commands
    from app.errors import register_error_handlers
    from app.commands import register_commands

    register_error_handlers(app)
    register_commands(app)

    return app
