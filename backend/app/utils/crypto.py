"""Symmetric encryption for secrets stored in the database (TOTP secrets).

Fernet = AES-128-CBC + HMAC-SHA256, from the `cryptography` package. If the
database leaks without the .env file, the TOTP secrets stay unreadable, so
the attacker cannot generate valid 2FA codes.
"""

from cryptography.fernet import Fernet, InvalidToken
from flask import current_app


def _fernet() -> Fernet:
    return Fernet(current_app.config["TOTP_ENCRYPTION_KEY"].encode())


def encrypt(plaintext: str) -> str:
    return _fernet().encrypt(plaintext.encode()).decode()


def decrypt(ciphertext: str) -> str:
    """Raises ValueError if the key changed or the value was tampered with."""
    try:
        return _fernet().decrypt(ciphertext.encode()).decode()
    except InvalidToken as err:
        raise ValueError("Cannot decrypt value (wrong TOTP_ENCRYPTION_KEY?)") from err
