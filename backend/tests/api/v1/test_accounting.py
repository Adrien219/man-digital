"""Comptabilité indispensable : caisses, rubriques, bordereaux, dépenses, clôtures, change,
reçus, justificatifs, rapprochement Mobile Money et rapport mensuel."""

import base64
import uuid
from collections.abc import Callable, Iterator
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from pathlib import Path
from typing import Any

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.dependencies import get_current_user
from app.main import app
from app.models.accounting import AccountingCategory, CashAccount, ExpenseRequest
from app.models.audit import AuditLog
from app.models.finance import Donation, FinancialTransaction
from app.models.member import Member
from app.models.user import User, UserRole
from app.services.accounting.common import today
from app.services.accounting.receipts import next_receipt_number

API = "/api/v1/comptabilite"
LoginAs = Callable[..., User]
# Mois passés : clôturables, quel que soit le jour où la suite tourne.
OCT = "2026-10-15"
NOV = "2026-11-10"


@pytest.fixture()
def login_as(db_session: Session) -> Iterator[LoginAs]:
    """Connecte un nouveau compte du rôle demandé."""
    counter = 0

    def login(role: UserRole, member_id: uuid.UUID | None = None) -> User:
        nonlocal counter
        counter += 1
        user = User(
            phone_number=f"+2438200001{counter:02d}",
            password_hash="x",
            role=role.value,
            member_id=member_id,
            is_active=True,
        )
        db_session.add(user)
        db_session.commit()
        app.dependency_overrides[get_current_user] = lambda: user
        return user

    yield login
    app.dependency_overrides.pop(get_current_user, None)


def switch(user: User) -> None:
    app.dependency_overrides[get_current_user] = lambda: user


@pytest.fixture()
def uploads(tmp_path: Path) -> Iterator[Path]:
    settings = get_settings()
    previous = settings.upload_dir
    settings.upload_dir = str(tmp_path)
    yield tmp_path
    settings.upload_dir = previous


def _account(db: Session, name: str) -> str:
    return str(db.execute(select(CashAccount.id).where(CashAccount.name == name)).scalar_one())


def _category(db: Session, code: str) -> str:
    stmt = select(AccountingCategory.id).where(AccountingCategory.code == code)
    return str(db.execute(stmt).scalar_one())


def _balance(client: TestClient, account_id: str) -> Decimal:
    accounts = client.get(f"{API}/caisses").json()
    return Decimal(next(a["balance"] for a in accounts if a["id"] == account_id))


def _operation(client: TestClient, **values: Any) -> Any:
    return client.post(f"{API}/operations", json=values)


def _income(db: Session, client: TestClient, account: str, amount: str, day: str = OCT) -> Any:
    r = _operation(
        client,
        direction="entree",
        category_id=_category(db, "offrande"),
        cash_account_id=account,
        amount=amount,
        description="Offrandes du culte",
        operation_date=day,
    )
    assert r.status_code == 201, r.text
    return r.json()


# --- Caisses et rubriques ------------------------------------------------------------


def test_caisses_par_defaut_et_lecture_par_role(db_client: TestClient, login_as: LoginAs) -> None:
    login_as(UserRole.PASTOR)
    r = db_client.get(f"{API}/caisses")
    assert r.status_code == 200
    names = {a["name"] for a in r.json()}
    assert {"Caisse espèces USD", "M-Pesa CDF", "Banque USD"} <= names
    assert all(Decimal(a["balance"]) == 0 for a in r.json())
    for role in (UserRole.MEMBER, UserRole.SECRETARY, UserRole.DEPARTMENT_LEADER):
        login_as(role)
        assert db_client.get(f"{API}/caisses").status_code == 403


def test_choix_des_caisses_sans_solde(db_client: TestClient, login_as: LoginAs) -> None:
    for role in (UserRole.SECRETARY, UserRole.DEPARTMENT_LEADER, UserRole.TREASURER):
        login_as(role)
        r = db_client.get(f"{API}/caisses/choix")
        assert r.status_code == 200
        assert "Caisse espèces USD" in {a["name"] for a in r.json()}
        assert all("balance" not in a for a in r.json())
    login_as(UserRole.MEMBER)
    assert db_client.get(f"{API}/caisses/choix").status_code == 403


