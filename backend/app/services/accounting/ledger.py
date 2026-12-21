"""Caisses, rubriques, opérations, contre-écritures, transferts et taux de change."""

from __future__ import annotations

import uuid
from datetime import date
from decimal import ROUND_HALF_UP, Decimal
from typing import Any

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.accounting import AccountingCategory, CashAccount, ExchangeRate
from app.models.finance import Currency, FinancialTransaction, TransactionDirection
from app.models.user import User
from app.services.accounting.common import (
    CENT,
    EXPENSE_REQUESTER_ROLES,
    READ_ROLES,
    WRITE_ROLES,
    account_balance,
    account_balances,
    audit,
    category_by_code,
    conflict,
    ensure_funds,
    ensure_period_open,
    ensure_role,
    flush_or_conflict,
    get_account,
    get_category,
    new_transaction,
    not_found,
    refused,
    serialize,
    today,
)

# --- Caisses -------------------------------------------------------------------------


def _account_out(account: CashAccount, movements: Decimal) -> dict[str, Any]:
    return {
        **{key: getattr(account, key) for key in ("id", "name", "kind", "currency")},
        "opening_balance": account.opening_balance,
        "is_active": account.is_active,
        "balance": (account.opening_balance + movements).quantize(CENT),
    }


def list_accounts(db: Session, *, user: User) -> list[dict[str, Any]]:
    ensure_role(user, READ_ROLES)
    accounts = db.execute(
        select(CashAccount)
        .where(CashAccount.deleted_at.is_(None))
        .order_by(CashAccount.kind, CashAccount.currency, CashAccount.name)
    ).scalars()
    movements = account_balances(db)
    return [_account_out(a, movements.get(a.id, Decimal("0"))) for a in accounts]


def list_account_choices(db: Session, *, user: User) -> list[CashAccount]:
    """Caisses actives sans leur solde : pour les compteurs et demandeurs de dépense."""
    ensure_role(user, READ_ROLES | EXPENSE_REQUESTER_ROLES)
    return list(
        db.execute(
            select(CashAccount)
            .where(CashAccount.deleted_at.is_(None), CashAccount.is_active.is_(True))
            .order_by(CashAccount.kind, CashAccount.currency, CashAccount.name)
        ).scalars()
    )


def create_account(db: Session, *, user: User, data: dict[str, Any]) -> dict[str, Any]:
    ensure_role(user, WRITE_ROLES)
    account = CashAccount(**data)
    flush_or_conflict(db, account, "Une caisse porte déjà ce nom.")
    audit(db, user=user, action="create", row=account, before=None)
    db.commit()
    return _account_out(account, Decimal("0"))


def update_account(
    db: Session, *, user: User, account_id: uuid.UUID, data: dict[str, Any]
) -> dict[str, Any]:
    ensure_role(user, WRITE_ROLES)
    account = get_account(db, account_id, active=False)
    if data.get("is_active") is False and account_balance(db, account) != 0:
        raise refused("Videz la caisse (transfert) avant de la désactiver.")
    before = serialize(account)
    for key, value in data.items():
        if value is not None:
            setattr(account, key, value)
    flush_or_conflict(db, account, "Une caisse porte déjà ce nom.")
    audit(db, user=user, action="update", row=account, before=before)
    db.commit()
    return _account_out(account, account_balance(db, account) - account.opening_balance)


# --- Rubriques -----------------------------------------------------------------------


def list_categories(
    db: Session, *, user: User, direction: str | None, include_inactive: bool
) -> list[AccountingCategory]:
    ensure_role(user, READ_ROLES | EXPENSE_REQUESTER_ROLES)
    stmt = select(AccountingCategory).order_by(
        AccountingCategory.direction, AccountingCategory.sort_order, AccountingCategory.label
    )
    if direction is not None:
        stmt = stmt.where(AccountingCategory.direction == direction)
    if not include_inactive:
        stmt = stmt.where(AccountingCategory.is_active.is_(True))
    return list(db.execute(stmt).scalars())


