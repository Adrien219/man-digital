import uuid

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.member import Member
from app.models.user import User, UserRole
from app.services.auth import create_first_super_admin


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
