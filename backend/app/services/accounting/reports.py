"""Rapport mensuel pour le conseil : recettes, dépenses, soldes par caisse, mois précédent."""

from __future__ import annotations

import uuid
from collections import defaultdict
from datetime import timedelta
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.accounting import (
    AccountingCategory,
    CashAccount,
    CountSheetStatus,
    ExpenseRequest,
    ExpenseStatus,
    OfferingCountSheet,
)
from app.models.finance import (
    Currency,
    Donation,
    DonationStatus,
    FinancialTransaction,
    TransactionDirection,
)
from app.models.user import User
from app.services.accounting.common import (
    CENT,
    READ_ROLES,
    account_balances,
    ensure_role,
    is_period_closed,
    month_bounds,
    previous_month,
)
from app.services.accounting.ledger import convert, rate_for

ZERO = Decimal("0")
ENTREE = TransactionDirection.ENTREE.value


def _money(value: Decimal) -> str:
    return str(value.quantize(CENT))


def _category_totals(
    db: Session, *, year: int, month: int
) -> dict[str, dict[str, dict[tuple[str, str], Decimal]]]:
    """{devise: {direction: {(clé, libellé): montant net}}}, transferts exclus.

    Une contre-écriture porte la rubrique de l'opération annulée avec le sens inverse :
    elle vient en déduction de cette rubrique.
    """
    start, end = month_bounds(year, month)
    categories = {c.id: c for c in db.execute(select(AccountingCategory)).scalars()}
    rows = db.execute(
        select(FinancialTransaction).where(
            FinancialTransaction.deleted_at.is_(None),
            FinancialTransaction.transfer_group_id.is_(None),
            FinancialTransaction.operation_date >= start,
            FinancialTransaction.operation_date < end,
        )
    ).scalars()
    totals: dict[str, dict[str, dict[tuple[str, str], Decimal]]] = defaultdict(
        lambda: defaultdict(lambda: defaultdict(Decimal))
    )
    for row in rows:
        category = categories.get(row.category_id) if row.category_id else None
        if category is not None:
            key, label, direction = str(category.id), category.label, category.direction
        else:
            key, label = f"libre:{row.category.lower()}", f"{row.category} (non classée)"
            direction = (
                row.direction if row.reverses_transaction_id is None else _opposite(row.direction)
            )
        sign = 1 if row.direction == direction else -1
        totals[row.currency][direction][(key, label)] += sign * row.amount
    return totals


def _opposite(direction: str) -> str:
    return TransactionDirection.SORTIE.value if direction == ENTREE else ENTREE


def _lines(
    current: dict[tuple[str, str], Decimal], previous: dict[tuple[str, str], Decimal]
) -> list[dict[str, Any]]:
    keys = sorted(set(current) | set(previous), key=lambda k: k[1].lower())
    return [
        {
            "key": key,
            "label": label,
            "amount": _money(current.get((key, label), ZERO)),
            "previous": _money(previous.get((key, label), ZERO)),
            "variation": _money(current.get((key, label), ZERO) - previous.get((key, label), ZERO)),
        }
        for key, label in keys
    ]


def _accounts(db: Session, *, year: int, month: int) -> list[dict[str, Any]]:
    start, end = month_bounds(year, month)
    before = account_balances(db, before=start)
    until = account_balances(db, before=end)
    flows: dict[tuple[uuid.UUID, str], Decimal] = defaultdict(Decimal)
    rows = db.execute(
        select(FinancialTransaction).where(
            FinancialTransaction.deleted_at.is_(None),
            FinancialTransaction.cash_account_id.is_not(None),
            FinancialTransaction.operation_date >= start,
            FinancialTransaction.operation_date < end,
        )
    ).scalars()
    for row in rows:
        flows[(row.cash_account_id, row.direction)] += row.amount
    accounts = db.execute(
        select(CashAccount)
        .where(CashAccount.deleted_at.is_(None))
        .order_by(CashAccount.kind, CashAccount.currency, CashAccount.name)
    ).scalars()
    result = []
    for account in accounts:
        opening = account.opening_balance + before.get(account.id, ZERO)
        closing = account.opening_balance + until.get(account.id, ZERO)
        entries = flows[(account.id, ENTREE)]
        exits = flows[(account.id, TransactionDirection.SORTIE.value)]
        if not account.is_active and not (opening or closing or entries or exits):
            continue
        result.append(
            {
                "id": str(account.id),
                "name": account.name,
                "kind": account.kind,
                "currency": account.currency,
                "opening": _money(opening),
                "entries": _money(entries),
                "exits": _money(exits),
                "closing": _money(closing),
            }
        )
    return result


