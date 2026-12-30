"""Checks who is calling.

After sign-in, Supabase gives the app a signed token (a JWT). The app sends it
with every request. Supabase signs with a private key only it has, and
publishes the matching public key, so we can check a token is genuine without
holding any secret ourselves.
"""

from dataclasses import dataclass, field
from functools import lru_cache
from typing import Annotated

import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from .config import Settings, get_settings


@dataclass(frozen=True)
class Student:
    """The verified caller."""

    id: str
    # Passed on to the database so Row Level Security applies to everything we
    # do for them. repr=False keeps it out of logs.
    token: str = field(repr=False)


@lru_cache
def get_key_client(supabase_url: str) -> jwt.PyJWKClient:
    """Downloads Supabase's public keys and remembers them for 10 minutes."""
    return jwt.PyJWKClient(
        f"{supabase_url}/auth/v1/.well-known/jwks.json", lifespan=600, timeout=10
    )


def verify_token(token: str, settings: Settings) -> Student:
    """Returns the student, or raises jwt.PyJWTError if anything is wrong."""
    key = get_key_client(settings.supabase_url).get_signing_key_from_jwt(token)
    claims = jwt.decode(
        token,
        key.key,
        # A fixed list: never trust the algorithm named inside the token.
        algorithms=["ES256", "RS256"],
        audience="authenticated",
        issuer=f"{settings.supabase_url}/auth/v1",
        options={"require": ["exp", "sub", "aud", "iss"]},
        leeway=10,  # allow clocks to differ by a few seconds
    )
    return Student(id=claims["sub"], token=token)


bearer = HTTPBearer(auto_error=False)


# A plain `def`, not `async def`: fetching the keys can block, and FastAPI runs
# plain functions in a separate thread so other requests aren't held up.
def current_student(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> Student:
    """FastAPI dependency: rejects the request unless the token is valid."""
    if credentials is None:
        raise HTTPException(401, "Please sign in.")
    try:
        return verify_token(credentials.credentials, settings)
    except jwt.PyJWKClientConnectionError as e:
        raise HTTPException(503, "Could not check your sign-in. Try again.") from e
    except jwt.PyJWTError as e:
        raise HTTPException(401, "Your session has expired. Sign in again.") from e
