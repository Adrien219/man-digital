import uuid
from datetime import UTC, datetime
from typing import Any

import pytest
from alembic.autogenerate import compare_metadata
from alembic.migration import MigrationContext
from sqlalchemy import Connection, Engine, insert, inspect, select, text, update
from sqlalchemy.exc import IntegrityError

from alembic import command
from app.db.base import Base
from app.models import AuditLog, Family, Member, MemberStatus, User, UserRole
from tests.conftest import alembic_config, temporary_database

PHONE = "+243000000001"


def _member(**values: Any) -> dict[str, Any]:
    return {"first_name": "Jonathan", "last_name": "Mulenga", "status": "converti", **values}


def _user(**values: Any) -> dict[str, Any]:
    return {"phone_number": PHONE, "password_hash": "x", "role": "member", **values}


def test_tables_et_colonnes(migrated_engine: Engine) -> None:
    inspector = inspect(migrated_engine)
    assert {"users", "members", "families", "audit_log"} <= set(inspector.get_table_names())
    for table in ("members", "families"):
        columns = {col["name"]: col for col in inspector.get_columns(table)}
        assert columns["campus_id"]["nullable"] is True
        assert "deleted_at" in columns
    assert "deleted_at" not in {col["name"] for col in inspector.get_columns("users")}
    audit_columns = {col["name"] for col in inspector.get_columns("audit_log")}
    assert {"before", "after", "created_at"} <= audit_columns
    assert "updated_at" not in audit_columns


def test_uuid_et_horodatage_generes(connection: Connection) -> None:
    member_id = connection.execute(insert(Member).values(**_member()).returning(Member.id)).scalar()
    assert isinstance(member_id, uuid.UUID)
    row = connection.execute(select(Member.created_at, Member.deleted_at)).one()
    assert row.created_at is not None
    assert row.deleted_at is None


def test_famille_et_chef_de_famille(connection: Connection) -> None:
    family_id = connection.execute(insert(Family).values(name="Famille Test").returning(Family.id))
    family_id = family_id.scalar_one()
    member_id = connection.execute(
        insert(Member).values(**_member(family_id=family_id)).returning(Member.id)
    ).scalar_one()
    connection.execute(update(Family).values(head_member_id=member_id))
    head = connection.execute(select(Family.head_member_id)).scalar_one()
    assert head == member_id


def test_telephone_utilisateur_format(connection: Connection) -> None:
    connection.execute(insert(User).values(**_user()))
    for bad_phone in ("0812345678", "+24300000001", "+2430000000012", "+243abcdefghi"):
        with pytest.raises(IntegrityError), connection.begin_nested():
            connection.execute(insert(User).values(**_user(phone_number=bad_phone)))


def test_telephone_utilisateur_unique(connection: Connection) -> None:
    connection.execute(insert(User).values(**_user()))
    with pytest.raises(IntegrityError), connection.begin_nested():
        connection.execute(insert(User).values(**_user()))


def test_role_utilisateur_valide(connection: Connection) -> None:
    for index, role in enumerate(UserRole):
        phone = f"+2430000001{index:02d}"
        connection.execute(insert(User).values(**_user(phone_number=phone, role=role)))
    with pytest.raises(IntegrityError), connection.begin_nested():
        connection.execute(insert(User).values(**_user(phone_number="+243000000999", role="admin")))


def test_statut_membre_valide(connection: Connection) -> None:
    for status in MemberStatus:
        connection.execute(insert(Member).values(**_member(status=status)))
    with pytest.raises(IntegrityError), connection.begin_nested():
        connection.execute(insert(Member).values(**_member(status="inconnu")))


def test_telephone_membre_unique_parmi_les_actifs(connection: Connection) -> None:
    first_id = connection.execute(
        insert(Member).values(**_member(phone_number=PHONE)).returning(Member.id)
    ).scalar_one()
    with pytest.raises(IntegrityError), connection.begin_nested():
        connection.execute(insert(Member).values(**_member(phone_number=PHONE)))
    connection.execute(
        update(Member).where(Member.id == first_id).values(deleted_at=datetime.now(UTC))
    )
    connection.execute(insert(Member).values(**_member(phone_number=PHONE)))
    connection.execute(insert(Member).values(**_member(phone_number=None)))
    connection.execute(insert(Member).values(**_member(phone_number=None)))


def test_un_membre_a_au_plus_un_compte(connection: Connection) -> None:
    member_id = connection.execute(insert(Member).values(**_member()).returning(Member.id))
    member_id = member_id.scalar_one()
    connection.execute(insert(User).values(**_user(member_id=member_id)))
    with pytest.raises(IntegrityError), connection.begin_nested():
        connection.execute(
            insert(User).values(**_user(phone_number="+243000000002", member_id=member_id))
        )


def test_audit_log_json(connection: Connection) -> None:
    entity_id = uuid.uuid4()
    connection.execute(
        insert(AuditLog).values(
            action="update",
            table_name="members",
            entity_id=entity_id,
            before={"last_name": "Mulenga"},
            after={"last_name": "Ilunga"},
        )
    )
    row = connection.execute(select(AuditLog.before, AuditLog.after, AuditLog.user_id)).one()
    assert row.before == {"last_name": "Mulenga"}
    assert row.after == {"last_name": "Ilunga"}
    assert row.user_id is None


def test_migration_conforme_aux_modeles(connection: Connection) -> None:
    context = MigrationContext.configure(connection, opts={"compare_type": True})
    assert compare_metadata(context, Base.metadata) == []


def test_migration_aller_retour() -> None:
    with temporary_database("test_roundtrip") as engine, engine.begin() as connection:
        config = alembic_config(connection)
        command.upgrade(config, "head")
        assert "users" in inspect(connection).get_table_names()
        command.downgrade(config, "base")
        remaining = set(inspect(connection).get_table_names()) - {"alembic_version"}
        assert remaining == set()
        command.upgrade(config, "head")
        assert connection.execute(text("SELECT count(*) FROM users")).scalar_one() == 0