def monthly_report(db: Session, *, user: User, year: int, month: int) -> dict[str, Any]:
    ensure_role(user, READ_ROLES)
    start, end = month_bounds(year, month)
    prev_year, prev_month = previous_month(year, month)
    current = _category_totals(db, year=year, month=month)
    previous = _category_totals(db, year=prev_year, month=prev_month)

    currencies: dict[str, Any] = {}
    for currency in (Currency.USD.value, Currency.CDF.value):
        cur, prev = current[currency], previous[currency]
        income, prev_income = sum(cur[ENTREE].values(), ZERO), sum(prev[ENTREE].values(), ZERO)
        spend = sum(cur[TransactionDirection.SORTIE.value].values(), ZERO)
        prev_spend = sum(prev[TransactionDirection.SORTIE.value].values(), ZERO)
        currencies[currency] = {
            "income": _lines(cur[ENTREE], prev[ENTREE]),
            "expenses": _lines(
                cur[TransactionDirection.SORTIE.value], prev[TransactionDirection.SORTIE.value]
            ),
            "total_income": _money(income),
            "total_expenses": _money(spend),
            "result": _money(income - spend),
            "previous_total_income": _money(prev_income),
            "previous_total_expenses": _money(prev_spend),
            "previous_result": _money(prev_income - prev_spend),
        }

    accounts = _accounts(db, year=year, month=month)
    rate = rate_for(db, end - timedelta(days=1))
    consolidated = None
    if rate is not None:

        def usd(currency: str, value: str) -> Decimal:
            return convert(
                Decimal(value),
                source=currency,
                target=Currency.USD.value,
                cdf_per_usd=rate.cdf_per_usd,
            )

        consolidated = {
            key: _money(sum((usd(c, currencies[c][key]) for c in currencies), ZERO))
            for key in ("total_income", "total_expenses", "result")
        }
        consolidated["cash"] = _money(
            sum((usd(a["currency"], a["closing"]) for a in accounts), ZERO)
        )

    sheets = list(
        db.execute(
            select(OfferingCountSheet).where(
                OfferingCountSheet.deleted_at.is_(None),
                OfferingCountSheet.service_date >= start,
                OfferingCountSheet.service_date < end,
            )
        ).scalars()
    )
    pending = list(
        db.execute(
            select(ExpenseRequest).where(
                ExpenseRequest.deleted_at.is_(None),
                ExpenseRequest.status.in_(
                    [ExpenseStatus.SOUMISE.value, ExpenseStatus.APPROUVEE.value]
                ),
            )
        ).scalars()
    )
    pending_totals: dict[str, Decimal] = defaultdict(Decimal)
    for expense in pending:
        pending_totals[expense.currency] += expense.amount
    uncashed = _uncashed_donations(db)

    return {
        "year": year,
        "month": month,
        "is_closed": is_period_closed(db, start),
        "exchange_rate": (
            {"rate_date": rate.rate_date, "cdf_per_usd": str(rate.cdf_per_usd)} if rate else None
        ),
        "currencies": currencies,
        "accounts": accounts,
        "consolidated_usd": consolidated,
        "count_sheets": {
            "count": len(sheets),
            "not_posted": sum(1 for s in sheets if s.status != CountSheetStatus.COMPTABILISE.value),
            "discrepancies": [
                {
                    "id": str(s.id),
                    "service_label": s.service_label,
                    "service_date": s.service_date,
                    "currency": s.currency,
                    "first_count": _money(s.first_count_total),
                    "second_count": _money(s.second_count_total),
                    "difference": _money(s.second_count_total - s.first_count_total),
                    "comment": s.discrepancy_comment,
                }
                for s in sheets
                if s.second_count_total is not None and s.second_count_total != s.first_count_total
            ],
        },
        "pending_expenses": {
            "count": len(pending),
            "totals": {c: _money(v) for c, v in pending_totals.items()},
        },
        "uncashed_donations": {c: _money(v) for c, v in uncashed.items()},
        "unassigned_operations": _unassigned_count(db, year=year, month=month),
    }


def _uncashed_donations(db: Session) -> dict[str, Decimal]:
    """Dons confirmés qui ne sont encore entrés dans aucune caisse."""
    cashed = select(FinancialTransaction.source_donation_id).where(
        FinancialTransaction.deleted_at.is_(None),
        FinancialTransaction.source_donation_id.is_not(None),
    )
    rows = db.execute(
        select(Donation.currency, Donation.amount).where(
            Donation.deleted_at.is_(None),
            Donation.status == DonationStatus.CONFIRME.value,
            Donation.id.not_in(cashed),
        )
    )
    totals: dict[str, Decimal] = defaultdict(Decimal)
    for currency, amount in rows:
        totals[currency] += amount
    return totals


def _unassigned_count(db: Session, *, year: int, month: int) -> int:
    start, end = month_bounds(year, month)
    rows = db.execute(
        select(FinancialTransaction.id).where(
            FinancialTransaction.deleted_at.is_(None),
            FinancialTransaction.cash_account_id.is_(None),
            FinancialTransaction.operation_date >= start,
            FinancialTransaction.operation_date < end,
        )
    )
    return len(rows.all())
