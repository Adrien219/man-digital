"""Dons confirmés dans les caisses : Mobile Money automatique, espèces en un clic."""

import uuid
from collections.abc import Iterator
from decimal import Decimal

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.main import app
from app.models.finance import Donation, FinancialTransaction
from app.models.user import User, UserRole
from app.services.accounting.donations import auto_cash_mobile_money
from tests.api.v1.test_accounting import API, LoginAs, _account, _balance

PENDING = f"{API}/dons-a-encaisser"


@pytest.fixture()
def as_role(db_session: Session) -> Iterator[LoginAs]:
    """Connecte un nouveau compte du rôle demandé."""
    counter = 0

    def login(role: UserRole) -> User:
        nonlocal counter
        counter += 1
        user = User(
            phone_number=f"+2438200003{counter:02d}",
            password_hash="x",
            role=role.value,
            is_active=True,
        )
        db_session.add(user)
        db_session.commit()
        app.dependency_overrides[get_current_user] = lambda: user
        return user

    yield login
    app.dependency_overrides.pop(get_current_user, None)


def _donation(db: Session, **values: object) -> Donation:
    fields: dict[str, object] = {
        "amount": Decimal("25"),
        "currency": "USD",
        "type": "dime",
        "status": "confirme",
        "payment_method": "especes",
        "donor_name": "Donateur Fictif",
        **values,
    }
    donation = Donation(**fields)
    db.add(donation)
    db.commit()
    return donation


def _linked(db: Session, donation: Donation) -> list[FinancialTransaction]:
    stmt = select(FinancialTransaction).where(
        FinancialTransaction.source_donation_id == donation.id
    )
    return list(db.execute(stmt).scalars())


def test_don_en_especes_attend_puis_encaisse_en_un_clic(
    db_client: TestClient, db_session: Session, as_role: LoginAs
) -> None:
    cash = _account(db_session, "Caisse espèces USD")
    donation = _donation(db_session)
    _donation(db_session, status="initie")

    as_role(UserRole.TREASURER)
    pending = db_client.get(PENDING).json()
    assert [p["id"] for p in pending] == [str(donation.id)]
    assert pending[0]["suggested_account_id"] == cash
    assert pending[0]["donor"] == "Donateur Fictif"

    r = db_client.post(f"{PENDING}/{donation.id}", json={})
    assert r.status_code == 201, r.text
    assert r.json()["cash_account_id"] == cash
    assert r.json()["category"] == "Dîmes"
    assert _balance(db_client, cash) == Decimal("25.00")
    assert db_client.get(PENDING).json() == []
    # Un don n'entre qu'une fois.
    assert db_client.post(f"{PENDING}/{donation.id}", json={}).status_code == 409


def test_encaissement_refuse_devise_differente_ou_don_non_confirme(
    db_client: TestClient, db_session: Session, as_role: LoginAs
) -> None:
    as_role(UserRole.TREASURER)
    donation = _donation(db_session)
    cdf = _account(db_session, "Caisse espèces CDF")
    r = db_client.post(f"{PENDING}/{donation.id}", json={"cash_account_id": cdf})
    assert r.status_code == 422
    assert "USD" in r.json()["detail"]

    waiting = _donation(db_session, status="initie", payment_method="mpesa")
    assert db_client.post(f"{PENDING}/{waiting.id}", json={}).status_code == 422
    assert db_client.post(f"{PENDING}/{uuid.uuid4()}", json={}).status_code == 404


def test_encaissement_par_role(
    db_client: TestClient, db_session: Session, as_role: LoginAs
) -> None:
    donation = _donation(db_session)
    as_role(UserRole.PASTOR)
    assert db_client.get(PENDING).status_code == 200
    assert db_client.post(f"{PENDING}/{donation.id}", json={}).status_code == 403
    assert db_client.post(PENDING).status_code == 403
    for role in (UserRole.SECRETARY, UserRole.MEMBER):
        as_role(role)
        assert db_client.get(PENDING).status_code == 403
    assert _linked(db_session, donation) == []


def test_tout_encaisser(db_client: TestClient, db_session: Session, as_role: LoginAs) -> None:
    usd = _donation(db_session)
    cdf = _donation(db_session, amount=Decimal("5000"), currency="CDF", type="offrande")
    as_role(UserRole.TREASURER)
    r = db_client.post(PENDING)
    assert r.status_code == 200, r.text
    assert r.json() == {"cashed": 2, "skipped": 0}
    assert _balance(db_client, _account(db_session, "Caisse espèces CDF")) == Decimal("5000.00")
    assert len(_linked(db_session, usd)) == 1 and len(_linked(db_session, cdf)) == 1


def test_mobile_money_confirme_entre_seul_dans_sa_caisse(
    db_client: TestClient, db_session: Session, as_role: LoginAs
) -> None:
    treasurer = as_role(UserRole.TREASURER)
    mpesa = _account(db_session, "M-Pesa USD")
    donation = _donation(db_session, payment_method="mpesa", external_ref="MP-TEST-1")

    assert auto_cash_mobile_money(db_session, user=treasurer, donation=donation) is True
    db_session.commit()
    (entry,) = _linked(db_session, donation)
    assert str(entry.cash_account_id) == mpesa
    assert entry.reference == "MP-TEST-1"
    # Rejouer la confirmation ne crée pas de doublon.
    assert auto_cash_mobile_money(db_session, user=treasurer, donation=donation) is False

    cash = _donation(db_session)
    assert auto_cash_mobile_money(db_session, user=treasurer, donation=cash) is False
    waiting = _donation(db_session, payment_method="mpesa", status="initie")
    assert auto_cash_mobile_money(db_session, user=treasurer, donation=waiting) is False
    assert _linked(db_session, cash) == [] and _linked(db_session, waiting) == []
