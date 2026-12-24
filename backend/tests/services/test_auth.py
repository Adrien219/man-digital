import uuid

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.audit import AuditLog
from app.models.member import Member
from app.models.user import User, UserRole
from app.services.auth import (
    create_first_super_admin,
    list_super_admin_phones,
    reset_password,
)


@pytest.mark.parametrize("role", [r.value for r in UserRole])
def test_inscription_publique_ignore_le_role_demande(
    db_client: TestClient, db_session: Session, role: str
) -> None:
    r = db_client.post(
        "/api/v1/auth/register",
        json={"phone_number": "+243811111120", "password": "secret123", "role": role},
    )
    assert r.status_code == 201
    assert r.json()["role"] == "member"
    user = db_session.execute(
        select(User).where(User.phone_number == "+243811111120")
    ).scalar_one()
    assert user.role == UserRole.MEMBER.value


def test_inscription_publique_ne_peut_pas_se_lier_a_une_fiche_membre(
    db_client: TestClient, db_session: Session
) -> None:
    member = Member(first_name="Autre", last_name="Demo", status="visiteur")
    db_session.add(member)
    db_session.commit()
    r = db_client.post(
        "/api/v1/auth/register",
        json={
            "phone_number": "+243811111121",
            "password": "secret123",
            "member_id": str(member.id),
        },
    )
    assert r.status_code == 201
    assert r.json()["member_id"] is None
    user = db_session.get(User, uuid.UUID(r.json()["id"]))
    assert user is not None
    assert user.member_id is None


def test_premier_super_admin_puis_refus_du_second(db_session: Session) -> None:
    created = create_first_super_admin(
        db_session, phone_number="+243811111122", password="secret123"
    )
    assert created["role"] == "super_admin"
    with pytest.raises(ValueError, match="existe déjà"):
        create_first_super_admin(db_session, phone_number="+243811111123", password="secret123")


def test_premier_super_admin_refuse_un_numero_deja_utilise(
    db_session: Session, as_member_user: User
) -> None:
    with pytest.raises(ValueError, match="déjà utilisé"):
        create_first_super_admin(
            db_session, phone_number=as_member_user.phone_number, password="secret123"
        )


def test_mot_de_passe_oublie_redefini_puis_connexion(
    db_client: TestClient, db_session: Session
) -> None:
    phone = "+243811111124"
    create_first_super_admin(db_session, phone_number=phone, password="ancien-secret")
    assert list_super_admin_phones(db_session) == [phone]

    reset_password(db_session, phone_number=phone, new_password="nouveau-secret")

    def login(password: str) -> int:
        payload = {"phone_number": phone, "password": password}
        return db_client.post("/api/v1/auth/login", json=payload).status_code

    assert login("ancien-secret") == 401
    assert login("nouveau-secret") == 200
    audit = db_session.execute(select(AuditLog)).scalar_one()
    assert (audit.action, audit.user_id) == ("change_password", None)


def test_mot_de_passe_oublie_refuse_un_compte_inconnu_ou_desactive(
    db_session: Session, as_member_user: User
) -> None:
    with pytest.raises(ValueError, match="Aucun compte"):
        reset_password(db_session, phone_number="+243899999999", new_password="secret123")
    as_member_user.is_active = False
    db_session.commit()
    with pytest.raises(ValueError, match="désactivé"):
        reset_password(
            db_session, phone_number=as_member_user.phone_number, new_password="secret123"
        )
