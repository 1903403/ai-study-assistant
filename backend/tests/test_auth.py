import time

import jwt
import pytest
from conftest import make_token
from cryptography.hazmat.primitives.asymmetric import ec


def bearer(token: str) -> dict:
    return {"headers": {"Authorization": f"Bearer {token}"}}


def test_no_token_is_rejected(server):
    assert server.ask(headers={}).status_code == 401


@pytest.mark.parametrize(
    "changes",
    [
        {"exp": int(time.time()) - 60},
        {"aud": "anon"},
        {"iss": "https://evil.example/auth/v1"},
        {"sub": None},
        {"exp": None},
    ],
    ids=["expired", "wrong audience", "wrong issuer", "no user", "never expires"],
)
def test_bad_claims_are_rejected(server, changes):
    assert server.ask(**bearer(make_token(**changes))).status_code == 401
    assert server.ai.calls == []


def test_token_signed_by_someone_else_is_rejected(server):
    forged = make_token(key=ec.generate_private_key(ec.SECP256R1()))
    assert server.ask(**bearer(forged)).status_code == 401


def test_unsigned_token_is_rejected(server):
    unsigned = jwt.encode({"sub": "ada", "aud": "authenticated"}, "", algorithm="none")
    assert server.ask(**bearer(unsigned)).status_code == 401


def test_database_is_called_with_the_students_own_token(server):
    token = make_token()
    server.ask(**bearer(token))
    assert server.db.tokens == {f"Bearer {token}"}
