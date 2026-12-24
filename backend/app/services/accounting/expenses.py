"""Demandes de dépense : le demandeur soumet, le pasteur approuve, le trésorier paie."""

from __future__ import annotations

import uuid
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models.accounting import ExpenseRequest, ExpenseStatus
from app.models.finance import Currency, TransactionDirection
from app.models.group import Group
from app.models.user import User, UserRole
from app.services.accounting.common import (
    EXPENSE_APPROVER_ROLES,
    EXPENSE_PAYER_ROLES,
    EXPENSE_REQUESTER_ROLES,
    READ_ROLES,
    WRITE_ROLES,
    audit,
    conflict,
    ensure_funds,
    ensure_role,
    forbidden,
    get_account,
    get_category,
    new_transaction,
    not_found,
    now,
    refused,
    serialize,
    today,
)


def self_approval_limit(currency: str) -> Decimal:
    """Montant jusqu'auquel le trésorier approuve seul (0 = toujours le pasteur)."""
    settings = get_settings()
    if currency == Currency.USD.value:
        return settings.expense_self_approval_max_usd
    return settings.expense_self_approval_max_cdf


def _get(db: Session, expense_id: uuid.UUID) -> ExpenseRequest:
    expense = db.get(ExpenseRequest, expense_id)
    if expense is None or expense.deleted_at is not None:
        raise not_found("Demande de dépense")
    return expense


def _visible(user: User, expense: ExpenseRequest) -> bool:
    return user.role in READ_ROLES or expense.requested_by_user_id == user.id


def list_expenses(
    db: Session, *, user: User, status: str | None, limit: int
) -> list[ExpenseRequest]:
    ensure_role(user, EXPENSE_REQUESTER_ROLES)
    stmt = select(ExpenseRequest).where(ExpenseRequest.deleted_at.is_(None))
    if user.role not in READ_ROLES:
        stmt = stmt.where(ExpenseRequest.requested_by_user_id == user.id)
    if status is not None:
        stmt = stmt.where(ExpenseRequest.status == status)
    stmt = stmt.order_by(ExpenseRequest.created_at.desc()).limit(limit)
    return list(db.execute(stmt).scalars())


def get_expense(db: Session, *, user: User, expense_id: uuid.UUID) -> ExpenseRequest:
    ensure_role(user, EXPENSE_REQUESTER_ROLES)
    expense = _get(db, expense_id)
    if not _visible(user, expense):
        raise forbidden()
    return expense


def create_expense(db: Session, *, user: User, data: dict[str, Any]) -> ExpenseRequest:
    ensure_role(user, EXPENSE_REQUESTER_ROLES)
    if data["id"] is not None:
        existing = db.get(ExpenseRequest, data["id"])
        if existing is not None:
            if existing.requested_by_user_id != user.id:
                raise conflict("Cet identifiant de demande est déjà utilisé.")
            return existing
    get_category(db, data["category_id"], direction=TransactionDirection.SORTIE.value)
    department_id = data["department_id"]
    if department_id is not None:
        group = db.get(Group, department_id)
        if group is None or group.deleted_at is not None:
            raise not_found("Département")
    expense = ExpenseRequest(
        id=data["id"] or uuid.uuid4(),
        requested_by_user_id=user.id,
        department_id=department_id,
        category_id=data["category_id"],
        amount=data["amount"],
        currency=data["currency"],
        description=data["description"],
        status=ExpenseStatus.SOUMISE.value,
    )
    db.add(expense)
    audit(db, user=user, action="create", row=expense, before=None)
    db.commit()
    return expense


def decide_expense(
    db: Session, *, user: User, expense_id: uuid.UUID, approve: bool, comment: str | None
) -> ExpenseRequest:
    expense = _get(db, expense_id)
    may_decide = user.role in EXPENSE_APPROVER_ROLES or (
        user.role == UserRole.TREASURER.value
        and expense.amount <= self_approval_limit(expense.currency)
    )
    if not may_decide:
        raise forbidden()
    if expense.requested_by_user_id == user.id:
        raise refused("Vous ne pouvez pas approuver votre propre demande.")
    if expense.status != ExpenseStatus.SOUMISE.value:
        raise conflict("Cette demande a déjà été traitée.")
    if not approve and not (comment or "").strip():
        raise refused("Indiquez le motif du refus.")
    before = serialize(expense)
    expense.status = ExpenseStatus.APPROUVEE.value if approve else ExpenseStatus.REJETEE.value
    expense.decided_by_user_id = user.id
    expense.decided_at = now()
    expense.decision_comment = (comment or "").strip() or None
    audit(db, user=user, action="approve" if approve else "reject", row=expense, before=before)
    db.commit()
    return expense


def pay_expense(db: Session, *, user: User, expense_id: uuid.UUID, data: dict[str, Any]) -> Any:
    ensure_role(user, EXPENSE_PAYER_ROLES)
    expense = db.execute(
        select(ExpenseRequest).where(ExpenseRequest.id == expense_id).with_for_update()
    ).scalar_one_or_none()
    if expense is None or expense.deleted_at is not None:
        raise not_found("Demande de dépense")
    if expense.status == ExpenseStatus.PAYEE.value:
        raise conflict("Cette dépense est déjà payée.")
    if expense.status != ExpenseStatus.APPROUVEE.value:
        raise refused("La dépense doit d'abord être approuvée.")
    account = get_account(db, data["cash_account_id"])
    if account.currency != expense.currency:
        raise refused("La caisse choisie n'est pas dans la devise de la dépense.")
    category = get_category(db, expense.category_id, direction=TransactionDirection.SORTIE.value)
    ensure_funds(db, account, expense.amount)
    before = serialize(expense)
    transaction = new_transaction(
        db,
        user=user,
        account=account,
        category=category,
        direction=TransactionDirection.SORTIE.value,
        amount=expense.amount,
        description=expense.description,
        operation_date=data["operation_date"] or today(),
        reference=data["reference"],
        department_id=expense.department_id,
    )
    expense.status = ExpenseStatus.PAYEE.value
    expense.paid_by_user_id = user.id
    expense.paid_at = now()
    expense.transaction_id = transaction.id
    audit(db, user=user, action="pay", row=expense, before=before)
    db.commit()
    return expense


def cancel_expense(db: Session, *, user: User, expense_id: uuid.UUID) -> ExpenseRequest:
    expense = _get(db, expense_id)
    if expense.requested_by_user_id != user.id and user.role not in WRITE_ROLES:
        raise forbidden()
    if expense.status not in (ExpenseStatus.SOUMISE.value, ExpenseStatus.APPROUVEE.value):
        raise conflict("Une dépense payée ou refusée ne peut plus être annulée.")
    before = serialize(expense)
    expense.status = ExpenseStatus.ANNULEE.value
    audit(db, user=user, action="cancel", row=expense, before=before)
    db.commit()
    return expense
