"""JWT issue/decode helpers shared by every sign-in flow.

Config (env vars, agents/.env is loaded by agents.db):
    JWT_SECRET            required, HMAC signing key
    JWT_EXPIRES_MINUTES   optional, token lifetime (default 60)
"""

import os
from datetime import UTC, datetime, timedelta

import jwt
from fastapi import HTTPException, status

ALGORITHM = "HS256"


def _secret() -> str:
    secret = os.getenv("JWT_SECRET")
    if not secret:
        raise RuntimeError("JWT_SECRET is not set")
    return secret


def expires_minutes() -> int:
    return int(os.getenv("JWT_EXPIRES_MINUTES", "7d"))


def create_token(subject: str, role: str, **claims) -> str:
    """Sign a token for `subject` (the user's id) with the given role and extra claims."""
    now = datetime.now(UTC)
    payload = {
        **claims,
        "sub": subject,
        "role": role,
        "iat": now,
        "exp": now + timedelta(minutes=expires_minutes()),
    }
    return jwt.encode(payload, _secret(), algorithm=ALGORITHM)


def decode_token(token: str, role: str) -> dict:
    """Return the token's claims, or raise 401 if it is invalid, expired, or for another role."""
    unauthorized = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid or expired token",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        claims = jwt.decode(
            token, _secret(), algorithms=[ALGORITHM], options={"require": ["sub", "role", "exp"]}
        )
    except jwt.PyJWTError as exc:
        raise unauthorized from exc
    if claims["role"] != role:
        raise unauthorized
    return claims
