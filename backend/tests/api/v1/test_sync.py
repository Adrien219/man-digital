import uuid
from collections.abc import Callable, Iterator
from datetime import UTC, datetime, timedelta
from typing import Any

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.main import app
from app.models.audit import AuditLog
from app.models.finance import Donation, FinancialTransaction
from app.models.member import Member
from app.models.user import User, UserRole

CREATED_AT = "2026-12-01T10:00:00Z"
LoginAs = Callable[..., User]


@pytest.fixture()
def login_as(db_session: Session) -> Iterator[LoginAs]:
    """Connecte un utilisateur du rôle demandé (un nouveau compte à chaque appel)."""
    counter = 0

    def login(role: UserRole, member_id: uuid.UUID | None = None) -> User:
        nonlocal counter
        counter += 1
        user = User(
            phone_number=f"+2438100001{counter:02d}",
            password_hash="x",
            role=role.value,
            member_id=member_id,
            is_active=True,
        )
        db_session.add(user)
        db_session.commit()
        switch(user)
        return user

    def switch(user: User) -> None:
        app.dependency_overrides[get_current_user] = lambda: user

    login.switch = switch  # type: ignore[attr-defined]
    yield login
    app.dependency_overrides.pop(get_current_user, None)


def _op(entity_type: str, operation: str, entity_id: str, **payload: Any) -> dict[str, Any]:
    return {
        "op_id": str(uuid.uuid4()),
        "entity_type": entity_type,
        "entity_id": entity_id,
        "operation": operation,
        "payload": payload,
    }


def _sync(client: TestClient, *operations: dict[str, Any], last_sync_at: str | None = None) -> Any:
    r = client.post(
        "/api/v1/sync", json={"last_sync_at": last_sync_at, "operations": list(operations)}
    )
    assert r.status_code == 200, r.text
    return r.json()


def _statuses(body: dict[str, Any]) -> list[str]:
    return [result["status"] for result in body["results"]]


def _member(**values: Any) -> dict[str, Any]:
    return {"first_name": "Jean", "last_name": "Demo", "status": "converti", **values}


def _donation(**values: Any) -> dict[str, Any]:
    return {
        "amount": 25.5,
        "currency": "USD",
        "type": "dime",
        "created_at": CREATED_AT,
        **values,
    }


def _transaction(**values: Any) -> dict[str, Any]:
    return {
        "direction": "entree",
        "category": "Offrandes",
        "amount": 100,
        "currency": "CDF",
        "description": "Culte",
        "created_at": CREATED_AT,
        **values,
    }


def _add_member(db: Session) -> Member:
    member = Member(first_name="Lié", last_name="Demo", status="converti")
    db.add(member)
    db.commit()
    return member


def test_sync_refusee_sans_authentification(db_client: TestClient) -> None:
    assert db_client.post("/api/v1/sync", json={}).status_code == 401


def test_sync_membre_famille_creation_modification_suppression(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.SECRETARY)
    family_id, member_id = str(uuid.uuid4()), str(uuid.uuid4())
    body = _sync(
        db_client,
        _op("family", "create", family_id, name="Famille Demo"),
        _op(
            "member",
            "create",
            member_id,
            **_member(family_id=family_id, date_of_birth="1990-05-01"),
        ),
        _op("member", "update", member_id, **_member(family_id=family_id, last_name="Modifié")),
    )
    assert _statuses(body) == ["applied", "applied", "applied"]
    [member] = body["changes"]["member"]
    assert member["id"] == member_id
    assert member["family_id"] == family_id
    assert member["last_name"] == "Modifié"

    body = _sync(
        db_client,
        _op("member", "soft_delete", member_id),
        _op("member", "soft_delete", member_id),
        last_sync_at=body["server_time"],
    )
    assert _statuses(body) == ["applied", "applied"]
    assert body["changes"]["member"][0]["deleted_at"] is not None
    actions = db_session.execute(
        select(AuditLog.action).where(AuditLog.entity_id == uuid.UUID(member_id))
    ).scalars()
    assert sorted(actions) == ["create", "delete", "update"]


