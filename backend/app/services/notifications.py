"""Notifications de travail : ce qui attend l'utilisateur, calculé depuis les données.

Aucune table dédiée : chaque élément a une clé stable (objet + état), l'app retient
celles déjà montrées et n'annonce que les nouvelles.
"""

from __future__ import annotations

from datetime import timedelta
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.accounting import (
    CountSheetStatus,
    ExpenseRequest,
    ExpenseStatus,
    OfferingCountSheet,
)
from app.models.user import User
from app.schemas.notifications import TodoKind
from app.services.accounting.common import (
    COUNTER_ROLES,
    EXPENSE_APPROVER_ROLES,
    EXPENSE_PAYER_ROLES,
    now,
)

MAX_ITEMS = 50
# Décisions sur ses propres demandes : annoncées pendant ce délai.
DECISION_WINDOW = timedelta(days=30)

_DECIDED: dict[str, TodoKind] = {
    ExpenseStatus.APPROUVEE.value: TodoKind.DEPENSE_APPROUVEE,
    ExpenseStatus.REJETEE.value: TodoKind.DEPENSE_REJETEE,
    ExpenseStatus.PAYEE.value: TodoKind.DEPENSE_PAYEE,
}


def _expense_item(expense: ExpenseRequest, kind: TodoKind) -> dict[str, Any]:
    at = expense.paid_at or expense.decided_at or expense.created_at
    return {
        "key": f"depense:{expense.id}:{expense.status}",
        "kind": kind,
        "target": "depense",
        "target_id": str(expense.id),
        "label": expense.description,
        "amount": expense.amount,
        "currency": expense.currency,
        "at": at,
    }


def _expenses(db: Session, status: str) -> list[ExpenseRequest]:
    stmt = (
        select(ExpenseRequest)
        .where(ExpenseRequest.deleted_at.is_(None), ExpenseRequest.status == status)
        .order_by(ExpenseRequest.created_at.desc())
        .limit(MAX_ITEMS)
    )
    return list(db.execute(stmt).scalars())


def todo_items(db: Session, *, user: User) -> list[dict[str, Any]]:
    """Ce qui attend `user` selon son rôle, plus les décisions sur ses demandes."""
    items: list[dict[str, Any]] = []
    if user.role in EXPENSE_APPROVER_ROLES:
        for expense in _expenses(db, ExpenseStatus.SOUMISE.value):
            if expense.requested_by_user_id != user.id:
                items.append(_expense_item(expense, TodoKind.DEPENSE_A_APPROUVER))
    if user.role in EXPENSE_PAYER_ROLES:
        for expense in _expenses(db, ExpenseStatus.APPROUVEE.value):
            items.append(_expense_item(expense, TodoKind.DEPENSE_A_PAYER))
    if user.role in COUNTER_ROLES:
        stmt = (
            select(OfferingCountSheet)
            .where(
                OfferingCountSheet.deleted_at.is_(None),
                OfferingCountSheet.status == CountSheetStatus.EN_ATTENTE.value,
                OfferingCountSheet.first_counter_user_id != user.id,
            )
            .order_by(OfferingCountSheet.created_at.desc())
            .limit(MAX_ITEMS)
        )
        for sheet in db.execute(stmt).scalars():
            items.append(
                {
                    "key": f"bordereau:{sheet.id}:{sheet.status}",
                    "kind": TodoKind.BORDEREAU_A_RECOMPTER,
                    "target": "bordereau",
                    "target_id": str(sheet.id),
                    "label": sheet.service_label,
                    "amount": sheet.first_count_total,
                    "currency": sheet.currency,
                    "at": sheet.created_at,
                }
            )
    stmt = (
        select(ExpenseRequest)
        .where(
            ExpenseRequest.deleted_at.is_(None),
            ExpenseRequest.requested_by_user_id == user.id,
            ExpenseRequest.status.in_(list(_DECIDED)),
            ExpenseRequest.decided_at >= now() - DECISION_WINDOW,
        )
        .order_by(ExpenseRequest.decided_at.desc())
        .limit(MAX_ITEMS)
    )
    for expense in db.execute(stmt).scalars():
        items.append(_expense_item(expense, _DECIDED[expense.status]))
    items.sort(key=lambda item: item["at"], reverse=True)
    return items[:MAX_ITEMS]
