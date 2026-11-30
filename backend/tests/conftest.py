from collections.abc import Iterator
from contextlib import contextmanager
from pathlib import Path

import pytest
from alembic.config import Config
from sqlalchemy import Connection, Engine, create_engine, text

from alembic import command
from app.core.config import get_settings

BACKEND_DIR = Path(__file__).resolve().parents[1]


def alembic_config(connection: Connection) -> Config:
    config = Config(str(BACKEND_DIR / "alembic.ini"))
    config.set_main_option("script_location", str(BACKEND_DIR / "alembic"))
    config.attributes["connection"] = connection
    return config


@contextmanager
def temporary_database(suffix: str) -> Iterator[Engine]:
    """Crée une base jetable `<POSTGRES_DB>_<suffix>` (jamais la base de dev) puis la supprime."""
    settings = get_settings()
    name = f"{settings.postgres_db}_{suffix}"
    admin_engine = create_engine(settings.database_url, isolation_level="AUTOCOMMIT")
    quoted = admin_engine.dialect.identifier_preparer.quote(name)
    with admin_engine.connect() as admin:
        admin.execute(text(f"DROP DATABASE IF EXISTS {quoted} WITH (FORCE)"))
        admin.execute(text(f"CREATE DATABASE {quoted}"))
    engine = create_engine(settings.database_url.set(database=name))
    try:
        yield engine
    finally:
        engine.dispose()
        with admin_engine.connect() as admin:
            admin.execute(text(f"DROP DATABASE IF EXISTS {quoted} WITH (FORCE)"))
        admin_engine.dispose()


@pytest.fixture(scope="session")
def migrated_engine() -> Iterator[Engine]:
    with temporary_database("test") as engine:
        with engine.begin() as connection:
            command.upgrade(alembic_config(connection), "head")
        yield engine


@pytest.fixture
def connection(migrated_engine: Engine) -> Iterator[Connection]:
    """Connexion dont la transaction est annulée à la fin de chaque test."""
    with migrated_engine.connect() as conn:
        transaction = conn.begin()
        try:
            yield conn
        finally:
            transaction.rollback()