def create_category(db: Session, *, user: User, data: dict[str, Any]) -> AccountingCategory:
    ensure_role(user, WRITE_ROLES)
    category = AccountingCategory(**data)
    flush_or_conflict(db, category, "Une rubrique porte déjà ce code.")
    audit(db, user=user, action="create", row=category, before=None)
    db.commit()
    return category


def update_category(
    db: Session, *, user: User, category_id: uuid.UUID, data: dict[str, Any]
) -> AccountingCategory:
    ensure_role(user, WRITE_ROLES)
    category = db.get(AccountingCategory, category_id)
    if category is None:
        raise not_found("Rubrique")
    if category.is_system and data.get("is_active") is False:
        raise refused("Une rubrique système ne peut pas être désactivée.")
    before = serialize(category)
    for key, value in data.items():
        if value is not None:
            setattr(category, key, value)
    audit(db, user=user, action="update", row=category, before=before)
    db.commit()
    return category


# --- Opérations ----------------------------------------------------------------------


def list_operations(
    db: Session,
    *,
    user: User,
    account_id: uuid.UUID | None,
    start: date | None,
    end: date | None,
    page: int,
    size: int,
) -> dict[str, Any]:
    ensure_role(user, READ_ROLES)
    stmt = select(FinancialTransaction).where(FinancialTransaction.deleted_at.is_(None))
    if account_id is not None:
        stmt = stmt.where(FinancialTransaction.cash_account_id == account_id)
    if start is not None:
        stmt = stmt.where(FinancialTransaction.operation_date >= start)
    if end is not None:
        stmt = stmt.where(FinancialTransaction.operation_date <= end)
    total = db.execute(select(func.count()).select_from(stmt.subquery())).scalar_one()
    rows = db.execute(
        stmt.order_by(
            FinancialTransaction.operation_date.desc(), FinancialTransaction.created_at.desc()
        )
        .offset((page - 1) * size)
        .limit(size)
    ).scalars()
    return {"items": list(rows), "total": total, "page": page, "size": size}


def create_operation(db: Session, *, user: User, data: dict[str, Any]) -> FinancialTransaction:
    ensure_role(user, WRITE_ROLES)
    if data["id"] is not None:
        existing = db.get(FinancialTransaction, data["id"])
        if existing is not None:
            # Renvoi d'une opération déjà reçue (file hors ligne) : rien à refaire.
            if existing.recorded_by_user_id != user.id:
                raise conflict("Cet identifiant d'opération est déjà utilisé.")
            return existing
    account = get_account(db, data["cash_account_id"])
    category = get_category(db, data["category_id"], direction=data["direction"])
    operation_date = data["operation_date"] or today()
    if data["direction"] == TransactionDirection.SORTIE.value:
        ensure_funds(db, account, data["amount"])
    row = new_transaction(
        db,
        user=user,
        account=account,
        category=category,
        direction=data["direction"],
        amount=data["amount"],
        description=data["description"],
        operation_date=operation_date,
        transaction_id=data["id"],
        reference=data["reference"],
        department_id=data["department_id"],
        project_label=data["project_label"],
    )
    db.commit()
    return row


def reverse_operation(
    db: Session, *, user: User, transaction_id: uuid.UUID, reason: str, operation_date: date | None
) -> FinancialTransaction:
    """Contre-écriture : opération inverse, même rubrique et même caisse, dans un mois ouvert."""
    ensure_role(user, WRITE_ROLES)
    original = db.get(FinancialTransaction, transaction_id)
    if original is None or original.deleted_at is not None:
        raise not_found("Opération")
    if original.reverses_transaction_id is not None:
        raise refused("Une contre-écriture ne s'annule pas : saisissez une nouvelle opération.")
    already = db.execute(
        select(FinancialTransaction.id).where(
            FinancialTransaction.reverses_transaction_id == original.id,
            FinancialTransaction.deleted_at.is_(None),
        )
    ).first()
    if already:
        raise conflict("Cette opération a déjà été annulée par une contre-écriture.")
    day = operation_date or today()
    ensure_period_open(db, day)
    direction = (
        TransactionDirection.SORTIE.value
        if original.direction == TransactionDirection.ENTREE.value
        else TransactionDirection.ENTREE.value
    )
    if original.cash_account_id is not None and direction == TransactionDirection.SORTIE.value:
        ensure_funds(db, get_account(db, original.cash_account_id, active=False), original.amount)
    row = FinancialTransaction(
        direction=direction,
        category=original.category,
        category_id=original.category_id,
        cash_account_id=original.cash_account_id,
        amount=original.amount,
        currency=original.currency,
        description=f"Contre-écriture : {reason}",
        reference=original.reference,
        operation_date=day,
        department_id=original.department_id,
        project_label=original.project_label,
        reverses_transaction_id=original.id,
        recorded_by_user_id=user.id,
    )
    db.add(row)
    audit(db, user=user, action="reverse", row=row, before=serialize(original))
    db.commit()
    return row


