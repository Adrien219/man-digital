from decimal import Decimal
from functools import lru_cache
from typing import Literal

from pydantic_settings import BaseSettings
from sqlalchemy.engine import URL

LOCAL_ORIGIN_REGEX = r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"


class Settings(BaseSettings):
    """Configuration de l'application, lue depuis les variables d'environnement."""

    environment: Literal["local", "staging", "production"] = "local"

    postgres_user: str
    postgres_password: str
    postgres_db: str
    postgres_host: str
    postgres_port: int = 5432

    redis_url: str

    cors_origins: str = "http://localhost"

    jwt_secret: str = "change-me-in-env"
    access_token_expire_minutes: int = 15
    refresh_token_expire_days: int = 30
    login_rate_limit_window_seconds: int = 60
    login_rate_limit_max_attempts: int = 5

    # Comptabilité (valeurs par défaut en attendant la décision du conseil).
    accounting_timezone: str = "Africa/Lubumbashi"
    # Au-dessous de ce montant, le trésorier peut approuver seul une dépense.
    # 0 = toute dépense passe par le pasteur.
    expense_self_approval_max_usd: Decimal = Decimal("0")
    expense_self_approval_max_cdf: Decimal = Decimal("0")
    # Justificatifs (photos, PDF) : dossier du volume Docker et taille maximale.
    upload_dir: str = "/data/uploads"
    upload_max_bytes: int = 5 * 1024 * 1024

    @property
    def database_url(self) -> URL:
        """URL SQLAlchemy de la base PostgreSQL (le mot de passe n'est jamais mis en forme)."""
        return URL.create(
            drivername="postgresql+psycopg",
            username=self.postgres_user,
            password=self.postgres_password,
            host=self.postgres_host,
            port=self.postgres_port,
            database=self.postgres_db,
        )

    @property
    def cors_origins_list(self) -> list[str]:
        """Origines CORS autorisées (liste séparée par des virgules dans CORS_ORIGINS)."""
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]

    @property
    def cors_origin_regex(self) -> str | None:
        """En local, accepte localhost sur tout port (`flutter run -d chrome` en change)."""
        if self.environment == "local":
            return LOCAL_ORIGIN_REGEX
        return None


@lru_cache
def get_settings() -> Settings:
    return Settings()
