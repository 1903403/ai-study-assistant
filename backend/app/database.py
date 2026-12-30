"""Reads and writes Supabase *as the student*.

Every request carries the student's own token, so Row Level Security applies
here just as it does in the app. Even a bug in this file could not expose
another student's chats, and the server needs no Supabase secret key.
"""

from dataclasses import dataclass
from typing import Any, Literal

import httpx

Role = Literal["user", "assistant"]


class DatabaseError(Exception):
    """Supabase could not be reached or refused the request."""


@dataclass(frozen=True)
class Chat:
    id: str
    title: str
    summary: str
    summary_upto: int


@dataclass(frozen=True)
class Message:
    id: str
    seq: int
    role: Role
    content: str


class Database:
    def __init__(self, client: httpx.AsyncClient, url: str, key: str, token: str):
        self._client = client
        self._base = f"{url}/rest/v1"
        self._headers = {"apikey": key, "Authorization": f"Bearer {token}"}

    async def _call(self, method: str, path: str, **kwargs: Any) -> Any:
        headers = self._headers | kwargs.pop("headers", {})
        try:
            r = await self._client.request(
                method, f"{self._base}/{path}", headers=headers, **kwargs
            )
            r.raise_for_status()
        except httpx.HTTPError as e:
            raise DatabaseError(f"{method} {path} failed") from e
        return r.json() if r.content else None

    async def get_profile(self) -> dict[str, Any]:
        # RLS returns only this student's row, so no filter is needed.
        rows = await self._call("GET", "profiles", params={"select": "*", "limit": 1})
        return rows[0] if rows else {}

    async def get_chat(self, chat_id: str) -> Chat | None:
        """The chat, or None if it doesn't exist or isn't this student's."""
        rows = await self._call(
            "GET",
            "chats",
            params={"select": "id,title,summary,summary_upto", "id": f"eq.{chat_id}"},
        )
        return Chat(**rows[0]) if rows else None

    async def get_messages(
        self, chat_id: str, after: int = 0, limit: int = 60
    ) -> list[Message]:
        """The newest `limit` messages numbered above `after`, oldest first."""
        rows = await self._call(
            "GET",
            "messages",
            params={
                "select": "id,seq,role,content",
                "chat_id": f"eq.{chat_id}",
                "seq": f"gt.{after}",
                "order": "seq.desc",
                "limit": limit,
            },
        )
        return [Message(**r) for r in reversed(rows)]

    async def add_message(
        self, chat_id: str, message_id: str, role: Role, content: str
    ) -> None:
        """Saves a message. Saving the same id twice does nothing."""
        await self._call(
            "POST",
            "messages",
            params={"on_conflict": "id"},
            headers={"Prefer": "resolution=ignore-duplicates,return=minimal"},
            json={
                "id": message_id,
                "chat_id": chat_id,
                "role": role,
                "content": content,
            },
        )

    async def update_chat(self, chat_id: str, **fields: Any) -> None:
        await self._call("PATCH", "chats", params={"id": f"eq.{chat_id}"}, json=fields)

    async def use_daily_message(self, limit: int) -> int:
        """Counts one message. Returns how many are left, or -1 if none were."""
        return await self._call(
            "POST", "rpc/use_daily_message", json={"daily_limit": limit}
        )
