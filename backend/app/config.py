from functools import lru_cache
from pathlib import Path
from pydantic_settings import BaseSettings, SettingsConfigDict

_backend_env = Path(__file__).resolve().parent.parent / ".env"


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=(str(_backend_env), ".env"),
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    # ── JWT ────────────────────────────────────────────────────────────────
    secret_key: str = "change-me-in-production"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 15
    refresh_token_expire_days: int = 30

    # ── Supabase ───────────────────────────────────────────────────────────
    supabase_url: str = ""
    supabase_service_key: str = ""
    database_url: str = ""          # asyncpg DSN

    # ── Document Storage ───────────────────────────────────────────────────
    storage_backend: str = "local"  # "local" | "supabase"
    upload_dir: str = "./uploads"
    api_public_base_url: str = "https://goldenhour-backend.duckdns.org"

    # ── Redis (Upstash) ────────────────────────────────────────────────────
    redis_url: str = "redis://localhost:6379"

    # ── Notifications ──────────────────────────────────────────────────────


    # ── WhatsApp (Official Meta Cloud API) ─────────────────────────────────
    whatsapp_access_token: str = ""
    whatsapp_phone_number_id: str = ""
    whatsapp_business_account_id: str = ""
    whatsapp_template_name: str = ""

    firebase_credentials_json: str = "./firebase-service-account.json"

    resend_api_key: str = ""
    from_email: str = "alerts@goldenhr.in"

    # ── Scheduled Admin Reports ────────────────────────────────────────────
    nightly_report_enabled: bool = False
    nightly_report_email: str = ""

    # ── Sentry ─────────────────────────────────────────────────────────────
    sentry_dsn: str = ""

    # ── Rate limiting / dedup ──────────────────────────────────────────────
    max_scans_per_qr_per_hour: int = 20
    notification_dedup_minutes: int = 5

    # ── Analytics (Google Analytics Measurement Protocol) ───────────────────
    ga_measurement_id: str = ""
    ga_api_secret: str = ""

    # ── AI Guidance (Gemini API) ───────────────────────────────────────────
    gemini_api_key: str = ""
    gemini_model: str = "gemini-2.5-flash"

    # ── Google Places API (Nearby Finder) ──────────────────────────────────
    google_places_api_key: str = ""

    # ── App ────────────────────────────────────────────────────────────────
    app_base_url: str = "https://goldenhr.pages.dev"
    app_env: str = "development"         # "development" | "production"

    @property
    def is_production(self) -> bool:
        return self.app_env == "production"


@lru_cache
def get_settings() -> Settings:
    """Cached singleton — import and call this everywhere."""
    return Settings()
