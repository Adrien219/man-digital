import uuid
from collections.abc import Callable, Iterator

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.core.security import hash_password, verify_password
from app.main import app
from app.models.audit import AuditLog
from app.models.member import Member
from app.models.user import User, UserRole

PASSWORD = "ancien-secret"
AddUser = Callable[[UserRole], User]
Login = Callable[[User], None]


@pytest.fixture()
def add_user(db_session: Session) -> AddUser:
    counter = 0

    def add(role: UserRole) -> User:
        nonlocal counter
        counter += 1
        user = User(
            phone_number=f"+2438200001{counter:02d}",
            password_hash=hash_password(PASSWORD),
            role=role.value,
            is_active=True,
        )
        db_session.add(user)
        db_session.commit()
        return user

    return add


@pytest.fixture()
def login() -> Iterator[Login]:
    def _login(user: User) -> None:
        app.dependency_overrides[get_current_user] = lambda: user

    yield _login
    app.dependency_overrides.pop(get_current_user, None)


def test_super_admin_modifie_un_compte(
    db_client: TestClient, db_session: Session, add_user: AddUser, login: Login
) -> None:
    admin, target = add_user(UserRole.SUPER_ADMIN), add_user(UserRole.MEMBER)
    member = Member(first_name="Lié", last_name="Demo", status="converti")
    db_session.add(member)
    db_session.commit()
    login(admin)
    r = db_client.patch(
        f"/api/v1/admin/users/{target.id}",
        json={
            "phone_number": "+243820000099",
            "password": "nouveau-secret",
            "member_id": str(member.id),
            "role": "treasurer",
        },
    )
    assert r.status_code == 200
    assert r.json()["phone_number"] == "+243820000099"
    assert r.json()["member_id"] == str(member.id)
    assert r.json()["role"] == "treasurer"
    assert verify_password("nouveau-secret", target.password_hash)

    entry = db_session.execute(
        select(AuditLog).where(AuditLog.entity_id == target.id, AuditLog.action == "update")
    ).scalar_one()
    assert entry.user_id == admin.id
    assert entry.after is not None and entry.after["password_changed"] is True
    assert "nouveau-secret" not in str(entry.after)
    assert "hash" not in str(entry.after)

    # Un champ absent n'est pas modifié ; `null` détache la fiche membre.
    r = db_client.patch(f"/api/v1/admin/users/{target.id}", json={"member_id": None})
    assert (r.json()["member_id"], r.json()["role"]) == (None, "treasurer")


def test_un_pasteur_ne_gere_pas_les_comptes(
    db_client: TestClient, add_user: AddUser, login: Login
) -> None:
    pastor, admin = add_user(UserRole.PASTOR), add_user(UserRole.SUPER_ADMIN)
    login(pastor)
    r = db_client.patch(f"/api/v1/admin/users/{admin.id}", json={"password": "pris-en-main"})
    assert r.status_code == 403
    assert verify_password(PASSWORD, admin.password_hash)
    r = db_client.post(
        "/api/v1/admin/users",
        json={"phone_number": "+243820000088", "password": "secret123", "role": "super_admin"},
    )
    assert r.status_code == 403
    assert db_client.get("/api/v1/admin/users").status_code == 200


def test_super_admin_ne_peut_pas_se_bloquer(
    db_client: TestClient, add_user: AddUser, login: Login
) -> None:
    admin = add_user(UserRole.SUPER_ADMIN)
    login(admin)
    for changes in ({"role": "member"}, {"is_active": False}):
        r = db_client.patch(f"/api/v1/admin/users/{admin.id}", json=changes)
        assert r.status_code == 400


def test_modification_de_compte_invalide(
    db_client: TestClient, add_user: AddUser, login: Login
) -> None:
    admin, target = add_user(UserRole.SUPER_ADMIN), add_user(UserRole.MEMBER)
    login(admin)
    url = f"/api/v1/admin/users/{target.id}"
    assert db_client.patch(url, json={"password": "court"}).status_code == 422
    assert db_client.patch(url, json={"role": "roi"}).status_code == 400
    assert db_client.patch(url, json={"member_id": str(uuid.uuid4())}).status_code == 404


def test_changer_son_mot_de_passe(db_client: TestClient, add_user: AddUser, login: Login) -> None:
    user = add_user(UserRole.MEMBER)
    login(user)
    url = "/api/v1/auth/change-password"
    r = db_client.post(url, json={"current_password": "faux", "new_password": "nouveau-secret"})
    assert r.status_code == 400
    assert verify_password(PASSWORD, user.password_hash)

    r = db_client.post(url, json={"current_password": PASSWORD, "new_password": "nouveau-secret"})
    assert r.status_code == 204
    assert verify_password("nouveau-secret", user.password_hash)


def test_changer_son_mot_de_passe_sans_connexion(db_client: TestClient) -> None:
    r = db_client.post(
        "/api/v1/auth/change-password",
        json={"current_password": "x", "new_password": "nouveau-secret"},
    )
    assert r.status_code == 401


def test_creer_un_compte_lie_a_une_fiche_membre(
    db_client: TestClient, db_session: Session, add_user: AddUser, login: Login
) -> None:
    admin = add_user(UserRole.SUPER_ADMIN)
    member = Member(first_name="Nouveau", last_name="Compte", status="converti")
    db_session.add(member)
    db_session.commit()
    login(admin)
    payload = {
        "phone_number": "+243820000077",
        "password": "secret123",
        "role": "secretary",
        "member_id": str(member.id),
    }
    r = db_client.post("/api/v1/admin/users", json=payload)
    assert r.status_code == 201
    assert r.json()["member_id"] == str(member.id)

    # Le compte est présenté par le nom de sa fiche, pas seulement son numéro.
    listed = {u["phone_number"]: u for u in db_client.get("/api/v1/admin/users").json()["items"]}
    assert listed["+243820000077"]["display_name"] == "Nouveau Compte"
    assert listed[admin.phone_number]["display_name"] is None
    created = db_session.get(User, uuid.UUID(r.json()["id"]))
    login(created)
    assert db_client.get("/api/v1/admin/me").json()["display_name"] == "Nouveau Compte"
    login(admin)

    # Une fiche membre ne peut porter qu'un seul compte.
    r = db_client.post("/api/v1/admin/users", json={**payload, "phone_number": "+243820000078"})
    assert r.status_code == 409
    r = db_client.post(
        "/api/v1/admin/users",
        json={**payload, "phone_number": "+243820000079", "member_id": str(uuid.uuid4())},
    )
    assert r.status_code == 404


def test_journal_d_audit_filtre_et_auteur(
    db_client: TestClient, add_user: AddUser, login: Login
) -> None:
    admin = add_user(UserRole.SUPER_ADMIN)
    login(admin)
    r = db_client.post(
        "/api/v1/admin/users",
        json={"phone_number": "+243820000066", "password": "secret123", "role": "member"},
    )
    assert r.status_code == 201

    r = db_client.get("/api/v1/admin/audit-logs", params={"table_name": "users"})
    assert r.status_code == 200
    items = r.json()["items"]
    assert items and all(item["table_name"] == "users" for item in items)
    assert items[0]["user_phone_number"] == admin.phone_number

    r = db_client.get("/api/v1/admin/audit-logs", params={"table_name": "families"})
    assert r.json()["total"] == 0


def test_journal_d_audit_refuse_aux_non_administrateurs(
    db_client: TestClient, add_user: AddUser, login: Login
) -> None:
    login(add_user(UserRole.SECRETARY))
    assert db_client.get("/api/v1/admin/audit-logs").status_code == 403
