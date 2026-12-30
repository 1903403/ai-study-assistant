"""Chat memory: how the tutor remembers a long conversation cheaply.

Sending every old message each time would get slower and use up the free quota.
Instead, recent messages are sent word for word, and older ones are folded into
a short summary stored on the chat:

    [ summary of messages 1-20 ] + [ messages 21-45 word for word ]

Once more than MAX_RECENT messages are unsummarised, all but the newest
KEEP_RECENT move into the summary. Summarising in batches means one extra AI
call every ten or so messages, not one per message.
"""

import logging

from .ai.base import AiError, AiProvider, Turn
from .database import Database, DatabaseError, Message
from .prompts import SUMMARY_PROMPT

log = logging.getLogger(__name__)

KEEP_RECENT = 20
MAX_RECENT = 30


def messages_to_summarise(messages: list[Message]) -> list[Message]:
    """The oldest messages to fold in now, or [] if it isn't time yet."""
    if len(messages) <= MAX_RECENT:
        return []
    return messages[:-KEEP_RECENT]


async def update_summary(db: Database, ai: AiProvider, chat_id: str) -> None:
    """Runs after a reply has been sent, so the student never waits for it.

    If it fails, nothing is lost: the messages stay unsummarised and the next
    reply tries again.
    """
    try:
        chat = await db.get_chat(chat_id)
        if chat is None:
            return
        old = messages_to_summarise(await db.get_messages(chat_id, chat.summary_upto))
        if not old:
            return
        transcript = "\n\n".join(
            f"{'Student' if m.role == 'user' else 'Tutor'}: {m.content[:4000]}"
            for m in old
        )
        notes = await ai.complete(
            SUMMARY_PROMPT,
            [
                Turn(
                    "user",
                    f"<existing_notes>\n{chat.summary or 'None'}\n</existing_notes>"
                    f"\n\n<new_messages>\n{transcript}\n</new_messages>",
                )
            ],
        )
        await db.update_chat(
            chat_id, summary=notes.strip()[:8000], summary_upto=old[-1].seq
        )
    except (AiError, DatabaseError) as e:
        log.warning("Could not update chat summary: %s", e)