# --- Transferts et change ------------------------------------------------------------


def rate_for(db: Session, day: date) -> ExchangeRate | None:
    """Dernier taux connu à cette date (le taux d'un jour vaut jusqu'au suivant)."""
    return db.execute(
        select(ExchangeRate)
        .where(ExchangeRate.rate_date <= day)
        .order_by(ExchangeRate.rate_date.desc())
        .limit(1)
    ).scalar_one_or_none()


def convert(amount: Decimal, *, source: str, target: str, cdf_per_usd: Decimal) -> Decimal:
    if source == target:
        return amount
    if source == Currency.USD.value:
        converted = amount * cdf_per_usd
    else:
        converted = amount / cdf_per_usd
    return converted.quantize(CENT, rounding=ROUND_HALF_UP)


def create_transfer(db: Session, *, user: User, data: dict[str, Any]) -> dict[str, Any]:
    ensure_role(user, WRITE_ROLES)
    if data["from_account_id"] == data["to_account_id"]:
        raise refused("Choisissez deux caisses différentes.")
    source = get_account(db, data["from_account_id"])
    target = get_account(db, data["to_account_id"])
    day = data["operation_date"] or today()
    rate: Decimal | None = None
    if source.currency != target.currency:
        rate = data["exchange_rate"]
        if rate is None:
            known = rate_for(db, day)
            if known is None:
                raise refused("Aucun taux de change enregistré : saisissez le taux du jour.")
            rate = known.cdf_per_usd
    amount = data["amount"]
    received = convert(amount, source=source.currency, target=target.currency, cdf_per_usd=rate)
    if received <= 0:
        raise refused("Montant trop faible pour ce change.")
    ensure_funds(db, source, amount)
    group_id = uuid.uuid4()
    label = "Change" if rate is not None else "Transfert"
    exit_row = new_transaction(
        db,
        user=user,
        account=source,
        category=category_by_code(db, "transfert_sortant"),
        direction=TransactionDirection.SORTIE.value,
        amount=amount,
        description=f"{label} vers {target.name} : {data['description']}",
        operation_date=day,
        transfer_group_id=group_id,
        exchange_rate=rate,
    )
    entry_row = new_transaction(
        db,
        user=user,
        account=target,
        category=category_by_code(db, "transfert_entrant"),
        direction=TransactionDirection.ENTREE.value,
        amount=received,
        description=f"{label} depuis {source.name} : {data['description']}",
        operation_date=day,
        transfer_group_id=group_id,
        exchange_rate=rate,
    )
    db.commit()
    return {"transfer_group_id": group_id, "exit": exit_row, "entry": entry_row}


# --- Taux de change ------------------------------------------------------------------


def list_rates(db: Session, *, user: User, limit: int) -> list[ExchangeRate]:
    ensure_role(user, READ_ROLES)
    stmt = select(ExchangeRate).order_by(ExchangeRate.rate_date.desc()).limit(limit)
    return list(db.execute(stmt).scalars())


def create_rate(db: Session, *, user: User, data: dict[str, Any]) -> ExchangeRate:
    ensure_role(user, WRITE_ROLES)
    if data["rate_date"] > today():
        raise refused("Le taux ne peut pas être daté dans le futur.")
    rate = ExchangeRate(**data, recorded_by_user_id=user.id)
    flush_or_conflict(db, rate, "Un taux est déjà enregistré pour cette date.")
    audit(db, user=user, action="create", row=rate, before=None)
    db.commit()
    return rate
