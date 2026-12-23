from collections.abc import Iterator
from contextlib import contextmanager

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app import cli_prompts, super_admin
from app.models.audit import AuditLog
from app.models.user import User
from app.services.auth import create_first_super_admin, list_super_admin_phones

OLD = "+243811111130"
NEW = "+243811111131"


@pytest.fixture
def run(monkeypatch: pytest.MonkeyPatch, db_session: Session):
    """Lance la commande sur la base de test, avec les saisies fournies."""

    @contextmanager
    def session() -> Iterator[Session]:
        yield db_session

    monkeypatch.setattr(super_admin, "SessionLocal", session)

    def _run(action: str, phone: str, passwords: tuple[str, ...] = ()) -> int:
        answers = iter(passwords)
        monkeypatch.setattr("builtins.input", lambda _: phone)
        monkeypatch.setattr(cli_prompts.getpass, "getpass", lambda _: next(answers))
        return super_admin.main([action])

    return _run


def _login(client: TestClient, phone: str, password: str) -> int:
    payload = {"phone_number": phone, "password": password}
    return client.post("/api/v1/auth/login", json=payload).status_code


def test_remplacer_le_super_admin(run, db_client: TestClient, db_session: Session) -> None:
    create_first_super_admin(db_session, phone_number=OLD, password="ancien-secret")

    # Première saisie différente : la commande repose la question.
    typed = ("nouveau-secret", "nouveau-secrte", "nouveau-secret", "nouveau-secret")
    assert run("ajouter", NEW, typed) == 0
    assert _login(db_client, NEW, "nouveau-secret") == 200

    assert run("desactiver", OLD) == 0
    assert _login(db_client, OLD, "ancien-secret") == 401
    assert _login(db_client, NEW, "nouveau-secret") == 200
    assert list_super_admin_phones(db_session) == [NEW]

    # Le compte reste en base et les deux actions sont tracées, sans mot de passe.
    old = db_session.execute(select(User).where(User.phone_number == OLD)).scalar_one()
    assert old.is_active is False
    logs = db_session.execute(select(AuditLog)).scalars().all()
    assert {log.action for log in logs} == {"create", "update"}
    assert "secret" not in str([(log.before, log.after) for log in logs])


def test_dernier_super_admin_non_desactivable(run, db_session: Session, capsys) -> None:
    create_first_super_admin(db_session, phone_number=OLD, password="ancien-secret")
    assert run("desactiver", OLD) == 1
    assert "dernier super administrateur" in capsys.readouterr().err
    assert list_super_admin_phones(db_session) == [OLD]


def test_ajout_refuse_un_numero_deja_utilise(run, db_session: Session, capsys) -> None:
    create_first_super_admin(db_session, phone_number=OLD, password="ancien-secret")
    assert run("ajouter", OLD, ("nouveau-secret", "nouveau-secret")) == 1
    assert "déjà utilisé" in capsys.readouterr().err


def test_ajout_refuse_un_numero_invalide(run, db_session: Session, capsys) -> None:
    assert run("ajouter", "0811111131", ("nouveau-secret", "nouveau-secret")) == 1
    assert "Numéro invalide" in capsys.readouterr().err
    assert list_super_admin_phones(db_session) == []


def test_desactivation_refuse_un_numero_inconnu(run, db_session: Session, capsys) -> None:
    create_first_super_admin(db_session, phone_number=OLD, password="ancien-secret")
    assert run("desactiver", NEW) == 1
    assert "Aucun super administrateur actif" in capsys.readouterr().err
