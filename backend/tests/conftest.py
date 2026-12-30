"""Shared test setup: a pretend Supabase and real signed tokens.

Nothing here touches the internet. FakeSupabase answers the same web requests
the real one would, so the service's own code runs unchanged.
"""

import json
import time
from collections.abc import Iterator
from types import SimpleNamespace
from uuid import uuid4

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi.testclient import TestClient

from app import auth
from app.ai.fake import FakeAi
from app.config import Settings
from app.main import create_app

URL = "https://test.supabase.co"
KEY = ec.generate_private_key(ec.SECP256R1())


def make_token(key: ec.EllipticCurvePrivateKey = KEY, **changes: object) -> str:
    claims = {
        "sub": "ada",
        "aud": "authenticated",
        "iss": f"{URL}/auth/v1",
        "exp": int(time.time()) + 600,
    } | changes
    claims = {k: v for k, v in claims.items() if v is not None}
    return jwt.encode(claims, key, algorithm="ES256", headers={"kid": "k1"})


class FakeSupabase:
    def __init__(self) -> None:
        self.chat = {
            "id": str(uuid4()),
            "title": "New chat",
            "summary": "",
            "summary_upto": 0,
        }
        self.messages: list[dict] = []
        self.profile = {"first_name": "Ada", "school_class": "SS2"}
        self.used = 0
        self.down = False
        self.tokens: set[str] = set()

    def add(self, role: str, content: str, id: str | None = None) -> None:
        self.messages.append(
            {
                "id": id or str(uuid4()),
                "seq": len(self.messages) + 1,
                "role": role,
                "content": content,
            }
        )

    def handle(self, request: httpx.Request) -> httpx.Response:
        self.tokens.add(request.headers["authorization"])
        if self.down:
            return httpx.Response(500)
        path = request.url.path.removeprefix("/rest/v1/")
        params = request.url.params
        body = json.loads(request.content) if request.content else {}
        match request.method, path:
            case "GET", "profiles":
                return httpx.Response(200, json=[self.profile])
            case "GET", "chats":
                found = params["id"] == f"eq.{self.chat['id']}"
                return httpx.Response(200, json=[self.chat] if found else [])
            case "PATCH", "chats":
                self.chat |= body
                return httpx.Response(204)
            case "GET", "messages":
                after = int(params["seq"].removeprefix("gt."))
                rows = [m for m in self.messages if m["seq"] > after]
                return httpx.Response(200, json=rows[::-1][: int(params["limit"])])
            case "POST", "messages":
                if all(m["id"] != body["id"] for m in self.messages):
                    self.add(body["role"], body["content"], body["id"])
                return httpx.Response(201)
            case "POST", "rpc/use_daily_message":
                if self.used >= body["daily_limit"]:
                    return httpx.Response(200, json=-1)
                self.used += 1
                return httpx.Response(200, json=body["daily_limit"] - self.used)
        raise AssertionError(f"Unexpected request: {request.method} {path}")


class Server:
    """What tests use: the client, the pretend database and the pretend AI."""

    def __init__(self, client: TestClient, db: FakeSupabase, ai: FakeAi):
        self.client, self.db, self.ai = client, db, ai

    def ask(self, text: str = "What is osmosis?", id: str | None = None, **kwargs):
        kwargs.setdefault("headers", {"Authorization": f"Bearer {make_token()}"})
        chat_id = kwargs.pop("chat_id", self.db.chat["id"])
        return self.client.post(
            f"/chats/{chat_id}/messages",
            json={"id": id or str(uuid4()), "text": text},
            **kwargs,
        )


def events(response: httpx.Response) -> list[dict]:
    assert response.status_code == 200, response.text
    return [
        json.loads(line.removeprefix("data: "))
        for line in response.text.splitlines()
        if line
    ]


@pytest.fixture
def server(monkeypatch: pytest.MonkeyPatch) -> Iterator[Server]:
    keys = SimpleNamespace(
        get_signing_key_from_jwt=lambda _: SimpleNamespace(key=KEY.public_key())
    )
    monkeypatch.setattr(auth, "get_key_client", lambda _: keys)
    settings = Settings(
        _env_file=None,
        supabase_url=URL,
        supabase_publishable_key="public",
        daily_message_limit=3,
    )
    db, ai = FakeSupabase(), FakeAi()
    app = create_app(settings, ai)
    with TestClient(app) as client:
        app.state.http = httpx.AsyncClient(transport=httpx.MockTransport(db.handle))
        yield Server(client, db, ai)
