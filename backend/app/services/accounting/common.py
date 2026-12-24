"""Règles partagées de la comptabilité : rôles, dates, périodes, soldes, audit."""

from __future__ import annotations

import uuid
from datetime import UTC, date, datetime
from decimal import Decimal
from typing import Any
from zoneinfo import ZoneInfo

from fastapi import HTTPException, status
from fastapi.encoders import jsonable_encoder
from sqlalchemy import case, func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models.accounting import AccountingCategory, AccountingPeriod, CashAccount
from app.models.audit import AuditLog
from app.models.finance import FinancialTransaction, TransactionDirection
from app.models.user import User, UserRole

CENT = Decimal("0.01")

# Lecture des comptes : le pasteur lit tout, sans écrire (ARCHITECTURE.md §5).
READ_ROLES = frozenset(
    {UserRole.SUPER_ADMIN.value, UserRole.PASTOR.value, UserRole.TREASURER.value}
)
WRITE_ROLES = frozenset({UserRole.SUPER_ADMIN.value, UserRole.TREASURER.value})
# Personnes qui peuvent compter les offrandes d'un culte.
COUNTER_ROLES = frozenset(
    {
        UserRole.SUPER_ADMIN.value,
        UserRole.PASTOR.value,
        UserRole.TREASURER.value,
        UserRole.SECRETARY.value,
    }
)
EXPENSE_REQUESTER_ROLES = COUNTER_ROLES | {UserRole.DEPARTMENT_LEADER.value}
EXPENSE_APPROVER_ROLES = frozenset({UserRole.SUPER_ADMIN.value, UserRole.PASTOR.value})
EXPENSE_PAYER_ROLES = WRITE_ROLES


def forbidden() -> HTTPException:
    return HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Accès refusé pour ce rôle.")


def not_found(what: str) -> HTTPException:
    return HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=f"{what} introuvable.")


def refused(detail: str) -> HTTPException:
    return HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail=detail)


def conflict(detail: str) -> HTTPException:
    return HTTPException(status_code=status.HTTP_409_CONFLICT, detail=detail)


def ensure_role(user: User, roles: frozenset[str]) -> None:
    if user.role not in roles:
        raise forbidden()


def today() -> date:
    """Date du jour à Lubumbashi (et non en UTC)."""
    return datetime.now(ZoneInfo(get_settings().accounting_timezone)).date()


def local_date(moment: datetime) -> date:
    return moment.astimezone(ZoneInfo(get_settings().accounting_timezone)).date()


def month_bounds(year: int, month: int) -> tuple[date, date]:
    """Premier jour du mois et premier jour du mois suivant."""
    start = date(year, month, 1)
    end = date(year + 1, 1, 1) if month == 12 else date(year, month + 1, 1)
    return start, end


def previous_month(year: int, month: int) -> tuple[int, int]:
    return (year - 1, 12) if month == 1 else (year, month - 1)


def is_period_closed(db: Session, day: date) -> bool:
    stmt = select(AccountingPeriod.id).where(
        AccountingPeriod.year == day.year, AccountingPeriod.month == day.month
    )
    return db.execute(stmt).first() is not None


def ensure_period_open(db: Session, day: date) -> None:
    if is_period_closed(db, day):
        raise refused(
            f"Le mois {day.month:02d}/{day.year} est clôturé : "
            "corrigez par une contre-écriture dans un mois ouvert."
        )


def get_account(db: Session, account_id: uuid.UUID, *, active: bool = True) -> CashAccount:
    account = db.get(CashAccount, account_id)
    if account is None or account.deleted_at is not None:
        raise not_found("Caisse")
    if active and not account.is_active:
        raise refused("Cette caisse est désactivée.")
    return account


def get_category(
    db: Session, category_id: uuid.UUID, *, direction: str | None = None, allow_system: bool = False
) -> AccountingCategory:
    category = db.get(AccountingCategory, category_id)
    if category is None:
        raise not_found("Rubrique")
    if not category.is_active:
        raise refused("Cette rubrique est désactivée.")
    if direction is not None and category.direction != direction:
        kind = "de recette" if direction == TransactionDirection.ENTREE.value else "de dépense"
        raise refused(f"La rubrique « {category.label} » n'est pas une rubrique {kind}.")
    if category.is_system and not allow_system:
        raise refused(f"La rubrique « {category.label} » est réservée aux écritures automatiques.")
    return category


