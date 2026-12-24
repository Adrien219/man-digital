"""Notifications de travail : chacun voit ce qui l'attend selon son rôle."""

from collections.abc import Iterator

import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.main import app
from app.models.user import User, UserRole
from tests.api.v1.test_accounting import _account, _expense, _income, _sheet

API = "/api/v1"


@pytest.fixture()
def users(db_session: Session) -> Iterator[dict[UserRole, User]]:
    created: dict[UserRole, User] = {}
    for index, role in enumerate(
        (
            UserRole.DEPARTMENT_LEADER,
            UserRole.PASTOR,
            UserRole.TREASURER,
            UserRole.SECRETARY,
            UserRole.MEMBER,
        )
    ):
        created[role] = User(
            phone_number=f"+2438200002{index:02d}",
            password_hash="x",
            role=role.value,
            is_active=True,
        )
        db_session.add(created[role])
    db_session.commit()
    yield created
    app.dependency_overrides.pop(get_current_user, None)


def _as(user: User) -> None:
    app.dependency_overrides[get_current_user] = lambda: user


def _kinds(client: TestClient) -> list[str]:
    r = client.get(f"{API}/notifications/a-faire")
    assert r.status_code == 200, r.text
    return [item["kind"] for item in r.json()]


def test_depense_annoncee_a_chaque_etape(
    db_client: TestClient, db_session: Session, users: dict[UserRole, User]
) -> None:
    _as(users[UserRole.TREASURER])
    cash = _account(db_session, "Caisse espèces USD")
    _income(db_session, db_client, cash, "100")

    _as(users[UserRole.DEPARTMENT_LEADER])
    r = db_client.post(f"{API}/comptabilite/depenses", json=_expense(db_session))
    url = f"{API}/comptabilite/depenses/{r.json()['id']}"
    assert _kinds(db_client) == []

    _as(users[UserRole.PASTOR])
    items = db_client.get(f"{API}/notifications/a-faire").json()
    assert [i["kind"] for i in items] == ["depense_a_approuver"]
    assert items[0]["label"] == "Câbles pour la sono"
    assert items[0]["key"].endswith(":soumise")
    db_client.post(f"{url}/decision", json={"approve": True})
    assert _kinds(db_client) == []

    _as(users[UserRole.TREASURER])
    assert _kinds(db_client) == ["depense_a_payer"]
    _as(users[UserRole.DEPARTMENT_LEADER])
    assert _kinds(db_client) == ["depense_approuvee"]

    _as(users[UserRole.TREASURER])
    db_client.post(f"{url}/payer", json={"cash_account_id": cash})
    assert _kinds(db_client) == []
    _as(users[UserRole.DEPARTMENT_LEADER])
    assert _kinds(db_client) == ["depense_payee"]


def test_bordereau_a_recompter_sauf_par_le_premier_compteur(
    db_client: TestClient, db_session: Session, users: dict[UserRole, User]
) -> None:
    _as(users[UserRole.SECRETARY])
    r = db_client.post(f"{API}/comptabilite/bordereaux", json=_sheet(db_session))
    assert r.status_code == 201, r.text
    assert _kinds(db_client) == []
    _as(users[UserRole.TREASURER])
    assert _kinds(db_client) == ["bordereau_a_recompter"]


def test_un_membre_n_a_rien_a_faire_et_l_anonyme_est_refuse(
    db_client: TestClient, users: dict[UserRole, User]
) -> None:
    _as(users[UserRole.MEMBER])
    assert _kinds(db_client) == []
    app.dependency_overrides.pop(get_current_user, None)
    assert db_client.get(f"{API}/notifications/a-faire").status_code == 401
