from fastapi.testclient import TestClient
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.audit import AuditLog
from app.models.member import Member


def test_members_crud_nominal_et_soft_delete(
    db_client: TestClient, db_session: Session, as_staff_user
) -> None:
    payload = {
        "first_name": "Jean",
        "last_name": "Demo",
        "phone_number": "+243900000010",
        "status": "converti",
    }
    r = db_client.post("/api/v1/members", json=payload)
    assert r.status_code == 201
    created = r.json()
    member_id = created["id"]
    assert created["first_name"] == "Jean"

    r = db_client.get("/api/v1/members?page=1&size=20&q=Demo")
    assert r.status_code == 200
    listing = r.json()
    assert listing["total"] == 1
    assert listing["items"][0]["id"] == member_id

    r = db_client.get(f"/api/v1/members/{member_id}")
    assert r.status_code == 200

    r = db_client.patch(f"/api/v1/members/{member_id}", json={"email": "jean.demo@example.test"})
    assert r.status_code == 200
    assert r.json()["email"] == "jean.demo@example.test"

    r = db_client.delete(f"/api/v1/members/{member_id}")
    assert r.status_code == 204

    # Soft delete: l'API ne le retourne plus.
    r = db_client.get(f"/api/v1/members/{member_id}")
    assert r.status_code == 404

    # La ligne existe toujours en base avec deleted_at renseigné.
    member = db_session.get(Member, member_id)
    assert member is not None
    assert member.deleted_at is not None

    audit_count = db_session.execute(
        select(func.count()).select_from(AuditLog).where(AuditLog.table_name == "members")
    ).scalar_one()
    assert audit_count >= 3  # create + update + delete


def test_member_permission_refusee_pour_role_membre(
    db_client: TestClient, db_session: Session, as_member_user
) -> None:
    payload = {"first_name": "A", "last_name": "B", "status": "visiteur"}
    r = db_client.post("/api/v1/members", json=payload)
    assert r.status_code == 403


def test_membre_peut_modifier_son_propre_profil_seulement(
    db_client: TestClient, db_session: Session, as_member_user
) -> None:
    # Créer un membre "soi" directement en DB puis lier l'utilisateur.
    self_member = Member(first_name="Self", last_name="User", status="membre_baptise")
    other = Member(first_name="Other", last_name="User", status="visiteur")
    db_session.add_all([self_member, other])
    db_session.commit()
    db_session.refresh(self_member)
    db_session.refresh(other)

    as_member_user.member_id = self_member.id
    db_session.add(as_member_user)
    db_session.commit()

    # Peut lire/modifier son propre profil.
    r = db_client.get(f"/api/v1/members/{self_member.id}")
    assert r.status_code == 200
    r = db_client.patch(f"/api/v1/members/{self_member.id}", json={"last_name": "Updated"})
    assert r.status_code == 200
    assert r.json()["last_name"] == "Updated"

    # Ne peut pas modifier un autre profil.
    r = db_client.patch(f"/api/v1/members/{other.id}", json={"last_name": "Hack"})
    assert r.status_code == 403

    # Ne peut pas changer son propre statut (réservé staff).
    r = db_client.patch(f"/api/v1/members/{self_member.id}", json={"status": "visiteur"})
    assert r.status_code == 403


def test_families_crud_nominal_et_soft_delete(
    db_client: TestClient, db_session: Session, as_staff_user
) -> None:
    r = db_client.post("/api/v1/families", json={"name": "Famille Demo", "address": "Lubumbashi"})
    assert r.status_code == 201
    family_id = r.json()["id"]

    r = db_client.get("/api/v1/families?page=1&size=20")
    assert r.status_code == 200
    assert r.json()["total"] == 1

    r = db_client.patch(f"/api/v1/families/{family_id}", json={"name": "Famille Mise a jour"})
    assert r.status_code == 200
    assert r.json()["name"] == "Famille Mise a jour"

    r = db_client.delete(f"/api/v1/families/{family_id}")
    assert r.status_code == 204

    r = db_client.get(f"/api/v1/families/{family_id}")
    assert r.status_code == 404
