import pytest
from pydantic import ValidationError

from app.core.config import Settings

BASE_ENV = {
    "POSTGRES_USER": "u",
    "POSTGRES_PASSWORD": "p",
    "POSTGRES_DB": "d",
    "POSTGRES_HOST": "db",
    "REDIS_URL": "redis://redis:6379/0",
}


def test_settings_nominal(monkeypatch: pytest.MonkeyPatch) -> None:
    for key, value in BASE_ENV.items():
        monkeypatch.setenv(key, value)
    monkeypatch.setenv("CORS_ORIGINS", "http://a.example, http://b.example")
    settings = Settings()
    assert settings.environment == "local"
    assert settings.postgres_port == 5432
    assert settings.cors_origins_list == ["http://a.example", "http://b.example"]


def test_environment_invalide(monkeypatch: pytest.MonkeyPatch) -> None:
    for key, value in BASE_ENV.items():
        monkeypatch.setenv(key, value)
    monkeypatch.setenv("ENVIRONMENT", "inconnu")
    with pytest.raises(ValidationError):
        Settings()


def test_database_url(monkeypatch: pytest.MonkeyPatch) -> None:
    for key, value in BASE_ENV.items():
        monkeypatch.setenv(key, value)
    monkeypatch.setenv("POSTGRES_PASSWORD", "p@ss:word/1")
    url = Settings().database_url
    assert url.drivername == "postgresql+psycopg"
    assert (url.username, url.host, url.port, url.database) == ("u", "db", 5432, "d")
    assert url.password == "p@ss:word/1"


def test_cors_localhost_tout_port_en_local(monkeypatch: pytest.MonkeyPatch) -> None:
    for key, value in BASE_ENV.items():
        monkeypatch.setenv(key, value)
    assert Settings().cors_origin_regex is not None


def test_cors_localhost_refuse_hors_local(monkeypatch: pytest.MonkeyPatch) -> None:
    for key, value in BASE_ENV.items():
        monkeypatch.setenv(key, value)
    monkeypatch.setenv("ENVIRONMENT", "production")
    assert Settings().cors_origin_regex is None
