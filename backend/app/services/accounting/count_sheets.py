"""Bordereau de comptage des offrandes : deux compteurs, écart signalé, puis comptabilisation."""

from __future__ import annotations

import uuid
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.accounting import CountSheetStatus, OfferingCountSheet
from app.models.finance import Currency, TransactionDirection
from app.models.user import User
from app.services.accounting.common import (
    CENT,
    COUNTER_ROLES,
    WRITE_ROLES,
    audit,
    conflict,
    ensure_period_open,
    ensure_role,
    get_account,
    get_category,
    new_transaction,
    not_found,
    now,
    refused,
    serialize,
)

# Coupures en circulation acceptées sur le bordereau.
DENOMINATIONS: dict[str, tuple[Decimal, ...]] = {
    Currency.USD.value: tuple(Decimal(v) for v in ("1", "2", "5", "10", "20", "50", "100")),
    Currency.CDF.value: tuple(
        Decimal(v) for v in ("50", "100", "200", "500", "1000", "5000", "10000", "20000")
    ),
}


def count_total(currency: str, denominations: dict[str, int]) -> Decimal:
    """Total du billetage ; refuse une coupure inconnue ou un nombre négatif."""
    allowed = DENOMINATIONS[currency]
    total = Decimal("0")
    for face, quantity in denominations.items():
        try:
            value = Decimal(face)
        except ArithmeticError as exc:
            raise refused(f"Coupure invalide : {face}.") from exc
        if value not in allowed:
            raise refused(f"Coupure de {face} {currency} non reconnue.")
        if quantity < 0:
            raise refused("Le nombre de billets ne peut pas être négatif.")
        total += value * quantity
    if total <= 0:
        raise refused("Le billetage est vide.")
    return total.quantize(CENT)


def to_response(sheet: OfferingCountSheet, viewer: User) -> dict[str, Any]:
    data = serialize(sheet)
    if (
        sheet.status == CountSheetStatus.EN_ATTENTE.value
        and viewer.id != sheet.first_counter_user_id
    ):
        # Second comptage à l'aveugle : le premier résultat reste masqué jusque-là.
        data.update(first_count_total=None, denominations={}, lines=[])
    data["discrepancy"] = (
        None
        if sheet.second_count_total is None
        else (sheet.second_count_total - sheet.first_count_total).quantize(CENT)
    )
    return data


def _get(db: Session, sheet_id: uuid.UUID) -> OfferingCountSheet:
    sheet = db.get(OfferingCountSheet, sheet_id)
    if sheet is None or sheet.deleted_at is not None:
        raise not_found("Bordereau")
    return sheet


def list_sheets(db: Session, *, user: User, limit: int) -> list[dict[str, Any]]:
    ensure_role(user, COUNTER_ROLES)
    rows = db.execute(
        select(OfferingCountSheet)
        .where(OfferingCountSheet.deleted_at.is_(None))
        .order_by(OfferingCountSheet.service_date.desc(), OfferingCountSheet.created_at.desc())
        .limit(limit)
    ).scalars()
    return [to_response(row, user) for row in rows]


def get_sheet(db: Session, *, user: User, sheet_id: uuid.UUID) -> dict[str, Any]:
    ensure_role(user, COUNTER_ROLES)
    return to_response(_get(db, sheet_id), user)


