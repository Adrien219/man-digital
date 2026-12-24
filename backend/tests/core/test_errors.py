from collections.abc import Iterator

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.engine import URL
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import DATABASE_OUTDATED, DATABASE_UNREACHABLE
from app.db.session import get_db
from app.main import app
from tests.conftest import temporary_database

ORIGIN = "http://localhost:5000"


@pytest.fixture(autouse=True)
def _clear_overrides() -> Iterator[None]:
    yield
    app.dependency_overrides.clear()


def _login_with_database(url: URL) -> tuple[int, dict, str | None]:
    engine = create_engine(url)

    def override_get_db() -> Iterator[Session]:
        with Session(bind=engine) as session:
            yield session

    app.dependency_overrides[get_db] = override_get_db
    response = TestClient(app, raise_server_exceptions=False).post(
        "/api/v1/auth/login",
        json={"phone_number": "+243811111111", "password": "secret123"},
        headers={"Origin": ORIGIN},
    )
    engine.dispose()
    return (
        response.status_code,
        response.json(),
        response.headers.get("access-control-allow-origin"),
    )


def test_connexion_base_injoignable() -> None:
    url = get_settings().database_url.set(host="127.0.0.1", port=1)
    assert _login_with_database(url) == (503, {"detail": DATABASE_UNREACHABLE}, ORIGIN)


def test_connexion_base_sans_migration(migrated_engine) -> None:
    with temporary_database("sans_migration") as engine:
        result = _login_with_database(engine.url)
    assert result == (503, {"detail": DATABASE_OUTDATED}, ORIGIN)
