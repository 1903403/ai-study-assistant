"""POST /chats/{chat_id}/messages: ask a question, stream back the answer.

The reply uses Server-Sent Events: lines of `data: {json}` over one open
connection. There are three kinds of event:
    {"type": "delta", "text": "..."}       the next piece of the answer
    {"type": "done", "remaining": 12}      finished and saved
    {"type": "error", "message": "..."}    something failed part-way
"""

import json
import logging
from collections.abc import AsyncIterator
from typing import Annotated
from uuid import UUID, uuid4

import anyio
from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field, field_validator
from starlette.background import BackgroundTask

from .ai.base import AiError, AiProvider, Turn
from .auth import Student, current_student
from .config import Settings, get_settings
from .database import Database, DatabaseError, Message
from .memory import update_summary
from .prompts import build_system_prompt

log = logging.getLogger(__name__)
router = APIRouter()

MAX_REPLY = 40_000  # matches the check on messages.content in the database


class NewMessage(BaseModel):
    # Chosen by the app, so pressing "retry" can't save the question twice.
    id: UUID
    text: str = Field(max_length=4000)

    @field_validator("text")
    @classmethod
    def not_blank(cls, value: str) -> str:
        if not (value := value.strip()):
            raise ValueError("Type a question first.")
        return value


def get_ai(request: Request) -> AiProvider:
    return request.app.state.ai


def get_database(
    request: Request,
    student: Annotated[Student, Depends(current_student)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> Database:
    return Database(
        request.app.state.http,
        settings.supabase_url,
        settings.supabase_publishable_key,
        student.token,
    )


def sse(**event: object) -> str:
    return f"data: {json.dumps(event, ensure_ascii=False)}\n\n"


def make_title(text: str) -> str:
    """A chat title from its first question, cut at a word, max 60 letters."""
    line = " ".join(text.split())
    if len(line) <= 60:
        return line
    return line[:59].rsplit(" ", 1)[0] + "…"


def saved_reply(messages: list[Message], question_id: str) -> str | None:
    """The answer already saved for this question, if there is one."""
    for question, answer in zip(messages, messages[1:], strict=False):
        if question.id == question_id and answer.role == "assistant":
            return answer.content
    return None


@router.post("/chats/{chat_id}/messages")
async def send_message(
    chat_id: UUID,
    body: NewMessage,
    db: Annotated[Database, Depends(get_database)],
    ai: Annotated[AiProvider, Depends(get_ai)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> StreamingResponse:
    cid, question_id = str(chat_id), str(body.id)
    try:
        chat = await db.get_chat(cid)
        if chat is None:
            raise HTTPException(404, "This chat no longer exists.")

        # A retry after the connection dropped: the answer may already be saved.
        history = await db.get_messages(cid, chat.summary_upto)
        if (reply := saved_reply(history, question_id)) is not None:

            async def replay() -> AsyncIterator[str]:
                yield sse(type="delta", text=reply)
                yield sse(type="done", remaining=None)

            return StreamingResponse(replay(), media_type="text/event-stream")

        # Every attempt counts, including failed ones, because every attempt
        # uses up some of the shared AI quota.
        remaining = await db.use_daily_message(settings.daily_message_limit)
        if remaining < 0:
            raise HTTPException(
                429,
                f"You've used all {settings.daily_message_limit} messages for "
                "today. They reset at midnight.",
            )

        await db.add_message(cid, question_id, "user", body.text)
        if not history and chat.title == "New chat":
            await db.update_chat(cid, title=make_title(body.text))

        profile = await db.get_profile()
        history = await db.get_messages(cid, chat.summary_upto)
    except DatabaseError as e:
        log.warning("Database error: %s", e)
        raise HTTPException(503, "Could not reach your chats. Try again.") from e

    # The id must have been saved in *this* chat, not already used elsewhere.
    if not any(m.id == question_id for m in history):
        raise HTTPException(409, "That message could not be sent. Try again.")

    system = build_system_prompt(profile, chat.summary)
    turns = [Turn(m.role, m.content) for m in history]

    async def reply_events() -> AsyncIterator[str]:
        pieces: list[str] = []
        saved = False

        async def save() -> None:
            nonlocal saved
            text = "".join(pieces).strip()[:MAX_REPLY]
            if text and not saved:
                saved = True
                await db.add_message(cid, str(uuid4()), "assistant", text)

        try:
            async for piece in ai.stream(system, turns):
                pieces.append(piece)
                yield sse(type="delta", text=piece)
            await save()
            yield sse(type="done", remaining=remaining)
        except AiError as e:
            yield sse(type="error", message=str(e))
        except DatabaseError:
            yield sse(type="error", message="Your answer couldn't be saved.")
        except (anyio.get_cancelled_exc_class(), GeneratorExit):
            # The student pressed Stop or lost connection. Keep what was
            # written so far; the shield lets the save finish while everything
            # around it is being cancelled.
            with anyio.CancelScope(shield=True):
                try:
                    await save()
                except DatabaseError:
                    log.warning("Could not save a stopped reply")
            raise

    return StreamingResponse(
        reply_events(),
        media_type="text/event-stream",
        # Tell proxies not to hold the reply back until it is complete.
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
        background=BackgroundTask(update_summary, db, ai, cid),
    )