def test_creation_rejouee_ne_cree_pas_de_doublon(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    operation = _op("donation", "create", str(uuid.uuid4()), **_donation())
    assert _statuses(_sync(db_client, operation)) == ["applied"]
    assert _statuses(_sync(db_client, operation)) == ["applied"]
    assert len(db_session.execute(select(Donation)).scalars().all()) == 1


def test_conflit_le_serveur_gagne(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    author = login_as(UserRole.SECRETARY)
    member_id = str(uuid.uuid4())
    _sync(db_client, _op("member", "create", member_id, **_member()))
    before_other_change = (datetime.now(UTC) - timedelta(hours=1)).isoformat()

    login_as(UserRole.PASTOR)
    body = _sync(
        db_client,
        _op("member", "update", member_id, **_member(last_name="Pasteur")),
        last_sync_at=datetime.now(UTC).isoformat(),
    )
    assert _statuses(body) == ["applied"]

    login_as.switch(author)  # type: ignore[attr-defined]
    body = _sync(
        db_client,
        _op("member", "update", member_id, **_member(last_name="Secrétaire")),
        last_sync_at=before_other_change,
    )
    assert _statuses(body) == ["conflict"]
    assert body["changes"]["member"][0]["last_name"] == "Pasteur"


def test_un_refus_n_empeche_pas_les_autres_operations(
    db_client: TestClient, login_as: LoginAs
) -> None:
    login_as(UserRole.SECRETARY)
    phone = "+243900000077"
    body = _sync(
        db_client,
        _op("member", "create", str(uuid.uuid4()), **_member(phone_number=phone)),
        _op("member", "create", str(uuid.uuid4()), **_member(phone_number=phone)),
        _op("member", "create", str(uuid.uuid4()), **_member(phone_number="0812")),
        _op("member", "create", str(uuid.uuid4()), **_member()),
    )
    assert _statuses(body) == ["applied", "rejected", "rejected", "applied"]
    assert "phone_number" in body["results"][2]["detail"]
    assert len(body["changes"]["member"]) == 2


def test_membre_limite_a_son_profil(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    own, other = _add_member(db_session), _add_member(db_session)
    login_as(UserRole.MEMBER, own.id)
    body = _sync(
        db_client,
        _op("member", "update", str(own.id), **_member(last_name="Moi")),
        _op("member", "update", str(own.id), **_member(status="membre_baptise")),
        _op("member", "update", str(other.id), **_member(last_name="Piratage")),
        _op("family", "create", str(uuid.uuid4()), name="Interdite"),
        _op("department", "create", str(uuid.uuid4()), name="Interdit"),
        _op("transaction", "create", str(uuid.uuid4()), **_transaction()),
    )
    assert _statuses(body) == ["applied"] + ["rejected"] * 5
    assert [m["id"] for m in body["changes"]["member"]] == [str(own.id)]


def test_departement_nom_unique_et_responsable_reserve_au_pasteur(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    leader = _add_member(db_session)
    login_as(UserRole.SECRETARY)
    department_id = str(uuid.uuid4())
    body = _sync(
        db_client,
        _op("department", "create", department_id, name="Chorale"),
        _op("department", "create", str(uuid.uuid4()), name="chorale"),
        _op(
            "department", "update", department_id, name="Chorale", leader_member_id=str(leader.id)
        ),
    )
    assert _statuses(body) == ["applied", "rejected", "rejected"]

    login_as(UserRole.PASTOR)
    now = datetime.now(UTC).isoformat()
    body = _sync(
        db_client,
        _op(
            "department", "update", department_id, name="Chorale", leader_member_id=str(leader.id)
        ),
        last_sync_at=now,
    )
    assert _statuses(body) == ["applied"]
    assert body["changes"]["department"][0]["leader_member_id"] == str(leader.id)

    login_as(UserRole.VISITOR)
    assert _sync(db_client)["changes"]["department"] == []


def test_don_jamais_confirme_par_le_mobile(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    donation_id = uuid.uuid4()
    body = _sync(
        db_client,
        _op(
            "donation",
            "create",
            str(donation_id),
            **_donation(status="confirme", receipt_number="FAUX-1"),
        ),
    )
    assert _statuses(body) == ["applied"]
    donation = db_session.get(Donation, donation_id)
    assert donation is not None
    assert (donation.status, donation.receipt_number) == ("initie", None)


def test_don_membre_a_son_nom_et_invisible_aux_autres(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    own, other = _add_member(db_session), _add_member(db_session)
    login_as(UserRole.MEMBER, own.id)
    own_donation = str(uuid.uuid4())
    body = _sync(
        db_client,
        _op("donation", "create", own_donation, **_donation(donor_id=str(own.id))),
        _op("donation", "create", str(uuid.uuid4()), **_donation(donor_id=str(other.id))),
        _op("donation", "soft_delete", own_donation),
    )
    assert _statuses(body) == ["applied", "rejected", "rejected"]
    assert [d["id"] for d in body["changes"]["donation"]] == [own_donation]
    assert body["changes"]["transaction"] == []

    login_as(UserRole.MEMBER, other.id)
    assert _sync(db_client)["changes"]["donation"] == []


def test_don_anonyme_sans_auteur_dans_le_journal(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.MEMBER, _add_member(db_session).id)
    donation_id = uuid.uuid4()
    body = _sync(db_client, _op("donation", "create", str(donation_id), **_donation()))
    assert _statuses(body) == ["applied"]
    entry = db_session.execute(
        select(AuditLog).where(AuditLog.entity_id == donation_id)
    ).scalar_one()
    assert entry.user_id is None


def test_operation_comptable_modifiable_tracee_et_auteur_impose(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    treasurer = login_as(UserRole.TREASURER)
    transaction_id = uuid.uuid4()
    body = _sync(
        db_client,
        _op(
            "transaction",
            "create",
            str(transaction_id),
            **_transaction(recorded_by_user_id=str(uuid.uuid4())),
        ),
        _op("transaction", "update", str(transaction_id), **_transaction(amount=999)),
    )
    assert _statuses(body) == ["applied", "applied"]
    row = db_session.get(FinancialTransaction, transaction_id)
    assert row is not None
    assert row.recorded_by_user_id == treasurer.id
    assert row.amount == 999
    entry = db_session.execute(
        select(AuditLog).where(AuditLog.entity_id == transaction_id, AuditLog.action == "update")
    ).scalar_one()
    assert entry.before is not None and entry.after is not None
    assert (entry.before["amount"], entry.after["amount"]) == (100, 999)


def test_encaissement_unique_d_un_don_confirme(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    pending = Donation(amount=10, currency="USD", type="dime", status="initie")
    confirmed = Donation(amount=10, currency="USD", type="dime", status="confirme")
    db_session.add_all([pending, confirmed])
    db_session.commit()
    body = _sync(
        db_client,
        _op(
            "transaction",
            "create",
            str(uuid.uuid4()),
            **_transaction(source_donation_id=str(pending.id)),
        ),
        _op(
            "transaction",
            "create",
            str(uuid.uuid4()),
            **_transaction(source_donation_id=str(confirmed.id), direction="sortie"),
        ),
        _op(
            "transaction",
            "create",
            str(uuid.uuid4()),
            **_transaction(source_donation_id=str(confirmed.id)),
        ),
        _op(
            "transaction",
            "create",
            str(uuid.uuid4()),
            **_transaction(source_donation_id=str(confirmed.id)),
        ),
    )
    assert _statuses(body) == ["rejected", "rejected", "applied", "rejected"]


def test_api_membres_accepte_une_date_de_naissance(
    db_client: TestClient, login_as: LoginAs
) -> None:
    login_as(UserRole.SECRETARY)
    r = db_client.post("/api/v1/members", json=_member(date_of_birth="1990-05-01"))
    assert r.status_code == 201
    assert r.json()["date_of_birth"] == "1990-05-01"


def test_restauration_avec_modification(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.SECRETARY)
    member_id, department_id = str(uuid.uuid4()), str(uuid.uuid4())
    body = _sync(
        db_client,
        _op("member", "create", member_id, **_member()),
        _op("member", "soft_delete", member_id),
        _op("member", "update", member_id, **_member(last_name="Ignoré")),
        _op("member", "restore", member_id, **_member(last_name="Revenu")),
        _op("department", "create", department_id, name="Accueil"),
        _op("department", "soft_delete", department_id),
        _op("department", "create", str(uuid.uuid4()), name="Accueil"),
        _op("department", "restore", department_id, name="Accueil"),
        _op("department", "restore", department_id, name="Accueil 2"),
        _op("member", "restore", str(uuid.uuid4()), **_member()),
    )
    assert _statuses(body) == [
        *["applied", "applied", "conflict", "applied"],
        *["applied", "applied", "applied", "rejected", "applied"],
        "rejected",
    ]
    [member] = body["changes"]["member"]
    assert (member["last_name"], member["deleted_at"]) == ("Revenu", None)
    actions = db_session.execute(
        select(AuditLog.action).where(AuditLog.entity_id == uuid.UUID(member_id))
    ).scalars()
    assert sorted(actions) == ["create", "delete", "restore"]


def test_restauration_interdite_a_un_membre(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    own = _add_member(db_session)
    own.deleted_at = datetime.now(UTC)
    db_session.commit()
    login_as(UserRole.MEMBER, own.id)
    body = _sync(db_client, _op("member", "restore", str(own.id), **_member()))
    assert _statuses(body) == ["rejected"]


def test_don_modifiable_avant_confirmation_par_la_tresorerie_seulement(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    member = _add_member(db_session)
    login_as(UserRole.MEMBER, member.id)
    donation_id = uuid.uuid4()
    values = _donation(donor_id=str(member.id))
    # Renvoyer une création ne permet pas de modifier un don.
    body = _sync(
        db_client,
        _op("donation", "create", str(donation_id), **values),
        _op("donation", "create", str(donation_id), **{**values, "amount": 999}),
        _op("donation", "update", str(donation_id), **{**values, "amount": 999}),
    )
    assert _statuses(body) == ["applied", "applied", "rejected"]
    donation = db_session.get(Donation, donation_id)
    assert donation is not None
    assert donation.amount != 999

    login_as(UserRole.TREASURER)
    changed = {**values, "amount": 42, "payment_method": "especes"}
    now = datetime.now(UTC).isoformat()
    body = _sync(
        db_client, _op("donation", "update", str(donation_id), **changed), last_sync_at=now
    )
    assert _statuses(body) == ["applied"]
    db_session.refresh(donation)
    assert (donation.amount, donation.payment_method, donation.status) == (42, "especes", "initie")

    donation.status = "confirme"
    db_session.commit()
    body = _sync(
        db_client,
        _op("donation", "update", str(donation_id), **changed),
        _op("donation", "update", str(donation_id), **{**changed, "amount": 1}),
        last_sync_at=now,
    )
    assert _statuses(body) == ["applied", "rejected"]


def test_operation_liee_a_un_don_ne_devient_pas_une_sortie(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    donation = Donation(amount=10, currency="USD", type="dime", status="confirme")
    db_session.add(donation)
    db_session.commit()
    transaction_id = str(uuid.uuid4())
    linked = _transaction(source_donation_id=str(donation.id))
    body = _sync(
        db_client,
        _op("transaction", "create", transaction_id, **linked),
        _op("transaction", "update", transaction_id, **{**linked, "direction": "sortie"}),
        _op("transaction", "update", transaction_id, **_transaction(direction="sortie")),
    )
    assert _statuses(body) == ["applied", "rejected", "applied"]


def test_membres_d_un_departement(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    first, second = _add_member(db_session), _add_member(db_session)
    login_as(UserRole.SECRETARY)
    department_id, membership_id = str(uuid.uuid4()), str(uuid.uuid4())
    link = {"group_id": department_id, "member_id": str(first.id)}
    body = _sync(
        db_client,
        _op("department", "create", department_id, name="Chorale"),
        _op("membership", "create", membership_id, **link),
        _op("membership", "create", str(uuid.uuid4()), **link),
        _op("membership", "create", str(uuid.uuid4()), **{**link, "member_id": str(second.id)}),
        _op("membership", "soft_delete", membership_id),
        _op("membership", "restore", membership_id, **link),
    )
    assert _statuses(body) == ["applied", "applied", "rejected", "applied", "applied", "applied"]
    assert len(body["changes"]["membership"]) == 2

    # Un membre ne voit que ses départements et ne peut pas modifier son appartenance.
    login_as(UserRole.MEMBER, first.id)
    body = _sync(db_client, _op("membership", "soft_delete", membership_id))
    assert _statuses(body) == ["rejected"]
    assert [m["id"] for m in body["changes"]["membership"]] == [membership_id]


def test_don_en_especes_confirme_par_la_tresorerie(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    cash_id, online_id = uuid.uuid4(), uuid.uuid4()
    body = _sync(
        db_client,
        _op("donation", "create", str(cash_id), **_donation(payment_method="especes")),
        _op("donation", "create", str(online_id), **_donation(payment_method="mpesa")),
    )
    assert _statuses(body) == ["applied", "applied"]
    cash = db_session.get(Donation, cash_id)
    online = db_session.get(Donation, online_id)
    assert cash is not None and online is not None
    assert cash.status == "confirme"
    assert cash.receipt_number and cash.receipt_number.startswith("REC-")
    assert online.status == "initie"
    assert online.receipt_number is None
