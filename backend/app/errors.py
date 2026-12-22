"""API errors and global JSON error handlers.

Every error leaves the API in the same shape:
    {"error": "<message in French>"}                       (most errors)
    {"error": "<message>", "fields": {"field": ["..."]}}    (validation, 400)
Never an HTML error page.
"""

import logging

from flask import Flask, jsonify
from marshmallow import ValidationError
from werkzeug.exceptions import HTTPException

logger = logging.getLogger(__name__)

# Default French messages for standard HTTP errors.
HTTP_MESSAGES = {
    400: "Requête invalide.",
    401: "Authentification requise.",
    403: "Vous n'avez pas les droits pour cette action.",
    404: "Ressource introuvable.",
    405: "Méthode non autorisée pour cette adresse.",
    409: "Conflit avec l'état actuel de la ressource.",
    415: "Le corps de la requête doit être du JSON.",
    429: "Trop de tentatives. Patientez une minute avant de réessayer.",
    500: "Erreur interne du serveur.",
}


class ApiError(Exception):
    """Raised by services and routes; turned into a JSON response."""

    status_code = 400

    def __init__(self, message: str, status_code: int | None = None,
                 fields: dict | None = None):
        super().__init__(message)
        self.message = message
        if status_code is not None:
            self.status_code = status_code
        self.fields = fields


class NotFoundError(ApiError):
    status_code = 404


class ConflictError(ApiError):
    status_code = 409


def error_response(message: str, status_code: int, fields: dict | None = None):
    body = {"error": message}
    if fields:
        body["fields"] = fields
    return jsonify(body), status_code


def register_error_handlers(app: Flask) -> None:
    @app.errorhandler(ApiError)
    def handle_api_error(err: ApiError):
        return error_response(err.message, err.status_code, err.fields)

    @app.errorhandler(ValidationError)
    def handle_validation_error(err: ValidationError):
        fields = err.messages if isinstance(err.messages, dict) else {"_schema": err.messages}
        return error_response("Données invalides.", 400, fields)

    @app.errorhandler(HTTPException)
    def handle_http_exception(err: HTTPException):
        code = err.code or 500
        return error_response(HTTP_MESSAGES.get(code, err.name), code)

    @app.errorhandler(Exception)
    def handle_unexpected(err: Exception):
        # Log the real cause; never leak internals to the client.
        logger.exception("Unhandled error")
        return error_response(HTTP_MESSAGES[500], 500)
