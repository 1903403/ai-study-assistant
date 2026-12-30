"""A pretend AI for tests, and for trying the app without a Gemini key."""

import asyncio
from collections.abc import AsyncIterator

from .base import AiError, Turn


class FakeAi:
    def __init__(self, reply: str | None = None, fail_after: int | None = None):
        self.reply = reply
        self.fail_after = fail_after  # raise an error after this many pieces
        self.calls: list[tuple[str, list[Turn]]] = []  # what it was asked

    async def stream(self, system: str, turns: list[Turn]) -> AsyncIterator[str]:
        self.calls.append((system, turns))
        reply = self.reply or f"(Fake tutor) You asked: {turns[-1].text}"
        for i, word in enumerate(reply.split(" ")):
            if i == self.fail_after:
                raise AiError("Your tutor is busy. Try again in a minute.")
            await asyncio.sleep(0)
            yield word if i == 0 else f" {word}"

    async def complete(self, system: str, turns: list[Turn]) -> str:
        return "".join([piece async for piece in self.stream(system, turns)])
