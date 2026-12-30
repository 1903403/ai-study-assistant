"""The interface every AI provider follows.

The rest of the service only knows about `AiProvider`. Moving from Gemini to
another model means writing one new class, and tests use a fake one.
"""

from collections.abc import AsyncIterator
from dataclasses import dataclass
from typing import Literal, Protocol


@dataclass(frozen=True)
class Turn:
    """One message in the conversation, as sent to the model."""

    role: Literal["user", "assistant"]
    text: str


class AiError(Exception):
    """The AI failed. The message is safe to show to students."""


class AiProvider(Protocol):
    def stream(self, system: str, turns: list[Turn]) -> AsyncIterator[str]:
        """Yields the reply piece by piece as it is written."""
        ...

    async def complete(self, system: str, turns: list[Turn]) -> str:
        """Returns the whole reply at once."""
        ...
