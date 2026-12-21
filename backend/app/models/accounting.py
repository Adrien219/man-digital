"""Comptabilité de l'église : caisses, catégories, bordereaux, dépenses, clôtures, change.

Les opérations elles-mêmes restent dans `financial_transactions` (models/finance.py).
"""

import uuid
from datetime import date, datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    String,
    Text,
    UniqueConstraint,
    Uuid,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, SoftDeleteMixin, TimestampMixin, UUIDPrimaryKeyMixin, in_list_check
from app.models.finance import Currency, TransactionDirection


class CashAccountKind(StrEnum):
    ESPECES = "especes"
    MPESA = "mpesa"
    ORANGE_MONEY = "orange_money"
    AIRTEL_MONEY = "airtel_money"
    BANQUE = "banque"


class CountSheetStatus(StrEnum):
    # Compteur 1 a saisi le billetage ; en attente du second comptage.
    EN_ATTENTE = "en_attente_second_comptage"
    CONCORDANT = "concordant"
    ECART = "ecart"
    COMPTABILISE = "comptabilise"


class ExpenseStatus(StrEnum):
    SOUMISE = "soumise"
    APPROUVEE = "approuvee"
    REJETEE = "rejetee"
    PAYEE = "payee"
    ANNULEE = "annulee"


class AttachmentTarget(StrEnum):
    OPERATION = "operation"
    DEPENSE = "depense"
    BORDEREAU = "bordereau"
    RELEVE = "releve"


class CashAccount(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    """Caisse ou compte : chaque caisse a une seule devise et son propre solde."""

    __tablename__ = "cash_accounts"
    __table_args__ = (
        CheckConstraint(in_list_check("kind", CashAccountKind), name="kind_valid"),
        CheckConstraint(in_list_check("currency", Currency), name="currency_valid"),
        Index(
            "uq_cash_accounts_name_active",
            text("lower(name)"),
            unique=True,
            postgresql_where=text("deleted_at IS NULL"),
        ),
    )

    name: Mapped[str] = mapped_column(String(100))
    kind: Mapped[str] = mapped_column(String(20))
    currency: Mapped[str] = mapped_column(String(3))
    opening_balance: Mapped[Decimal] = mapped_column(Numeric(14, 2), default=Decimal("0"))
    is_active: Mapped[bool] = mapped_column(Boolean, server_default=text("true"), default=True)


class AccountingCategory(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    """Rubrique fixe de recette ou de dépense (plan de comptes simplifié de l'église).

    Les rubriques système (transferts, change, frais, écarts) ne se désactivent pas.
    """

    __tablename__ = "accounting_categories"
    __table_args__ = (
        CheckConstraint(in_list_check("direction", TransactionDirection), name="direction_valid"),
        UniqueConstraint("code", name="uq_accounting_categories_code"),
    )

    code: Mapped[str] = mapped_column(String(50))
    label: Mapped[str] = mapped_column(String(100))
    direction: Mapped[str] = mapped_column(String(10))
    is_system: Mapped[bool] = mapped_column(Boolean, server_default=text("false"), default=False)
    is_active: Mapped[bool] = mapped_column(Boolean, server_default=text("true"), default=True)
    sort_order: Mapped[int] = mapped_column(Integer, server_default=text("100"), default=100)


class OfferingCountSheet(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    """Bordereau de comptage des offrandes d'un culte, compté par deux personnes."""

    __tablename__ = "offering_count_sheets"
    __table_args__ = (
        CheckConstraint(in_list_check("currency", Currency), name="currency_valid"),
        CheckConstraint(in_list_check("status", CountSheetStatus), name="status_valid"),
        CheckConstraint(
            "second_counter_user_id IS NULL OR second_counter_user_id <> first_counter_user_id",
            name="counters_distinct",
        ),
        Index("ix_offering_count_sheets_service_date", "service_date"),
    )

    service_date: Mapped[date] = mapped_column(Date)
    # Libellé du culte (ex. « Culte dominical LUMIÈRE 12 ») en attendant la table `services`.
    service_label: Mapped[str] = mapped_column(String(150))
    currency: Mapped[str] = mapped_column(String(3))
    cash_account_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("cash_accounts.id"))
    # Billetage du premier compteur : {"valeur faciale": nombre de billets}.
    denominations: Mapped[dict[str, Any]] = mapped_column(JSONB)
    # Ventilation par rubrique : [{"category_id": ..., "amount": "..."}].
    lines: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)
    first_counter_user_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("users.id"))
    first_count_total: Mapped[Decimal] = mapped_column(Numeric(14, 2))
    second_counter_user_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("users.id"), default=None
    )
    second_count_total: Mapped[Decimal | None] = mapped_column(Numeric(14, 2), default=None)
    second_counted_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), default=None
    )
    status: Mapped[str] = mapped_column(String(30), default=CountSheetStatus.EN_ATTENTE.value)
    discrepancy_comment: Mapped[str | None] = mapped_column(Text, default=None)
    posted_by_user_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("users.id"), default=None
    )
    posted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), default=None)
    notes: Mapped[str | None] = mapped_column(Text, default=None)


