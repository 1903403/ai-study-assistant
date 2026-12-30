"""Pressing Stop closes the connection; the partial answer must be kept."""

import anyio

from app.ai.base import Turn
from app.chat import NewMessage, send_message
from app.config import Settings
from app.database import Chat, Message


class MemoryDb:
    def __init__(self):
        self.messages: list[Message] = []

    async def get_chat(self, chat_id):
        return Chat(chat_id, "New chat", "", 0)

    async def get_messages(self, chat_id, after=0):
        return list(self.messages)

    async def add_message(self, chat_id, message_id, role, content):
        await anyio.sleep(0.01)  # a real save takes time; the shield protects it
        self.messages.append(Message(message_id, len(self.messages) + 1, role, content))

    async def update_chat(self, chat_id, **fields): ...

    async def get_profile(self):
        return {}

    async def use_daily_message(self, limit):
        return 5


class EndlessAi:
    async def stream(self, system: str, turns: list[Turn]):
        yield "Half an answer"
        await anyio.sleep_forever()


def test_stopping_keeps_the_partial_answer():
    db = MemoryDb()

    async def run():
        response = await send_message(
            chat_id="11111111-1111-1111-1111-111111111111",
            body=NewMessage(id="22222222-2222-2222-2222-222222222222", text="Hi"),
            db=db,
            ai=EndlessAi(),
            settings=Settings(
                _env_file=None, supabase_url="x", supabase_publishable_key="x"
            ),
        )
        sent = anyio.Event()

        async def send(message):
            if b"Half" in message.get("body", b""):
                sent.set()

        async def receive():
            await sent.wait()  # the student presses Stop after the first piece
            return {"type": "http.disconnect"}

        with anyio.fail_after(5):
            await response({"type": "http", "asgi": {}}, receive, send)

    anyio.run(run)
    assert [m.content for m in db.messages] == ["Hi", "Half an answer"]