def category_by_code(db: Session, code: str) -> AccountingCategory:
    category = db.execute(
        select(AccountingCategory).where(AccountingCategory.code == code)
    ).scalar_one_or_none()
    if category is None:
        raise refused(f"Rubrique « {code} » absente : vérifiez le plan de comptes.")
    return category


def _signed_amount() -> Any:
    return case(
        (
            FinancialTransaction.direction == TransactionDirection.ENTREE.value,
            FinancialTransaction.amount,
        ),
        else_=-FinancialTransaction.amount,
    )


def account_balances(
    db: Session, *, before: date | None = None, account_ids: list[uuid.UUID] | None = None
) -> dict[uuid.UUID, Decimal]:
    """Mouvements nets par caisse (hors solde d'ouverture), avant une date exclue."""
    stmt = (
        select(FinancialTransaction.cash_account_id, func.coalesce(func.sum(_signed_amount()), 0))
        .where(
            FinancialTransaction.deleted_at.is_(None),
            FinancialTransaction.cash_account_id.is_not(None),
        )
        .group_by(FinancialTransaction.cash_account_id)
    )
    if before is not None:
        stmt = stmt.where(FinancialTransaction.operation_date < before)
    if account_ids is not None:
        stmt = stmt.where(FinancialTransaction.cash_account_id.in_(account_ids))
    return {row[0]: Decimal(row[1]) for row in db.execute(stmt)}


def account_balance(db: Session, account: CashAccount) -> Decimal:
    movements = account_balances(db, account_ids=[account.id]).get(account.id, Decimal("0"))
    return (account.opening_balance + movements).quantize(CENT)


def ensure_funds(db: Session, account: CashAccount, amount: Decimal) -> None:
    """Refuse une sortie qui rendrait le solde de la caisse négatif."""
    db.execute(select(CashAccount.id).where(CashAccount.id == account.id).with_for_update())
    balance = account_balance(db, account)
    if amount > balance:
        raise refused(
            f"Solde insuffisant dans « {account.name} » : {balance} {account.currency} disponibles."
        )


def serialize(row: Any) -> dict[str, Any]:
    values = {column.key: getattr(row, column.key) for column in row.__table__.columns}
    return jsonable_encoder(values)


def audit(
    db: Session, *, user: User | None, action: str, row: Any, before: dict[str, Any] | None
) -> None:
    db.flush()
    db.refresh(row)
    db.add(
        AuditLog(
            user_id=user.id if user else None,
            action=action,
            table_name=row.__tablename__,
            entity_id=getattr(row, "id", None),
            before=before,
            after=serialize(row),
        )
    )
    db.flush()


def flush_or_conflict(db: Session, row: Any, message: str) -> None:
    """Écrit la ligne dans un point de sauvegarde ; un doublon devient une erreur 409."""
    try:
        with db.begin_nested():
            db.add(row)
            db.flush()
    except IntegrityError as exc:
        raise conflict(message) from exc


def new_transaction(
    db: Session,
    *,
    user: User,
    account: CashAccount,
    category: AccountingCategory,
    direction: str,
    amount: Decimal,
    description: str,
    operation_date: date,
    transaction_id: uuid.UUID | None = None,
    **extra: Any,
) -> FinancialTransaction:
    """Crée une opération dans une caisse ; le mois doit être ouvert."""
    ensure_period_open(db, operation_date)
    row = FinancialTransaction(
        id=transaction_id or uuid.uuid4(),
        direction=direction,
        category=category.label,
        category_id=category.id,
        cash_account_id=account.id,
        amount=amount,
        currency=account.currency,
        description=description,
        operation_date=operation_date,
        recorded_by_user_id=user.id,
        **extra,
    )
    db.add(row)
    audit(db, user=user, action="create", row=row, before=None)
    return row


def now() -> datetime:
    return datetime.now(UTC)