class ExpenseRequest(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    """Demande de dépense : demandeur → approbation du pasteur → paiement par le trésorier."""

    __tablename__ = "expense_requests"
    __table_args__ = (
        CheckConstraint("amount > 0", name="amount_positive"),
        CheckConstraint(in_list_check("currency", Currency), name="currency_valid"),
        CheckConstraint(in_list_check("status", ExpenseStatus), name="status_valid"),
        Index("ix_expense_requests_status", "status"),
    )

    requested_by_user_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("users.id"))
    department_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("groups.id"), default=None
    )
    category_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("accounting_categories.id"))
    amount: Mapped[Decimal] = mapped_column(Numeric(14, 2))
    currency: Mapped[str] = mapped_column(String(3))
    description: Mapped[str] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(20), default=ExpenseStatus.SOUMISE.value)
    decided_by_user_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("users.id"), default=None
    )
    decided_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), default=None)
    decision_comment: Mapped[str | None] = mapped_column(Text, default=None)
    paid_by_user_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("users.id"), default=None
    )
    paid_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), default=None)
    transaction_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("financial_transactions.id"), default=None
    )


class Attachment(UUIDPrimaryKeyMixin, Base):
    """Justificatif (photo ou PDF) : en ajout seul, jamais supprimé."""

    __tablename__ = "attachments"
    __table_args__ = (
        CheckConstraint(in_list_check("target_type", AttachmentTarget), name="target_type_valid"),
        CheckConstraint("size_bytes > 0", name="size_positive"),
        Index("ix_attachments_target", "target_type", "target_id"),
    )

    target_type: Mapped[str] = mapped_column(String(20))
    target_id: Mapped[uuid.UUID] = mapped_column(Uuid)
    filename: Mapped[str] = mapped_column(String(200))
    content_type: Mapped[str] = mapped_column(String(100))
    size_bytes: Mapped[int] = mapped_column(Integer)
    sha256: Mapped[str] = mapped_column(String(64))
    storage_name: Mapped[str] = mapped_column(String(100), unique=True)
    uploaded_by_user_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("users.id"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class AccountingPeriod(UUIDPrimaryKeyMixin, Base):
    """Mois clôturé : ses opérations ne se modifient plus, on corrige par contre-écriture."""

    __tablename__ = "accounting_periods"
    __table_args__ = (
        CheckConstraint("month BETWEEN 1 AND 12", name="month_valid"),
        UniqueConstraint("year", "month", name="uq_accounting_periods_year_month"),
    )

    year: Mapped[int] = mapped_column(Integer)
    month: Mapped[int] = mapped_column(Integer)
    closed_by_user_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("users.id"))
    closed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    # Soldes de clôture par caisse, figés au moment de la clôture.
    closing_balances: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)
    notes: Mapped[str | None] = mapped_column(Text, default=None)


class ExchangeRate(UUIDPrimaryKeyMixin, Base):
    """Taux du jour : nombre de francs congolais pour 1 dollar."""

    __tablename__ = "exchange_rates"
    __table_args__ = (
        CheckConstraint("cdf_per_usd > 0", name="rate_positive"),
        UniqueConstraint("rate_date", name="uq_exchange_rates_rate_date"),
    )

    rate_date: Mapped[date] = mapped_column(Date)
    cdf_per_usd: Mapped[Decimal] = mapped_column(Numeric(14, 4))
    source: Mapped[str | None] = mapped_column(String(100), default=None)
    recorded_by_user_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("users.id"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class ReceiptSequence(Base):
    """Compteur de reçus par année : numéros qui se suivent, sans trou ni doublon."""

    __tablename__ = "receipt_sequences"

    year: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=False)
    last_number: Mapped[int] = mapped_column(Integer, default=0)


class MobileMoneyStatement(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    """Relevé d'opérateur saisi par le trésorier, rapproché avec les dons de l'app.

    Le rapprochement ne confirme jamais un don : seul le webhook signé le fait.
    """

    __tablename__ = "mobile_money_statements"
    __table_args__ = (CheckConstraint("period_end >= period_start", name="period_valid"),)

    cash_account_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("cash_accounts.id"))
    period_start: Mapped[date] = mapped_column(Date)
    period_end: Mapped[date] = mapped_column(Date)
    # [{"external_ref": ..., "date": ..., "amount": "...", "fee": "..."}]
    lines: Mapped[list[dict[str, Any]]] = mapped_column(JSONB)
    recorded_by_user_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("users.id"))
    fees_transaction_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("financial_transactions.id"), default=None
    )
    notes: Mapped[str | None] = mapped_column(Text, default=None)
