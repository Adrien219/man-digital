"""Numéros de reçu qui se suivent et attestation annuelle des dons d'un membre."""

from __future__ import annotations

import uuid
from collections import defaultdict
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session

from app.models.accounting import ReceiptSequence
from app.models.finance import Donation, DonationStatus
from app.models.member import Member
from app.models.user import User
from app.services.accounting.common import (
    CENT,
    READ_ROLES,
    ensure_role,
    forbidden,
    local_date,
    not_found,
    today,
)

RECEIPT_PREFIX = "REC"


def next_receipt_number(db: Session, *, year: int | None = None) -> str:
    """Numéro suivant de l'année, sans trou ni doublon même avec des saisies simultanées."""
    year = year or today().year
    number = db.execute(
        insert(ReceiptSequence)
        .values(year=year, last_number=1)
        .on_conflict_do_update(
            index_elements=[ReceiptSequence.year],
            set_={"last_number": ReceiptSequence.last_number + 1},
        )
        .returning(ReceiptSequence.last_number)
    ).scalar_one()
    return f"{RECEIPT_PREFIX}-{year}-{number:06d}"


def list_donors(db: Session, *, user: User, year: int) -> list[dict[str, Any]]:
    """Membres ayant au moins un don confirmé dans l'année : choix de l'attestation."""
    ensure_role(user, READ_ROLES)
    rows = db.execute(
        select(Member, Donation.created_at)
        .join(Donation, Donation.donor_id == Member.id)
        .where(
            Member.deleted_at.is_(None),
            Donation.deleted_at.is_(None),
            Donation.status == DonationStatus.CONFIRME.value,
        )
    ).all()
    donors = {
        member.id: member for member, created_at in rows if local_date(created_at).year == year
    }
    return sorted(
        (
            {"id": m.id, "first_name": m.first_name, "last_name": m.last_name}
            for m in donors.values()
        ),
        key=lambda d: (d["last_name"].lower(), d["first_name"].lower()),
    )


def annual_statement(db: Session, *, user: User, member_id: uuid.UUID, year: int) -> dict[str, Any]:
    """Attestation annuelle : dîmes et dons confirmés d'un membre, par devise et par type."""
    if user.role not in READ_ROLES and user.member_id != member_id:
        raise forbidden()
    member = db.get(Member, member_id)
    if member is None or member.deleted_at is not None:
        raise not_found("Membre")
    rows = list(
        db.execute(
            select(Donation)
            .where(
                Donation.donor_id == member_id,
                Donation.deleted_at.is_(None),
                Donation.status == DonationStatus.CONFIRME.value,
            )
            .order_by(Donation.created_at)
        ).scalars()
    )
    donations = [d for d in rows if local_date(d.created_at).year == year]
    totals: dict[str, dict[str, Decimal]] = defaultdict(lambda: defaultdict(Decimal))
    for donation in donations:
        totals[donation.currency][donation.type] += donation.amount
        totals[donation.currency]["total"] += donation.amount
    return {
        "number": f"ATT-{year}-{str(member.id)[:8].upper()}",
        "year": year,
        "issued_on": today(),
        "member": {
            "id": member.id,
            "first_name": member.first_name,
            "last_name": member.last_name,
        },
        "donations": [
            {
                "date": local_date(d.created_at),
                "type": d.type,
                "amount": d.amount,
                "currency": d.currency,
                "payment_method": d.payment_method,
                "receipt_number": d.receipt_number,
            }
            for d in donations
        ],
        "totals": {
            currency: {kind: amount.quantize(CENT) for kind, amount in by_type.items()}
            for currency, by_type in totals.items()
        },
    }
