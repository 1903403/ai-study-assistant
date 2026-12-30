"""Settings, read from environment variables (or backend/.env on a laptop)."""

from functools import lru_cache
from typing import Literal

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    supabase_url: str
    supabase_publishable_key: str

    # SecretStr prints as "**********", so the key can't leak into logs.
    gemini_api_key: SecretStr = SecretStr("")
    ai_provider: Literal["gemini", "fake"] = "gemini"
    gemini_model: str = "gemini-3.8-flash"

    # AI messages each student may send per day (protects the free quota).
    daily_message_limit: int = 30

    # Websites whose JavaScript may call this API, separated by commas. The
    # phone app isn't a website, so it isn't affected by this.
    allowed_origins: str = "http://localhost:5000"

    @property
    def origins(self) -> list[str]:
        return [o.strip() for o in self.allowed_origins.split(",") if o.strip()]


@lru_cache
def get_settings() -> Settings:
    """Loads settings once, then reuses them."""
    return Settings()
