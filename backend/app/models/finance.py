import uuid
from datetime import date
from decimal import Decimal
from enum import StrEnum

from sqlalchemy import (
    CheckConstraint,
    Date,
    ForeignKey,
    Index,
    Numeric,
    String,
    Text,
    Uuid,
    func,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, SoftDeleteMixin, TimestampMixin, UUIDPrimaryKeyMixin, in_list_check


class Currency(StrEnum):
    USD = "USD"
    CDF = "CDF"


class DonationType(StrEnum):
    DIME = "dime"
    OFFRANDE = "offrande"
    DON_SPECIAL = "don_special"
    PROJET = "projet"


class DonationStatus(StrEnum):
    INITIE = "initie"
    CONFIRME = "confirme"
    ECHOUE = "echoue"


class PaymentMethod(StrEnum):
    MPESA = "mpesa"
    ORANGE_MONEY = "orange_money"
    AIRTEL_MONEY = "airtel_money"
    ESPECES = "especes"


class TransactionDirection(StrEnum):
    ENTREE = "entree"
    SORTIE = "sortie"


class Donation(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    __tablename__ = "donations"
    __table_args__ = (
        CheckConstraint("amount > 0", name="amount_positive"),
        CheckConstraint(in_list_check("currency", Currency), name="currency_valid"),
        CheckConstraint(in_list_check("type", DonationType), name="type_valid"),
        CheckConstraint(in_list_check("status", DonationStatus), name="status_valid"),
        CheckConstraint(
            in_list_check("payment_method", PaymentMethod), name="payment_method_valid"
        ),
        Index("ix_donations_donor_id", "donor_id"),
    )

    # NULL pour un don anonyme.
    donor_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("members.id"), default=None
    )
    donor_name: Mapped[str | None] = mapped_column(String(200), default=None)
    amount: Mapped[Decimal] = mapped_column(Numeric(14, 2))
    currency: Mapped[str] = mapped_column(String(3))
    type: Mapped[str] = mapped_column(String(20))
    status: Mapped[str] = mapped_column(String(20), default=DonationStatus.INITIE.value)
    # NULL tant que le moyen de paiement n'est pas choisi.
    payment_method: Mapped[str | None] = mapped_column(String(20), default=None)
    external_ref: Mapped[str | None] = mapped_column(String(100), default=None)
    receipt_number: Mapped[str | None] = mapped_column(String(50), unique=True, default=None)
    notes: Mapped[str | None] = mapped_column(Text, default=None)


class FinancialTransaction(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    __tablename__ = "financial_transactions"
    __table_args__ = (
        CheckConstraint("amount > 0", name="amount_positive"),
        CheckConstraint(in_list_check("currency", Currency), name="currency_valid"),
        CheckConstraint(in_list_check("direction", TransactionDirection), name="direction_valid"),
        CheckConstraint(
            "source_donation_id IS NULL OR direction = 'entree'", name="source_donation_entree"
        ),
        # Un don ne peut être encaissé qu'une seule fois.
        Index(
            "uq_financial_transactions_source_donation_active",
            "source_donation_id",
            unique=True,
            postgresql_where=text("deleted_at IS NULL AND source_donation_id IS NOT NULL"),
        ),
        # Une opération n'est annulée qu'une fois par contre-écriture.
        Index(
            "uq_financial_transactions_reverses_active",
            "reverses_transaction_id",
            unique=True,
            postgresql_where=text("deleted_at IS NULL AND reverses_transaction_id IS NOT NULL"),
        ),
        Index("ix_financial_transactions_operation_date", "operation_date"),
        Index("ix_financial_transactions_cash_account_id", "cash_account_id"),
        CheckConstraint(
            "exchange_rate IS NULL OR exchange_rate > 0", name="exchange_rate_positive"
        ),
    )

    direction: Mapped[str] = mapped_column(String(10))
    category: Mapped[str] = mapped_column(String(100))
    amount: Mapped[Decimal] = mapped_column(Numeric(14, 2))
    currency: Mapped[str] = mapped_column(String(3))
    description: Mapped[str] = mapped_column(Text)
    reference: Mapped[str | None] = mapped_column(String(100), default=None)
    source_donation_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("donations.id"), default=None
    )
    department_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("groups.id"), default=None
    )
    project_label: Mapped[str | None] = mapped_column(String(150), default=None)
    recorded_by_user_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("users.id"))
    # Comptabilité : NULL pour les opérations saisies avant les caisses et les rubriques.
    cash_account_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("cash_accounts.id"), default=None
    )
    category_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("accounting_categories.id"), default=None
    )
    # Date comptable : elle décide du mois auquel l'opération appartient.
    operation_date: Mapped[date] = mapped_column(Date, server_default=func.current_date())
    # Contre-écriture : opération inverse qui annule une opération d'un mois clôturé.
    reverses_transaction_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("financial_transactions.id"), default=None
    )
    # Les deux jambes d'un transfert ou d'un change partagent ce groupe.
    transfer_group_id: Mapped[uuid.UUID | None] = mapped_column(Uuid, default=None)
    exchange_rate: Mapped[Decimal | None] = mapped_column(Numeric(14, 4), default=None)
    count_sheet_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("offering_count_sheets.id"), default=None
    )
