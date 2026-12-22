"""Writing audit log entries."""

from flask import has_request_context, request

from app.extensions import db
from app.models import AuditLog


def client_ip() -> str | None:
    """The caller's IP. Behind a reverse proxy, configure werkzeug's
    ProxyFix (deployment step) so this is the real client, not the proxy."""
    return request.remote_addr if has_request_context() else None


def record(
    action: str,
    admin_id: int | None = None,
    target_type: str | None = None,
    target_id: object = None,
    details: dict | None = None,
    commit: bool = False,
) -> AuditLog:
    """Add an entry to the current transaction (committed with the change
    it describes), or commit it right away with commit=True (e.g. failed
    logins, where nothing else is saved)."""
    entry = AuditLog(
        admin_id=admin_id,
        action=action,
        target_type=target_type,
        target_id=None if target_id is None else str(target_id),
        details=details,
        ip_address=client_ip(),
    )
    db.session.add(entry)
    if commit:
        db.session.commit()
    return entry