def create_sheet(db: Session, *, user: User, data: dict[str, Any]) -> dict[str, Any]:
    ensure_role(user, COUNTER_ROLES)
    if data["id"] is not None:
        existing = db.get(OfferingCountSheet, data["id"])
        if existing is not None:
            if existing.first_counter_user_id != user.id:
                raise conflict("Cet identifiant de bordereau est déjà utilisé.")
            return to_response(existing, user)
    currency = data["currency"]
    account = get_account(db, data["cash_account_id"])
    if account.currency != currency:
        raise refused("La caisse choisie n'est pas dans la devise du bordereau.")
    ensure_period_open(db, data["service_date"])
    total = count_total(currency, data["denominations"])
    lines = data["lines"]
    for line in lines:
        get_category(db, line["category_id"], direction=TransactionDirection.ENTREE.value)
    lines_total = sum((line["amount"] for line in lines), Decimal("0")).quantize(CENT)
    if lines_total != total:
        raise refused(
            f"La ventilation ({lines_total} {currency}) ne correspond pas au billetage "
            f"({total} {currency})."
        )
    sheet = OfferingCountSheet(
        id=data["id"] or uuid.uuid4(),
        service_date=data["service_date"],
        service_label=data["service_label"],
        currency=currency,
        cash_account_id=account.id,
        denominations={face: qty for face, qty in data["denominations"].items() if qty},
        lines=[
            {"category_id": str(ln["category_id"]), "amount": str(ln["amount"])} for ln in lines
        ],
        first_counter_user_id=user.id,
        first_count_total=total,
        notes=data["notes"],
        status=CountSheetStatus.EN_ATTENTE.value,
    )
    db.add(sheet)
    audit(db, user=user, action="create", row=sheet, before=None)
    db.commit()
    return to_response(sheet, user)


def second_count(
    db: Session, *, user: User, sheet_id: uuid.UUID, denominations: dict[str, int]
) -> dict[str, Any]:
    """Comptage indépendant par une seconde personne ; l'écart est calculé et signalé."""
    ensure_role(user, COUNTER_ROLES)
    sheet = _get(db, sheet_id)
    if sheet.status == CountSheetStatus.COMPTABILISE.value:
        raise refused("Ce bordereau est déjà comptabilisé.")
    if sheet.first_counter_user_id == user.id:
        raise refused("Le second comptage doit être fait par une autre personne.")
    if sheet.second_counter_user_id not in (None, user.id):
        raise refused("Le second comptage a déjà été fait par une autre personne.")
    before = serialize(sheet)
    total = count_total(sheet.currency, denominations)
    sheet.second_counter_user_id = user.id
    sheet.second_count_total = total
    sheet.second_counted_at = now()
    sheet.status = (
        CountSheetStatus.CONCORDANT.value
        if total == sheet.first_count_total
        else CountSheetStatus.ECART.value
    )
    audit(db, user=user, action="second_count", row=sheet, before=before)
    db.commit()
    return to_response(sheet, user)


def post_sheet(
    db: Session, *, user: User, sheet_id: uuid.UUID, discrepancy_comment: str | None
) -> dict[str, Any]:
    """Enregistre en recettes la ventilation du bordereau, dans la caisse choisie."""
    ensure_role(user, WRITE_ROLES)
    sheet = _get(db, sheet_id)
    if sheet.status == CountSheetStatus.COMPTABILISE.value:
        raise conflict("Ce bordereau est déjà comptabilisé.")
    if sheet.status == CountSheetStatus.EN_ATTENTE.value:
        raise refused("Le second comptage n'est pas encore fait.")
    comment = (discrepancy_comment or "").strip()
    if sheet.status == CountSheetStatus.ECART.value and len(comment) < 3:
        raise refused("Expliquez l'écart entre les deux comptages avant de comptabiliser.")
    account = get_account(db, sheet.cash_account_id)
    before = serialize(sheet)
    for line in sheet.lines:
        category = get_category(
            db, uuid.UUID(line["category_id"]), direction=TransactionDirection.ENTREE.value
        )
        new_transaction(
            db,
            user=user,
            account=account,
            category=category,
            direction=TransactionDirection.ENTREE.value,
            amount=Decimal(line["amount"]),
            description=f"Bordereau {sheet.service_label} du {sheet.service_date:%d/%m/%Y}",
            operation_date=sheet.service_date,
            count_sheet_id=sheet.id,
        )
    sheet.status = CountSheetStatus.COMPTABILISE.value
    sheet.discrepancy_comment = comment or None
    sheet.posted_by_user_id = user.id
    sheet.posted_at = now()
    audit(db, user=user, action="post", row=sheet, before=before)
    db.commit()
    return to_response(sheet, user)
