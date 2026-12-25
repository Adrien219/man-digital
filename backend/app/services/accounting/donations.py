"""Entrée des dons confirmés dans les caisses.

Règle choisie par le propriétaire (24 déc. 2026) :
- un don Mobile Money confirmé entre seul dans la caisse de son opérateur et de sa devise ;
- un don en espèces attend dans « À encaisser » : le trésorier l'encaisse en un clic, ce qui
  évite de le compter deux fois avec le bordereau du culte.

Un don n'entre jamais dans une caisse avant d'être confirmé (pour le Mobile Money,
uniquement par le webhook signé de l'opérateur, AI_RULES.md règle 2.8).
"""

from __future__ import annotations

import uuid
from datetime import date
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.accounting import AccountingCategory, CashAccount
from app.models.finance import (
    Donation,
    DonationStatus,
    FinancialTransaction,
    PaymentMethod,
    TransactionDirection,
)
from app.models.member import Member
from app.models.user import User
from app.services.accounting.common import (
    READ_ROLES,
    WRITE_ROLES,
    conflict,
    ensure_role,
    get_account,
    is_period_closed,
    local_date,
    new_transaction,
    not_found,
    refused,
    today,
)

MOBILE_MONEY_METHODS = frozenset(
    {
        PaymentMethod.MPESA.value,
        PaymentMethod.ORANGE_MONEY.value,
        PaymentMethod.AIRTEL_MONEY.value,
    }
)
MAX_PENDING = 500


def _cashed_ids() -> Any:
    return select(FinancialTransaction.source_donation_id).where(
        FinancialTransaction.deleted_at.is_(None),
        FinancialTransaction.source_donation_id.is_not(None),
    )


def _is_cashed(db: Session, donation_id: uuid.UUID) -> bool:
    stmt = select(FinancialTransaction.id).where(
        FinancialTransaction.deleted_at.is_(None),
        FinancialTransaction.source_donation_id == donation_id,
    )
    return db.execute(stmt).first() is not None


def suggested_account(db: Session, donation: Donation) -> CashAccount | None:
    """Caisse active du même moyen de paiement et de la même devise (espèces par défaut)."""
    kind = donation.payment_method or PaymentMethod.ESPECES.value
    stmt = (
        select(CashAccount)
        .where(
            CashAccount.deleted_at.is_(None),
            CashAccount.is_active.is_(True),
            CashAccount.kind == kind,
            CashAccount.currency == donation.currency,
        )
        .order_by(CashAccount.created_at)
    )
    return db.execute(stmt).scalars().first()


def _category(db: Session, donation: Donation) -> AccountingCategory:
    category = db.execute(
        select(AccountingCategory).where(AccountingCategory.code == donation.type)
    ).scalar_one_or_none()
    if category is None or not category.is_active:
        category = db.execute(
            select(AccountingCategory).where(AccountingCategory.code == "autre_recette")
        ).scalar_one()
    return category


def _donor_label(db: Session, donation: Donation) -> str:
    if donation.donor_id is not None:
        member = db.get(Member, donation.donor_id)
        if member is not None:
            return f"{member.first_name} {member.last_name}".strip()
    return donation.donor_name or "Anonyme"


def _post(
    db: Session,
    *,
    user: User,
    donation: Donation,
    account: CashAccount,
    operation_date: date | None,
) -> FinancialTransaction:
    if account.currency != donation.currency:
        raise refused(
            f"Ce don est en {donation.currency} : choisissez une caisse en {donation.currency}."
        )
    day = operation_date or local_date(donation.created_at)
    # Mois du don déjà clôturé : le don entre à la date du jour.
    if operation_date is None and is_period_closed(db, day):
        day = today()
    reference = donation.receipt_number or donation.external_ref
    return new_transaction(
        db,
        user=user,
        account=account,
        category=_category(db, donation),
        direction=TransactionDirection.ENTREE.value,
        amount=donation.amount,
        description=f"Don : {_donor_label(db, donation)}",
        operation_date=day,
        reference=reference,
        source_donation_id=donation.id,
    )


def list_pending(db: Session, *, user: User) -> list[dict[str, Any]]:
    """Dons confirmés qui ne sont encore dans aucune caisse, avec la caisse proposée."""
    ensure_role(user, READ_ROLES)
    stmt = (
        select(Donation)
        .where(
            Donation.deleted_at.is_(None),
            Donation.status == DonationStatus.CONFIRME.value,
            Donation.id.not_in(_cashed_ids()),
        )
        .order_by(Donation.created_at.desc())
        .limit(MAX_PENDING)
    )
    items = []
    for donation in db.execute(stmt).scalars():
        account = suggested_account(db, donation)
        items.append(
            {
                "id": donation.id,
                "donor": _donor_label(db, donation),
                "type": donation.type,
                "amount": donation.amount,
                "currency": donation.currency,
                "payment_method": donation.payment_method,
                "receipt_number": donation.receipt_number,
                "date": local_date(donation.created_at),
                "suggested_account_id": account.id if account else None,
                "suggested_account_name": account.name if account else None,
            }
        )
    return items


def cash_donation(
    db: Session,
    *,
    user: User,
    donation_id: uuid.UUID,
    cash_account_id: uuid.UUID | None,
    operation_date: date | None,
) -> FinancialTransaction:
    """Encaisse un don confirmé dans une caisse (celle proposée par défaut)."""
    ensure_role(user, WRITE_ROLES)
    donation = db.get(Donation, donation_id)
    if donation is None or donation.deleted_at is not None:
        raise not_found("Don")
    if donation.status != DonationStatus.CONFIRME.value:
        raise refused("Seul un don confirmé peut entrer dans une caisse.")
    if _is_cashed(db, donation.id):
        raise conflict("Ce don est déjà encaissé.")
    if cash_account_id is not None:
        account = get_account(db, cash_account_id)
    else:
        found = suggested_account(db, donation)
        if found is None:
            raise refused(
                f"Aucune caisse active en {donation.currency} pour ce moyen de paiement : "
                "choisissez une caisse."
            )
        account = found
    row = _post(db, user=user, donation=donation, account=account, operation_date=operation_date)
    db.commit()
    return row


def cash_all_pending(db: Session, *, user: User) -> dict[str, Any]:
    """Encaisse en une fois tous les dons en attente qui ont une caisse proposée."""
    ensure_role(user, WRITE_ROLES)
    cashed = 0
    skipped = 0
    for item in list_pending(db, user=user):
        if item["suggested_account_id"] is None:
            skipped += 1
            continue
        donation = db.get(Donation, item["id"])
        account = db.get(CashAccount, item["suggested_account_id"])
        if donation is None or account is None:
            skipped += 1
            continue
        _post(db, user=user, donation=donation, account=account, operation_date=None)
        cashed += 1
    db.commit()
    return {"cashed": cashed, "skipped": skipped}


def auto_cash_mobile_money(db: Session, *, user: User, donation: Donation) -> bool:
    """Fait entrer un don Mobile Money confirmé dans la caisse de son opérateur.

    À appeler à la confirmation du don (webhook signé de l'opérateur). Ne fait rien pour
    un don en espèces, non confirmé, déjà encaissé ou sans caisse correspondante (il reste
    alors dans « À encaisser »). Ne valide pas la transaction : l'appelant le fait.
    """
    if (
        donation.status != DonationStatus.CONFIRME.value
        or donation.payment_method not in MOBILE_MONEY_METHODS
        or _is_cashed(db, donation.id)
    ):
        return False
    account = suggested_account(db, donation)
    if account is None:
        return False
    _post(db, user=user, donation=donation, account=account, operation_date=None)
    return True
