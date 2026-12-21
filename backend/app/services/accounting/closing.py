"""Clôture mensuelle : le mois clôturé est figé, ses soldes de caisse sont conservés."""

from __future__ import annotations

from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.accounting import (
    AccountingPeriod,
    CashAccount,
    CountSheetStatus,
    OfferingCountSheet,
)
from app.models.user import User
from app.services.accounting.common import (
    CENT,
    READ_ROLES,
    WRITE_ROLES,
    account_balances,
    audit,
    ensure_role,
    flush_or_conflict,
    month_bounds,
    refused,
    today,
)


def list_periods(db: Session, *, user: User) -> list[AccountingPeriod]:
    ensure_role(user, READ_ROLES)
    stmt = select(AccountingPeriod).order_by(
        AccountingPeriod.year.desc(), AccountingPeriod.month.desc()
    )
    return list(db.execute(stmt).scalars())


def closing_balances(db: Session, *, year: int, month: int) -> list[dict[str, Any]]:
    _, end = month_bounds(year, month)
    movements = account_balances(db, before=end)
    accounts = db.execute(
        select(CashAccount).where(CashAccount.deleted_at.is_(None)).order_by(CashAccount.name)
    ).scalars()
    return [
        {
            "cash_account_id": str(account.id),
            "name": account.name,
            "currency": account.currency,
            "balance": str((account.opening_balance + movements.get(account.id, 0)).quantize(CENT)),
        }
        for account in accounts
    ]


def close_period(
    db: Session, *, user: User, year: int, month: int, notes: str | None
) -> AccountingPeriod:
    ensure_role(user, WRITE_ROLES)
    start, end = month_bounds(year, month)
    if end > today():
        raise refused("Seul un mois terminé peut être clôturé.")
    pending = db.execute(
        select(OfferingCountSheet.service_label).where(
            OfferingCountSheet.deleted_at.is_(None),
            OfferingCountSheet.status != CountSheetStatus.COMPTABILISE.value,
            OfferingCountSheet.service_date >= start,
            OfferingCountSheet.service_date < end,
        )
    ).first()
    if pending:
        raise refused(
            f"Le bordereau « {pending[0]} » n'est pas comptabilisé : terminez-le avant la clôture."
        )
    period = AccountingPeriod(
        year=year,
        month=month,
        closed_by_user_id=user.id,
        closing_balances=closing_balances(db, year=year, month=month),
        notes=notes,
    )
    flush_or_conflict(db, period, "Ce mois est déjà clôturé.")
    audit(db, user=user, action="close", row=period, before=None)
    db.commit()
    return period