def test_creation_caisse_reservee_au_tresorier(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    body = {"name": "Caisse projet temple", "kind": "especes", "currency": "USD"}
    login_as(UserRole.PASTOR)
    assert db_client.post(f"{API}/caisses", json=body).status_code == 403
    login_as(UserRole.TREASURER)
    r = db_client.post(f"{API}/caisses", json={**body, "opening_balance": "120.00"})
    assert r.status_code == 201, r.text
    assert Decimal(r.json()["balance"]) == Decimal("120.00")
    assert db_client.post(f"{API}/caisses", json=body).status_code == 409
    r = db_client.patch(f"{API}/caisses/{r.json()['id']}", json={"is_active": False})
    assert r.status_code == 422
    assert "Videz la caisse" in r.json()["detail"]
    audit = db_session.execute(
        select(AuditLog).where(AuditLog.table_name == "cash_accounts", AuditLog.action == "create")
    ).scalar_one()
    assert audit.after["name"] == "Caisse projet temple"


def test_rubriques_fixes_et_configurables(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.DEPARTMENT_LEADER)
    r = db_client.get(f"{API}/rubriques", params={"direction": "sortie"})
    assert r.status_code == 200
    codes = {c["code"] for c in r.json()}
    assert {"loyer", "energie_eau", "motivations", "frais_operateur"} <= codes
    assert "dime" not in codes
    login_as(UserRole.MEMBER)
    assert db_client.get(f"{API}/rubriques").status_code == 403

    login_as(UserRole.TREASURER)
    body = {"code": "cantine", "label": "Cantine", "direction": "sortie"}
    assert db_client.post(f"{API}/rubriques", json=body).status_code == 201
    assert db_client.post(f"{API}/rubriques", json=body).status_code == 409
    system = _category(db_session, "transfert_sortant")
    r = db_client.patch(f"{API}/rubriques/{system}", json={"is_active": False})
    assert r.status_code == 422


# --- Opérations, contre-écritures, transferts ----------------------------------------


def test_operation_dans_une_caisse_et_controle_du_solde(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    cash = _account(db_session, "Caisse espèces USD")
    _income(db_session, db_client, cash, "200.00")
    assert _balance(db_client, cash) == Decimal("200.00")

    rent = {
        "direction": "sortie",
        "category_id": _category(db_session, "loyer"),
        "cash_account_id": cash,
        "amount": "250.00",
        "description": "Loyer d'octobre",
        "operation_date": OCT,
    }
    r = _operation(db_client, **rent)
    assert r.status_code == 422
    assert "Solde insuffisant" in r.json()["detail"]
    r = _operation(db_client, **{**rent, "amount": "150.00"})
    assert r.status_code == 201
    assert r.json()["category"] == "Loyer"
    assert r.json()["currency"] == "USD"
    assert _balance(db_client, cash) == Decimal("50.00")

    wrong = {**rent, "amount": "10", "category_id": _category(db_session, "dime")}
    assert _operation(db_client, **wrong).status_code == 422
    system = {**rent, "amount": "10", "category_id": _category(db_session, "transfert_sortant")}
    assert _operation(db_client, **system).status_code == 422


def test_operation_interdite_au_pasteur_et_aux_membres(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    cash = _account(db_session, "Caisse espèces USD")
    for role in (UserRole.PASTOR, UserRole.MEMBER, UserRole.SECRETARY):
        login_as(role)
        r = _operation(
            db_client,
            direction="entree",
            category_id=_category(db_session, "offrande"),
            cash_account_id=cash,
            amount="5",
            description="x",
        )
        assert r.status_code == 403
    login_as(UserRole.MEMBER)
    assert db_client.get(f"{API}/operations").status_code == 403


def test_operation_renvoyee_hors_ligne_sans_doublon(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    cash = _account(db_session, "Caisse espèces CDF")
    body = {
        "id": str(uuid.uuid4()),
        "direction": "entree",
        "category_id": _category(db_session, "dime"),
        "cash_account_id": cash,
        "amount": "5000",
        "description": "Dîmes",
    }
    assert _operation(db_client, **body).status_code == 201
    assert _operation(db_client, **body).status_code == 201
    assert _balance(db_client, cash) == Decimal("5000.00")
    r = db_client.get(f"{API}/operations", params={"caisse": cash})
    assert r.json()["total"] == 1
    assert r.json()["items"][0]["operation_date"] == today().isoformat()


def test_transfert_entre_caisses_meme_devise(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    cash, bank = _account(db_session, "Caisse espèces USD"), _account(db_session, "Banque USD")
    _income(db_session, db_client, cash, "500")
    body = {
        "from_account_id": cash,
        "to_account_id": bank,
        "amount": "400",
        "description": "Dépôt",
        "operation_date": OCT,
    }
    r = db_client.post(f"{API}/transferts", json=body)
    assert r.status_code == 201, r.text
    assert r.json()["exit"]["transfer_group_id"] == r.json()["entry"]["transfer_group_id"]
    assert _balance(db_client, cash) == Decimal("100.00")
    assert _balance(db_client, bank) == Decimal("400.00")
    assert db_client.post(f"{API}/transferts", json=body).status_code == 422
    login_as(UserRole.PASTOR)
    assert db_client.post(f"{API}/transferts", json=body).status_code == 403


def test_change_usd_cdf_avec_taux_du_jour(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    usd, cdf = (
        _account(db_session, "Caisse espèces USD"),
        _account(db_session, "Caisse espèces CDF"),
    )
    _income(db_session, db_client, usd, "100")
    body = {
        "from_account_id": usd,
        "to_account_id": cdf,
        "amount": "10",
        "description": "Change pour le transport",
        "operation_date": OCT,
    }
    r = db_client.post(f"{API}/transferts", json=body)
    assert r.status_code == 422
    assert "taux" in r.json()["detail"]

    rate = {"rate_date": "2026-10-01", "cdf_per_usd": "2850", "source": "Marché"}
    assert db_client.post(f"{API}/taux", json=rate).status_code == 201
    assert db_client.post(f"{API}/taux", json=rate).status_code == 409
    future = {**rate, "rate_date": (today() + timedelta(days=2)).isoformat()}
    assert db_client.post(f"{API}/taux", json=future).status_code == 422

    r = db_client.post(f"{API}/transferts", json=body)
    assert r.status_code == 201, r.text
    assert Decimal(r.json()["entry"]["amount"]) == Decimal("28500.00")
    assert Decimal(r.json()["entry"]["exchange_rate"]) == Decimal("2850")
    assert _balance(db_client, cdf) == Decimal("28500.00")

    body = {**body, "from_account_id": cdf, "to_account_id": usd, "amount": "5700"}
    r = db_client.post(f"{API}/transferts", json={**body, "exchange_rate": "2850"})
    assert Decimal(r.json()["entry"]["amount"]) == Decimal("2.00")

    login_as(UserRole.MEMBER)
    assert db_client.get(f"{API}/taux").status_code == 403


# --- Bordereaux de comptage ----------------------------------------------------------


def _sheet(db: Session, **values: Any) -> dict[str, Any]:
    return {
        "service_date": OCT,
        "service_label": "Culte dominical LUMIÈRE 42",
        "currency": "USD",
        "cash_account_id": _account(db, "Caisse espèces USD"),
        "denominations": {"20": 3, "10": 2, "1": 5},
        "lines": [
            {"category_id": _category(db, "offrande"), "amount": "50"},
            {"category_id": _category(db, "dime"), "amount": "35"},
        ],
        **values,
    }


def test_bordereau_deux_compteurs_concordants_puis_comptabilise(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    first = login_as(UserRole.SECRETARY)
    r = db_client.post(f"{API}/bordereaux", json=_sheet(db_session))
    assert r.status_code == 201, r.text
    sheet = r.json()
    assert Decimal(sheet["first_count_total"]) == Decimal("85.00")
    assert sheet["status"] == "en_attente_second_comptage"

    url = f"{API}/bordereaux/{sheet['id']}"
    count = {"denominations": {"20": 3, "10": 2, "1": 5}}
    r = db_client.post(f"{url}/second-comptage", json=count)
    assert r.status_code == 422
    assert "autre personne" in r.json()["detail"]

    second = login_as(UserRole.PASTOR)
    hidden = db_client.get(url).json()
    assert hidden["first_count_total"] is None
    assert hidden["denominations"] == {} and hidden["lines"] == []
    assert db_client.get(f"{API}/bordereaux").json()[0]["first_count_total"] is None
    r = db_client.post(f"{url}/second-comptage", json=count)
    assert r.json()["status"] == "concordant"
    assert Decimal(r.json()["discrepancy"]) == 0
    assert r.json()["second_counter_user_id"] == str(second.id)
    assert Decimal(r.json()["first_count_total"]) == Decimal("85.00")
    assert db_client.post(f"{url}/comptabiliser", json={}).status_code == 403

    switch(first)
    assert db_client.post(f"{url}/comptabiliser", json={}).status_code == 403
    login_as(UserRole.TREASURER)
    r = db_client.post(f"{url}/comptabiliser", json={})
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "comptabilise"
    assert db_client.post(f"{url}/comptabiliser", json={}).status_code == 409
    rows = db_session.execute(
        select(FinancialTransaction).where(
            FinancialTransaction.count_sheet_id == uuid.UUID(sheet["id"])
        )
    ).scalars()
    assert sorted((r.category, r.amount) for r in rows) == [
        ("Dîmes", Decimal("35.00")),
        ("Offrandes", Decimal("50.00")),
    ]


def test_bordereau_ecart_signale_et_justifie(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.SECRETARY)
    sheet = db_client.post(f"{API}/bordereaux", json=_sheet(db_session)).json()
    url = f"{API}/bordereaux/{sheet['id']}"
    login_as(UserRole.TREASURER)
    assert db_client.post(f"{url}/comptabiliser", json={}).status_code == 422
    r = db_client.post(f"{url}/second-comptage", json={"denominations": {"20": 3, "10": 2}})
    assert r.json()["status"] == "ecart"
    assert Decimal(r.json()["discrepancy"]) == Decimal("-5.00")
    r = db_client.post(f"{url}/comptabiliser", json={})
    assert r.status_code == 422
    assert "Expliquez l'écart" in r.json()["detail"]
    r = db_client.post(
        f"{url}/comptabiliser", json={"discrepancy_comment": "Billet de 5 $ retrouvé au sol."}
    )
    assert r.status_code == 200
    report = db_client.get(f"{API}/rapports/mensuel", params={"annee": 2026, "mois": 10}).json()
    [gap] = report["count_sheets"]["discrepancies"]
    assert gap["difference"] == "-5.00"
    assert gap["comment"] == "Billet de 5 $ retrouvé au sol."


def test_bordereau_refuse_ventilation_ou_coupure_invalide(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.SECRETARY)
    r = db_client.post(f"{API}/bordereaux", json=_sheet(db_session, denominations={"20": 4}))
    assert r.status_code == 422
    assert "ventilation" in r.json()["detail"]
    r = db_client.post(f"{API}/bordereaux", json=_sheet(db_session, denominations={"3": 1}))
    assert r.status_code == 422
    r = db_client.post(f"{API}/bordereaux", json=_sheet(db_session, currency="CDF"))
    assert r.status_code == 422
    login_as(UserRole.MEMBER)
    assert db_client.post(f"{API}/bordereaux", json=_sheet(db_session)).status_code == 403
    assert db_client.get(f"{API}/bordereaux").status_code == 403


# --- Dépenses ------------------------------------------------------------------------


def _expense(db: Session, **values: Any) -> dict[str, Any]:
    return {
        "category_id": _category(db, "sono_instruments"),
        "amount": "60",
        "currency": "USD",
        "description": "Câbles pour la sono",
        **values,
    }


def test_depense_demandeur_pasteur_tresorier(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    treasurer = login_as(UserRole.TREASURER)
    cash = _account(db_session, "Caisse espèces USD")
    _income(db_session, db_client, cash, "100")

    leader = login_as(UserRole.DEPARTMENT_LEADER)
    r = db_client.post(f"{API}/depenses", json=_expense(db_session))
    assert r.status_code == 201, r.text
    url = f"{API}/depenses/{r.json()['id']}"
    assert db_client.post(f"{url}/decision", json={"approve": True}).status_code == 403

    switch(treasurer)
    assert db_client.post(f"{url}/decision", json={"approve": True}).status_code == 403
    r = db_client.post(f"{url}/payer", json={"cash_account_id": cash})
    assert r.status_code == 422
    assert "approuvée" in r.json()["detail"]

    login_as(UserRole.PASTOR)
    assert db_client.post(f"{url}/payer", json={"cash_account_id": cash}).status_code == 403
    r = db_client.post(f"{url}/decision", json={"approve": True, "comment": "D'accord"})
    assert r.json()["status"] == "approuvee"
    assert db_client.post(f"{url}/decision", json={"approve": False}).status_code == 409

    switch(treasurer)
    r = db_client.post(f"{url}/payer", json={"cash_account_id": cash, "reference": "F-12"})
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "payee"
    assert _balance(db_client, cash) == Decimal("40.00")
    assert db_client.post(f"{url}/payer", json={"cash_account_id": cash}).status_code == 409
    paid = db_session.get(FinancialTransaction, uuid.UUID(r.json()["transaction_id"]))
    assert paid is not None and paid.direction == "sortie" and paid.reference == "F-12"

    switch(leader)
    assert db_client.get(f"{API}/depenses").json()[0]["status"] == "payee"


def test_depense_regles_de_validation(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    pastor = login_as(UserRole.PASTOR)
    own = db_client.post(f"{API}/depenses", json=_expense(db_session)).json()
    r = db_client.post(f"{API}/depenses/{own['id']}/decision", json={"approve": True})
    assert r.status_code == 422
    assert "propre demande" in r.json()["detail"]

    leader = login_as(UserRole.DEPARTMENT_LEADER)
    mine = db_client.post(f"{API}/depenses", json=_expense(db_session)).json()
    assert [e["id"] for e in db_client.get(f"{API}/depenses").json()] == [mine["id"]]
    assert db_client.get(f"{API}/depenses/{own['id']}").status_code == 403

    switch(pastor)
    r = db_client.post(f"{API}/depenses/{mine['id']}/decision", json={"approve": False})
    assert r.status_code == 422
    assert "motif" in r.json()["detail"]

    treasurer = login_as(UserRole.TREASURER)
    cash = _account(db_session, "Caisse espèces USD")
    r = db_client.post(f"{API}/depenses/{mine['id']}/decision", json={"approve": True})
    assert r.status_code == 403
    switch(pastor)
    db_client.post(f"{API}/depenses/{mine['id']}/decision", json={"approve": True})
    switch(treasurer)
    r = db_client.post(f"{API}/depenses/{mine['id']}/payer", json={"cash_account_id": cash})
    assert r.status_code == 422
    assert "Solde insuffisant" in r.json()["detail"]

    switch(leader)
    assert db_client.post(f"{API}/depenses/{mine['id']}/annuler").json()["status"] == "annulee"
    login_as(UserRole.MEMBER)
    assert db_client.post(f"{API}/depenses", json=_expense(db_session)).status_code == 403


def test_depense_seuil_d_approbation_du_tresorier_configurable(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    settings = get_settings()
    previous = settings.expense_self_approval_max_usd
    settings.expense_self_approval_max_usd = Decimal("50")
    try:
        login_as(UserRole.SECRETARY)
        small = db_client.post(f"{API}/depenses", json=_expense(db_session, amount="30")).json()
        big = db_client.post(f"{API}/depenses", json=_expense(db_session, amount="80")).json()
        login_as(UserRole.TREASURER)
        r = db_client.post(f"{API}/depenses/{small['id']}/decision", json={"approve": True})
        assert r.json()["status"] == "approuvee"
        r = db_client.post(f"{API}/depenses/{big['id']}/decision", json={"approve": True})
        assert r.status_code == 403
    finally:
        settings.expense_self_approval_max_usd = previous


# --- Justificatifs -------------------------------------------------------------------

PDF = b"%PDF-1.4\n% justificatif de test\n%%EOF\n"


def _upload(client: TestClient, target_type: str, target_id: str, **values: Any) -> Any:
    body = {
        "target_type": target_type,
        "target_id": target_id,
        "filename": "facture.pdf",
        "content_type": "application/pdf",
        "data_base64": base64.b64encode(PDF).decode(),
        **values,
    }
    return client.post(f"{API}/justificatifs", json=body)


def test_justificatif_photo_ou_pdf(
    db_client: TestClient, db_session: Session, login_as: LoginAs, uploads: Path
) -> None:
    leader = login_as(UserRole.DEPARTMENT_LEADER)
    expense = db_client.post(f"{API}/depenses", json=_expense(db_session)).json()
    r = _upload(db_client, "depense", expense["id"])
    assert r.status_code == 201, r.text
    assert r.json()["size_bytes"] == len(PDF)
    attachment_id = r.json()["id"]
    assert len(list(uploads.iterdir())) == 1

    listed = db_client.get(
        f"{API}/justificatifs", params={"cible": "depense", "cible_id": expense["id"]}
    )
    assert [a["id"] for a in listed.json()] == [attachment_id]
    r = db_client.get(f"{API}/justificatifs/{attachment_id}/fichier")
    assert r.status_code == 200
    assert r.content == PDF

    fake = base64.b64encode(b"MZ executable").decode()
    assert _upload(db_client, "depense", expense["id"], data_base64=fake).status_code == 422
    exe = {"content_type": "application/x-msdownload"}
    assert _upload(db_client, "depense", expense["id"], **exe).status_code == 422

    login_as(UserRole.SECRETARY)
    assert db_client.get(f"{API}/justificatifs/{attachment_id}/fichier").status_code == 403
    assert _upload(db_client, "depense", expense["id"]).status_code == 403
    switch(leader)
    settings = get_settings()
    previous = settings.upload_max_bytes
    settings.upload_max_bytes = 10
    try:
        assert _upload(db_client, "depense", expense["id"]).status_code == 422
    finally:
        settings.upload_max_bytes = previous


# --- Clôture mensuelle et contre-écriture --------------------------------------------


def test_cloture_fige_le_mois_et_contre_ecriture(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    cash = _account(db_session, "Caisse espèces USD")
    operation = _income(db_session, db_client, cash, "70")

    login_as(UserRole.PASTOR)
    assert db_client.post(f"{API}/clotures", json={"year": 2026, "month": 10}).status_code == 403
    login_as(UserRole.TREASURER)
    current = today()
    r = db_client.post(f"{API}/clotures", json={"year": current.year, "month": current.month})
    assert r.status_code == 422
    r = db_client.post(f"{API}/clotures", json={"year": 2026, "month": 10})
    assert r.status_code == 201, r.text
    closing = {b["name"]: b["balance"] for b in r.json()["closing_balances"]}
    assert closing["Caisse espèces USD"] == "70.00"
    assert db_client.post(f"{API}/clotures", json={"year": 2026, "month": 10}).status_code == 409

    late = _operation(
        db_client,
        direction="entree",
        category_id=_category(db_session, "offrande"),
        cash_account_id=cash,
        amount="5",
        description="Oubli",
        operation_date="2026-10-20",
    )
    assert late.status_code == 422
    assert "clôturé" in late.json()["detail"]

    url = f"{API}/operations/{operation['id']}/contre-ecriture"
    r = db_client.post(url, json={"reason": "Doublon de saisie", "operation_date": NOV})
    assert r.status_code == 201, r.text
    assert r.json()["direction"] == "sortie"
    assert r.json()["reverses_transaction_id"] == operation["id"]
    assert _balance(db_client, cash) == Decimal("0.00")
    assert db_client.post(url, json={"reason": "Encore", "operation_date": NOV}).status_code == 409
    r = db_client.post(url, json={"reason": "Mois clôturé", "operation_date": OCT})
    assert r.status_code in (409, 422)


def test_cloture_refusee_avec_un_bordereau_non_comptabilise(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.SECRETARY)
    db_client.post(f"{API}/bordereaux", json=_sheet(db_session))
    login_as(UserRole.TREASURER)
    r = db_client.post(f"{API}/clotures", json={"year": 2026, "month": 10})
    assert r.status_code == 422
    assert "bordereau" in r.json()["detail"]


def test_synchronisation_refusee_dans_un_mois_cloture(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    old_id = str(uuid.uuid4())
    payload = {
        "direction": "entree",
        "category": "Offrandes",
        "amount": 10,
        "currency": "USD",
        "description": "Saisie mobile",
        "created_at": "2026-10-05T10:00:00Z",
    }
    op = {"entity_type": "transaction", "entity_id": old_id, "payload": payload}
    r = db_client.post(
        "/api/v1/sync", json={"operations": [{**op, "op_id": "1", "operation": "create"}]}
    )
    assert r.json()["results"][0]["status"] == "applied"
    assert db_client.post(f"{API}/clotures", json={"year": 2026, "month": 10}).status_code == 201

    changed = {**op, "payload": {**payload, "amount": 99}}
    r = db_client.post(
        "/api/v1/sync",
        json={
            "operations": [
                {**changed, "op_id": "2", "operation": "update"},
                {**op, "op_id": "3", "operation": "soft_delete"},
                {
                    "op_id": "4",
                    "operation": "create",
                    "entity_type": "transaction",
                    "entity_id": str(uuid.uuid4()),
                    "payload": payload,
                },
            ]
        },
    )
    results = r.json()["results"]
    assert [x["status"] for x in results] == ["rejected", "rejected", "rejected"]
    assert "clôturé" in results[0]["detail"]
    row = db_session.get(FinancialTransaction, uuid.UUID(old_id))
    assert row is not None and row.amount == Decimal("10.00") and row.deleted_at is None


def test_synchronisation_avec_caisse_et_rubrique(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    entity_id = str(uuid.uuid4())
    payload = {
        "direction": "entree",
        "category": "texte ignoré",
        "category_id": _category(db_session, "action_graces"),
        "cash_account_id": _account(db_session, "M-Pesa USD"),
        "amount": 12,
        "currency": "USD",
        "description": "Action de grâce",
        "created_at": datetime.now(UTC).isoformat(),
    }
    op = {"op_id": "1", "operation": "create", "entity_type": "transaction", "entity_id": entity_id}
    r = db_client.post("/api/v1/sync", json={"operations": [{**op, "payload": payload}]})
    assert r.json()["results"][0]["status"] == "applied"
    row = db_session.get(FinancialTransaction, uuid.UUID(entity_id))
    assert row is not None and row.category == "Actions de grâce"
    assert row.operation_date == today()

    bad = {**payload, "currency": "CDF"}
    op2 = {**op, "op_id": "2", "entity_id": str(uuid.uuid4()), "payload": bad}
    r = db_client.post("/api/v1/sync", json={"operations": [op2]})
    assert r.json()["results"][0]["status"] == "rejected"


# --- Reçus et attestation annuelle ---------------------------------------------------


def test_numeros_de_recu_sequentiels(db_session: Session) -> None:
    first = next_receipt_number(db_session, year=2031)
    second = next_receipt_number(db_session, year=2031)
    assert (first, second) == ("REC-2031-000001", "REC-2031-000002")
    assert next_receipt_number(db_session, year=2032) == "REC-2032-000001"


def test_attestation_annuelle_des_dimes(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    member = Member(first_name="Esther", last_name="Démo", status="converti")
    other = Member(first_name="Paul", last_name="Démo", status="converti")
    db_session.add_all([member, other])
    db_session.flush()
    stamp = datetime(2026, 3, 1, 9, tzinfo=UTC)
    db_session.add_all(
        [
            Donation(
                donor_id=member.id,
                amount=Decimal("10"),
                currency="USD",
                type="dime",
                status="confirme",
                payment_method="especes",
                receipt_number="REC-T-1",
                created_at=stamp,
            ),
            Donation(
                donor_id=member.id,
                amount=Decimal("15"),
                currency="USD",
                type="dime",
                status="confirme",
                payment_method="mpesa",
                created_at=stamp,
            ),
            Donation(
                donor_id=member.id,
                amount=Decimal("99"),
                currency="USD",
                type="dime",
                status="initie",
                payment_method="mpesa",
                created_at=stamp,
            ),
            Donation(
                donor_id=member.id,
                amount=Decimal("5"),
                currency="USD",
                type="dime",
                status="confirme",
                payment_method="especes",
                created_at=datetime(2025, 6, 1, tzinfo=UTC),
            ),
        ]
    )
    db_session.commit()

    login_as(UserRole.MEMBER, member_id=member.id)
    r = db_client.get(f"{API}/attestations/{member.id}", params={"annee": 2026})
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["member"]["first_name"] == "Esther"
    assert len(body["donations"]) == 2
    assert Decimal(body["totals"]["USD"]["dime"]) == Decimal("25.00")
    assert (
        db_client.get(f"{API}/attestations/{other.id}", params={"annee": 2026}).status_code == 403
    )
    login_as(UserRole.TREASURER)
    assert (
        db_client.get(f"{API}/attestations/{other.id}", params={"annee": 2026}).status_code == 200
    )
    donors = db_client.get(f"{API}/attestations/donateurs", params={"annee": 2026}).json()
    assert [d["first_name"] for d in donors] == ["Esther"]
    assert db_client.get(f"{API}/attestations/donateurs", params={"annee": 2025}).json()[0][
        "id"
    ] == str(member.id)
    login_as(UserRole.SECRETARY)
    assert db_client.get(f"{API}/attestations/donateurs", params={"annee": 2026}).status_code == 403


# --- Rapprochement Mobile Money ------------------------------------------------------


def test_rapprochement_mobile_money_ne_confirme_aucun_don(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    stamp = datetime(2026, 10, 10, 12, tzinfo=UTC)
    confirmed = Donation(
        amount=Decimal("20"),
        currency="USD",
        type="offrande",
        status="confirme",
        payment_method="mpesa",
        external_ref="MP-1",
        created_at=stamp,
    )
    pending = Donation(
        amount=Decimal("30"),
        currency="USD",
        type="dime",
        status="initie",
        payment_method="mpesa",
        external_ref="MP-2",
        created_at=stamp,
    )
    missing = Donation(
        amount=Decimal("8"),
        currency="USD",
        type="dime",
        status="confirme",
        payment_method="mpesa",
        external_ref="MP-9",
        created_at=stamp,
    )
    db_session.add_all([confirmed, pending, missing])
    db_session.commit()

    login_as(UserRole.TREASURER)
    mpesa = _account(db_session, "M-Pesa USD")
    lines = [
        {"external_ref": "MP-1", "date": "2026-10-10", "amount": "20", "fee": "0.40"},
        {"external_ref": "MP-2", "date": "2026-10-10", "amount": "30", "fee": "0.60"},
        {"external_ref": "MP-3", "date": "2026-10-11", "amount": "12", "fee": "0.24"},
    ]
    body = {
        "cash_account_id": mpesa,
        "period_start": "2026-10-01",
        "period_end": "2026-10-31",
        "lines": lines,
    }
    cash = _account(db_session, "Caisse espèces USD")
    assert (
        db_client.post(f"{API}/releves", json={**body, "cash_account_id": cash}).status_code == 422
    )
    r = db_client.post(f"{API}/releves", json=body)
    assert r.status_code == 201, r.text
    statement_id = r.json()["id"]

    result = db_client.get(f"{API}/releves/{statement_id}/rapprochement").json()
    assert [m["external_ref"] for m in result["matched"]] == ["MP-1"]
    assert {m["external_ref"] for m in result["statement_only"]} == {"MP-2", "MP-3"}
    assert [m["external_ref"] for m in result["app_only"]] == ["MP-9"]
    assert result["totals"]["fees"] == "1.24"
    assert result["is_balanced"] is False
    db_session.refresh(pending)
    assert pending.status == "initie"

    r = db_client.post(f"{API}/releves/{statement_id}/frais")
    assert r.status_code == 200, r.text
    fees = db_session.get(FinancialTransaction, uuid.UUID(r.json()["fees_transaction_id"]))
    assert fees is not None and fees.amount == Decimal("1.24") and fees.direction == "sortie"
    assert db_client.post(f"{API}/releves/{statement_id}/frais").status_code == 409

    login_as(UserRole.MEMBER)
    assert db_client.get(f"{API}/releves/{statement_id}/rapprochement").status_code == 403


# --- Rapport mensuel -----------------------------------------------------------------


def test_rapport_mensuel_pour_le_conseil(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.TREASURER)
    usd, bank = _account(db_session, "Caisse espèces USD"), _account(db_session, "Banque USD")
    cdf = _account(db_session, "Caisse espèces CDF")
    _income(db_session, db_client, usd, "100", day=OCT)
    _income(db_session, db_client, usd, "300", day=NOV)
    _income(db_session, db_client, cdf, "57000", day=NOV)
    wrong = _income(db_session, db_client, usd, "40", day=NOV)
    db_client.post(
        f"{API}/operations/{wrong['id']}/contre-ecriture",
        json={"reason": "Erreur", "operation_date": NOV},
    )
    _operation(
        db_client,
        direction="sortie",
        category_id=_category(db_session, "energie_eau"),
        cash_account_id=usd,
        amount="50",
        description="SNEL",
        operation_date=NOV,
    )
    db_client.post(
        f"{API}/transferts",
        json={
            "from_account_id": usd,
            "to_account_id": bank,
            "amount": "200",
            "description": "Dépôt",
            "operation_date": NOV,
        },
    )
    db_client.post(f"{API}/taux", json={"rate_date": "2026-11-01", "cdf_per_usd": "2850"})

    login_as(UserRole.PASTOR)
    r = db_client.get(f"{API}/rapports/mensuel", params={"annee": 2026, "mois": 11})
    assert r.status_code == 200, r.text
    report = r.json()
    usd_part = report["currencies"]["USD"]
    [offerings] = [line for line in usd_part["income"] if line["label"] == "Offrandes"]
    assert offerings == {
        "key": _category(db_session, "offrande"),
        "label": "Offrandes",
        "amount": "300.00",
        "previous": "100.00",
        "variation": "200.00",
    }
    assert usd_part["total_income"] == "300.00"
    assert usd_part["total_expenses"] == "50.00"
    assert usd_part["result"] == "250.00"
    assert usd_part["previous_total_income"] == "100.00"
    accounts = {a["name"]: a for a in report["accounts"]}
    assert accounts["Caisse espèces USD"]["opening"] == "100.00"
    assert accounts["Caisse espèces USD"]["closing"] == "150.00"
    assert accounts["Banque USD"]["closing"] == "200.00"
    assert report["consolidated_usd"]["total_income"] == "320.00"
    assert report["consolidated_usd"]["cash"] == "370.00"
    assert report["is_closed"] is False

    login_as(UserRole.MEMBER)
    params = {"annee": 2026, "mois": 11}
    assert db_client.get(f"{API}/rapports/mensuel", params=params).status_code == 403


def test_comptabilite_sans_authentification(db_client: TestClient) -> None:
    assert db_client.get(f"{API}/caisses").status_code == 401
    assert db_client.get(f"{API}/rapports/mensuel?annee=2026&mois=1").status_code == 401


def test_depense_trace_dans_le_journal(
    db_client: TestClient, db_session: Session, login_as: LoginAs
) -> None:
    login_as(UserRole.SECRETARY)
    expense = db_client.post(f"{API}/depenses", json=_expense(db_session)).json()
    actions = db_session.execute(
        select(AuditLog.action).where(AuditLog.entity_id == uuid.UUID(expense["id"]))
    ).scalars()
    assert list(actions) == ["create"]
    assert db_session.get(ExpenseRequest, uuid.UUID(expense["id"])) is not None
    assert date.fromisoformat(expense["created_at"][:10]) <= today() + timedelta(days=1)
