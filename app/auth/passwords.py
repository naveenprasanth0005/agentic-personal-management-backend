import hashlib
import hmac
import os

# Same scrypt parameters as utils.hash_password and agents/seed_db.py.
_SCRYPT = {"n": 2**14, "r": 8, "p": 1}


def hash_password(password: str) -> str:
    """Hash a password as "salt_hex:hash_hex", the format stored in admin_user."""
    salt = os.urandom(16)
    digest = hashlib.scrypt(password.encode(), salt=salt, **_SCRYPT)
    return f"{salt.hex()}:{digest.hex()}"


def verify_password(password: str, stored: str) -> bool:
    """Check a password against a "salt_hex:hash_hex" value in constant time."""
    try:
        salt_hex, hash_hex = stored.split(":", 1)
        salt, expected = bytes.fromhex(salt_hex), bytes.fromhex(hash_hex)
    except ValueError:
        return False
    digest = hashlib.scrypt(password.encode(), salt=salt, **_SCRYPT)
    return hmac.compare_digest(digest, expected)


# Checked against when the email is unknown, so a miss costs the same time as a wrong password.
DUMMY_HASH = hash_password(os.urandom(16).hex())
