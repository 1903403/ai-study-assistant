"""The Gemini provider. This is the only file that talks to Google."""

import logging
from collections.abc import AsyncIterator

import httpx
from google import genai
from google.genai import errors, types

from .base import AiError, Turn

log = logging.getLogger(__name__)

# Many students are under 18, so set the filters ourselves instead of relying
# on defaults that change between models.
SAFETY = [
    types.SafetySetting(
        category=category,
        threshold=types.HarmBlockThreshold.BLOCK_MEDIUM_AND_ABOVE,
    )
    for category in (
        types.HarmCategory.HARM_CATEGORY_HARASSMENT,
        types.HarmCategory.HARM_CATEGORY_HATE_SPEECH,
        types.HarmCategory.HARM_CATEGORY_SEXUALLY_EXPLICIT,
        types.HarmCategory.HARM_CATEGORY_DANGEROUS_CONTENT,
    )
]


class GeminiAi:
    def __init__(self, api_key: str, model: str):
        self._client = genai.Client(
            api_key=api_key,
            http_options=types.HttpOptions(timeout=90_000),  # milliseconds
        )
        self._model = model

    async def stream(self, system: str, turns: list[Turn]) -> AsyncIterator[str]:
        contents = [
            types.Content(
                # Gemini calls the assistant "model".
                role="model" if t.role == "assistant" else "user",
                parts=[types.Part.from_text(text=t.text)],
            )
            for t in turns
        ]
        config = types.GenerateContentConfig(
            system_instruction=system,
            max_output_tokens=8192,  # includes the model's hidden thinking
            thinking_config=types.ThinkingConfig(thinking_level="low"),
            safety_settings=SAFETY,
        )
        wrote_text = False
        try:
            chunks = await self._client.aio.models.generate_content_stream(
                model=self._model, contents=contents, config=config
            )
            async for chunk in chunks:
                if chunk.text:
                    wrote_text = True
                    yield chunk.text
        except errors.APIError as e:
            # Log the details for us; show something friendly to the student.
            log.warning("Gemini error %s: %s", e.code, e.message)
            if e.code == 429:
                raise AiError(
                    "Your tutor is getting a lot of questions right now. "
                    "Try again in a minute."
                ) from e
            raise AiError("Your tutor had a problem. Please try again.") from e
        except (httpx.HTTPError, OSError, TimeoutError) as e:
            log.warning("Could not reach Gemini: %s", type(e).__name__)
            raise AiError("Your tutor took too long. Please try again.") from e
        if not wrote_text:
            # Usually a safety filter.
            raise AiError("I can't answer that one. Try asking it another way.")

    async def complete(self, system: str, turns: list[Turn]) -> str:
        return "".join([piece async for piece in self.stream(system, turns)])
