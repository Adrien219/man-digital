"""Rapprochement Mobile Money : relevé de l'opérateur face aux dons enregistrés dans l'app.

Le rapprochement signale les différences ; il ne confirme jamais un don. Seul le webhook
signé de l'opérateur confirme un don (AI_RULES.md, règle 2.8).
"""

from __future__ import annotations

import uuid
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.accounting import CashAccountKind, MobileMoneyStatement
from app.models.finance import Donation, DonationStatus, TransactionDirection
from app.models.user import User
from app.services.accounting.common import (
    CENT,
    READ_ROLES,
    WRITE_ROLES,
    audit,
    category_by_code,
    conflict,
    ensure_role,
    get_account,
    local_date,
    new_transaction,
    not_found,
    refused,
    serialize,
)

MOBILE_MONEY_KINDS = {
    CashAccountKind.MPESA.value,
    CashAccountKind.ORANGE_MONEY.value,
    CashAccountKind.AIRTEL_MONEY.value,
}


def _get(db: Session, statement_id: uuid.UUID) -> MobileMoneyStatement:
    statement = db.get(MobileMoneyStatement, statement_id)
    if statement is None:
        raise not_found("Relevé")
    return statement


def list_statements(db: Session, *, user: User, limit: int) -> list[MobileMoneyStatement]:
    ensure_role(user, READ_ROLES)
    stmt = (
        select(MobileMoneyStatement)
        .order_by(MobileMoneyStatement.period_end.desc(), MobileMoneyStatement.created_at.desc())
        .limit(limit)
    )
    return list(db.execute(stmt).scalars())


def create_statement(db: Session, *, user: User, data: dict[str, Any]) -> MobileMoneyStatement:
    ensure_role(user, WRITE_ROLES)
    account = get_account(db, data["cash_account_id"])
    if account.kind not in MOBILE_MONEY_KINDS:
        raise refused("Un relevé se rattache à une caisse Mobile Money.")
    if data["period_end"] < data["period_start"]:
        raise refused("La fin de période précède son début.")
    refs = [line["external_ref"] for line in data["lines"]]
    if len(refs) != len(set(refs)):
        raise refused("Une même référence apparaît deux fois dans le relevé.")
    for line in data["lines"]:
        if not data["period_start"] <= line["date"] <= data["period_end"]:
            raise refused(f"La ligne {line['external_ref']} est hors de la période du relevé.")
    statement = MobileMoneyStatement(
        cash_account_id=account.id,
        period_start=data["period_start"],
        period_end=data["period_end"],
        lines=[
            {
                "external_ref": line["external_ref"],
                "date": line["date"].isoformat(),
                "amount": str(line["amount"]),
                "fee": str(line["fee"]),
            }
            for line in data["lines"]
        ],
        recorded_by_user_id=user.id,
        notes=data["notes"],
    )
    db.add(statement)
    audit(db, user=user, action="create", row=statement, before=None)
    db.commit()
    return statement


def reconcile(db: Session, *, user: User, statement_id: uuid.UUID) -> dict[str, Any]:
    ensure_role(user, READ_ROLES)
    statement = _get(db, statement_id)
    account = get_account(db, statement.cash_account_id, active=False)
    candidates = db.execute(
        select(Donation).where(
            Donation.deleted_at.is_(None),
            Donation.payment_method == account.kind,
            Donation.currency == account.currency,
        )
    ).scalars()
    in_period = [
        d
        for d in candidates
        if statement.period_start <= local_date(d.created_at) <= statement.period_end
    ]
    by_ref = {d.external_ref: d for d in in_period if d.external_ref}
    matched: list[dict[str, Any]] = []
    amount_mismatch: list[dict[str, Any]] = []
    statement_only: list[dict[str, Any]] = []
    seen: set[uuid.UUID] = set()
    for line in statement.lines:
        donation = by_ref.get(line["external_ref"])
        if donation is not None:
            seen.add(donation.id)
        entry = {**line, "donation_id": str(donation.id) if donation else None}
        if donation is None:
            entry["reason"] = "Paiement absent de l'application"
            statement_only.append(entry)
        elif donation.status != DonationStatus.CONFIRME.value:
            # Le webhook n'a pas confirmé ce don : on le signale sans le confirmer.
            entry["reason"] = "Don non confirmé par l'opérateur dans l'application"
            entry["donation_status"] = donation.status
            statement_only.append(entry)
        elif Decimal(line["amount"]) != donation.amount:
            entry["app_amount"] = str(donation.amount)
            amount_mismatch.append(entry)
        else:
            matched.append(entry)
    app_only = [
        {
            "donation_id": str(d.id),
            "external_ref": d.external_ref,
            "date": local_date(d.created_at).isoformat(),
            "amount": str(d.amount),
        }
        for d in in_period
        if d.status == DonationStatus.CONFIRME.value and d.id not in seen
    ]
    statement_total = sum((Decimal(line["amount"]) for line in statement.lines), Decimal("0"))
    fees_total = sum((Decimal(line["fee"]) for line in statement.lines), Decimal("0"))
    app_total = sum(
        (d.amount for d in in_period if d.status == DonationStatus.CONFIRME.value), Decimal("0")
    )
    return {
        "statement": serialize(statement),
        "account": {"id": str(account.id), "name": account.name, "currency": account.currency},
        "matched": matched,
        "amount_mismatch": amount_mismatch,
        "statement_only": statement_only,
        "app_only": app_only,
        "totals": {
            "statement": str(statement_total.quantize(CENT)),
            "fees": str(fees_total.quantize(CENT)),
            "app_confirmed": str(app_total.quantize(CENT)),
            "difference": str((statement_total - app_total).quantize(CENT)),
        },
        "is_balanced": not (amount_mismatch or statement_only or app_only),
    }


def record_fees(db: Session, *, user: User, statement_id: uuid.UUID) -> MobileMoneyStatement:
    """Enregistre une seule fois, en dépense de la caisse, les frais du relevé."""
    ensure_role(user, WRITE_ROLES)
    statement = db.execute(
        select(MobileMoneyStatement)
        .where(MobileMoneyStatement.id == statement_id)
        .with_for_update()
    ).scalar_one_or_none()
    if statement is None:
        raise not_found("Relevé")
    if statement.fees_transaction_id is not None:
        raise conflict("Les frais de ce relevé sont déjà enregistrés.")
    fees = sum((Decimal(line["fee"]) for line in statement.lines), Decimal("0")).quantize(CENT)
    if fees <= 0:
        raise refused("Ce relevé ne comporte aucun frais.")
    account = get_account(db, statement.cash_account_id)
    before = serialize(statement)
    transaction = new_transaction(
        db,
        user=user,
        account=account,
        category=category_by_code(db, "frais_operateur"),
        direction=TransactionDirection.SORTIE.value,
        amount=fees,
        description=(
            f"Frais {account.name} du {statement.period_start:%d/%m/%Y} "
            f"au {statement.period_end:%d/%m/%Y}"
        ),
        operation_date=statement.period_end,
    )
    statement.fees_transaction_id = transaction.id
    audit(db, user=user, action="record_fees", row=statement, before=before)
    db.commit()
    return statement
