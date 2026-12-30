"""Studia's AI service. The only place the Gemini key lives.

Run it on a laptop from the backend folder:
    uvicorn app.main:app --reload --port 8000
"""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

import httpx
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .ai.base import AiProvider
from .ai.fake import FakeAi
from .ai.gemini import GeminiAi
from .chat import router
from .config import Settings, get_settings


def create_ai(settings: Settings) -> AiProvider:
    if settings.ai_provider == "fake":
        return FakeAi()
    key = settings.gemini_api_key.get_secret_value()
    if not key:
        raise RuntimeError("GEMINI_API_KEY is not set (see .env.example).")
    return GeminiAi(key, settings.gemini_model)


def create_app(
    settings: Settings,
    ai: AiProvider | None = None,
    transport: httpx.AsyncBaseTransport | None = None,
) -> FastAPI:
    """Builds the app. Tests pass a fake AI and a fake network (transport)."""

    @asynccontextmanager
    async def lifespan(app: FastAPI) -> AsyncIterator[None]:
        app.state.ai = ai or create_ai(settings)
        # One shared client reuses connections, which makes requests faster.
        async with httpx.AsyncClient(timeout=15, transport=transport) as client:
            app.state.http = client
            yield

    app = FastAPI(title="Studia AI service", lifespan=lifespan)
    app.dependency_overrides[get_settings] = lambda: settings
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.origins,
        allow_methods=["GET", "POST"],
        allow_headers=["Authorization", "Content-Type"],
    )
    app.include_router(router)

    @app.get("/health")
    async def health() -> dict[str, str]:
        """Used by Render, and by the app to wake the server up early."""
        return {"status": "ok"}

    return app


def __getattr__(name: str) -> FastAPI:
    # Creates `app` only when uvicorn asks for it, so importing this file in
    # tests doesn't need real settings.
    if name == "app":
        return create_app(get_settings())
    raise AttributeError(name)
