"""Revoked JWTs (logout).

A JWT stays valid until it expires; to "log out" we record its unique id
(jti) here, and every protected request checks this table. Rows can be
removed once the token has expired anyway: `flask prune-token-blocklist`.
"""

from app.extensions import db
from app.utils.time import utcnow


class TokenBlocklist(db.Model):
    __tablename__ = "token_blocklist"

    id = db.Column(db.Integer, primary_key=True)
    jti = db.Column(db.String(36), nullable=False, unique=True, index=True)
    expires_at = db.Column(db.DateTime(timezone=True), nullable=False, index=True)
    created_at = db.Column(db.DateTime(timezone=True), nullable=False, default=utcnow)
