import os
from collections.abc import Iterator
from contextlib import contextmanager
from pathlib import Path

import pytest
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import Connection, Engine, create_engine, text
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session

# Variables minimales pour importer l'application lors des tests.
os.environ.setdefault("POSTGRES_USER", "u")
os.environ.setdefault("POSTGRES_PASSWORD", "p")
os.environ.setdefault("POSTGRES_DB", "d")
os.environ.setdefault("POSTGRES_HOST", "db")
os.environ.setdefault("REDIS_URL", "redis://redis:6379/0")
os.environ.setdefault("JWT_SECRET", "test-secret")

from alembic import command  # noqa: E402
from app.api.v1 import admin as admin_api  # noqa: E402
from app.api.v1 import auth as auth_api  # noqa: E402
from app.core.config import get_settings  # noqa: E402
from app.core.dependencies import get_current_user  # noqa: E402
from app.core.rate_limit import reset_login_rate_limits  # noqa: E402
from app.db.session import get_db  # noqa: E402
from app.main import app  # noqa: E402
from app.models.user import User, UserRole  # noqa: E402

BACKEND_DIR = Path(__file__).resolve().parents[1]


def alembic_config(connection: Connection) -> Config:
    config = Config(str(BACKEND_DIR / "alembic.ini"))
    config.set_main_option("script_location", str(BACKEND_DIR / "alembic"))
    config.attributes["connection"] = connection
    return config


@contextmanager
def temporary_database(suffix: str) -> Iterator[Engine]:
    """Crée une base jetable `<POSTGRES_DB>_<suffix>` puis la supprime (jamais la base de dev)."""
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
    try:
        with temporary_database("test") as engine:
            with engine.begin() as connection:
                command.upgrade(alembic_config(connection), "head")
            yield engine
    except OperationalError as exc:
        pytest.skip(f"Base PostgreSQL indisponible pour les tests d'intégration: {exc}")


@pytest.fixture
def connection(migrated_engine: Engine) -> Iterator[Connection]:
    """Connexion dont la transaction est annulée à la fin de chaque test."""
    with migrated_engine.connect() as conn:
        transaction = conn.begin()
        try:
            yield conn
        finally:
            transaction.rollback()


@pytest.fixture()
def db_session(connection: Connection) -> Iterator[Session]:
    session = Session(bind=connection)
    try:
        yield session
    finally:
        session.close()


@pytest.fixture()
def db_client(db_session: Session) -> Iterator[TestClient]:
    def override_get_db():
        yield db_session

    app.dependency_overrides[get_db] = override_get_db
    yield TestClient(app)
    app.dependency_overrides.clear()


class FakeAuthService:
    def __init__(self) -> None:
        self.users: dict[str, dict] = {}

    def register_user(self, db, *, phone_number, password, role, member_id):
        if phone_number in self.users:
            from fastapi import HTTPException

            raise HTTPException(status_code=409, detail="Ce numéro de téléphone est déjà utilisé.")
        user = {
            "id": "u1",
            "phone_number": phone_number,
            "role": role.value if hasattr(role, "value") else role,
            "member_id": member_id,
            "is_active": True,
        }
        self.users[phone_number] = {"password": password, **user}
        return user

    def authenticate_user(self, db, *, phone_number, password):
        from fastapi import HTTPException

        from app.services.auth import AuthTokens

        rec = self.users.get(phone_number)
        if not rec or rec["password"] != password:
            raise HTTPException(
                status_code=401,
                detail="Numéro de téléphone ou mot de passe incorrect.",
            )
        return AuthTokens(access_token="access-token", refresh_token="refresh-token")

    def refresh_tokens(self, db, *, refresh_token):
        from fastapi import HTTPException

        from app.services.auth import AuthTokens

        if refresh_token != "refresh-token":
            raise HTTPException(
                status_code=401,
                detail="Jeton de rafraîchissement invalide ou expiré.",
            )
        return AuthTokens(access_token="access-token-2", refresh_token="refresh-token-2")


@pytest.fixture(autouse=True)
def _reset_limits():
    reset_login_rate_limits()
    yield
    reset_login_rate_limits()


@pytest.fixture()
def client(monkeypatch: pytest.MonkeyPatch) -> TestClient:
    fake = FakeAuthService()
    monkeypatch.setattr(auth_api.auth_service, "register_user", fake.register_user)
    monkeypatch.setattr(auth_api.auth_service, "authenticate_user", fake.authenticate_user)
    monkeypatch.setattr(auth_api.auth_service, "refresh_tokens", fake.refresh_tokens)
    return TestClient(app)


@pytest.fixture()
def auth_headers_member():
    def fake_current_user():
        return User(
            phone_number="+243811111111",
            password_hash="x",
            role=UserRole.MEMBER.value,
            is_active=True,
        )

    app.dependency_overrides[admin_api.get_current_user] = fake_current_user
    yield {"Authorization": "Bearer test"}
    app.dependency_overrides.clear()


@pytest.fixture()
def auth_headers_admin():
    def fake_current_user():
        return User(
            phone_number="+243822222222",
            password_hash="x",
            role=UserRole.SUPER_ADMIN.value,
            is_active=True,
        )

    app.dependency_overrides[admin_api.get_current_user] = fake_current_user
    yield {"Authorization": "Bearer test"}
    app.dependency_overrides.clear()


@pytest.fixture()
def as_staff_user(db_session: Session):
    user = User(
        phone_number="+243800000001",
        password_hash="x",
        role=UserRole.SECRETARY.value,
        is_active=True,
    )
    db_session.add(user)
    db_session.commit()
    db_session.refresh(user)
    app.dependency_overrides[get_current_user] = lambda: user
    yield user
    app.dependency_overrides.pop(get_current_user, None)


@pytest.fixture()
def as_member_user(db_session: Session):
    user = User(
        phone_number="+243800000002",
        password_hash="x",
        role=UserRole.MEMBER.value,
        is_active=True,
    )
    db_session.add(user)
    db_session.commit()
    db_session.refresh(user)
    app.dependency_overrides[get_current_user] = lambda: user
    yield user
    app.dependency_overrides.pop(get_current_user, None)
