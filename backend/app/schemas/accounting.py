import uuid
from datetime import date, datetime
from decimal import Decimal
from typing import Any

from pydantic import BaseModel, ConfigDict, Field

from app.models.accounting import AttachmentTarget, CashAccountKind
from app.models.finance import Currency, TransactionDirection

Amount = Decimal


class _In(BaseModel):
    model_config = ConfigDict(use_enum_values=True, str_strip_whitespace=True, extra="forbid")


class _Out(BaseModel):
    model_config = ConfigDict(from_attributes=True)


# --- Caisses -------------------------------------------------------------------------


class CashAccountCreate(_In):
    name: str = Field(min_length=1, max_length=100)
    kind: CashAccountKind
    currency: Currency
    opening_balance: Amount = Field(default=Decimal("0"), ge=0, max_digits=14, decimal_places=2)


class CashAccountUpdate(_In):
    name: str | None = Field(default=None, min_length=1, max_length=100)
    is_active: bool | None = None


class CashAccountChoice(_Out):
    id: uuid.UUID
    name: str
    kind: str
    currency: str
    is_active: bool


class CashAccountResponse(_Out):
    id: uuid.UUID
    name: str
    kind: str
    currency: str
    opening_balance: Amount
    is_active: bool
    balance: Amount


# --- Rubriques -----------------------------------------------------------------------


class CategoryCreate(_In):
    code: str = Field(min_length=2, max_length=50, pattern=r"^[a-z0-9_]+$")
    label: str = Field(min_length=1, max_length=100)
    direction: TransactionDirection
    sort_order: int = Field(default=500, ge=0)


class CategoryUpdate(_In):
    label: str | None = Field(default=None, min_length=1, max_length=100)
    is_active: bool | None = None
    sort_order: int | None = Field(default=None, ge=0)


class CategoryResponse(_Out):
    id: uuid.UUID
    code: str
    label: str
    direction: str
    is_system: bool
    is_active: bool
    sort_order: int


# --- Opérations ----------------------------------------------------------------------


class OperationCreate(_In):
    id: uuid.UUID | None = None
    direction: TransactionDirection
    category_id: uuid.UUID
    cash_account_id: uuid.UUID
    amount: Amount = Field(gt=0, max_digits=14, decimal_places=2)
    description: str = Field(min_length=1)
    reference: str | None = Field(default=None, max_length=100)
    operation_date: date | None = None
    department_id: uuid.UUID | None = None
    project_label: str | None = Field(default=None, max_length=150)


class ReversalCreate(_In):
    reason: str = Field(min_length=3)
    operation_date: date | None = None


class OperationResponse(_Out):
    id: uuid.UUID
    direction: str
    category: str
    category_id: uuid.UUID | None
    cash_account_id: uuid.UUID | None
    amount: Amount
    currency: str
    description: str
    reference: str | None
    operation_date: date
    source_donation_id: uuid.UUID | None
    department_id: uuid.UUID | None
    project_label: str | None
    reverses_transaction_id: uuid.UUID | None
    transfer_group_id: uuid.UUID | None
    exchange_rate: Decimal | None
    count_sheet_id: uuid.UUID | None
    recorded_by_user_id: uuid.UUID
    created_at: datetime


class PaginatedOperations(BaseModel):
    items: list[OperationResponse]
    total: int
    page: int
    size: int


class TransferCreate(_In):
    from_account_id: uuid.UUID
    to_account_id: uuid.UUID
    amount: Amount = Field(gt=0, max_digits=14, decimal_places=2)
    description: str = Field(min_length=1)
    operation_date: date | None = None
    # CDF pour 1 USD ; s'il manque pour un change, le taux du jour enregistré s'applique.
    exchange_rate: Decimal | None = Field(default=None, gt=0, max_digits=14, decimal_places=4)


class TransferResponse(BaseModel):
    transfer_group_id: uuid.UUID
    exit: OperationResponse
    entry: OperationResponse


# --- Taux de change ------------------------------------------------------------------


class ExchangeRateCreate(_In):
    rate_date: date
    cdf_per_usd: Decimal = Field(gt=0, max_digits=14, decimal_places=4)
    source: str | None = Field(default=None, max_length=100)


class ExchangeRateResponse(_Out):
    id: uuid.UUID
    rate_date: date
    cdf_per_usd: Decimal
    source: str | None
    created_at: datetime


# --- Bordereaux de comptage ----------------------------------------------------------


class CountLine(_In):
    category_id: uuid.UUID
    amount: Amount = Field(gt=0, max_digits=14, decimal_places=2)


class CountSheetCreate(_In):
    id: uuid.UUID | None = None
    service_date: date
    service_label: str = Field(min_length=1, max_length=150)
    currency: Currency
    cash_account_id: uuid.UUID
    # Valeur faciale (texte, ex. "20") → nombre de billets.
    denominations: dict[str, int] = Field(min_length=1)
    lines: list[CountLine] = Field(min_length=1)
    notes: str | None = None


class SecondCount(_In):
    denominations: dict[str, int] = Field(min_length=1)


class CountSheetPost(_In):
    discrepancy_comment: str | None = None


class CountSheetResponse(_Out):
    id: uuid.UUID
    service_date: date
    service_label: str
    currency: str
    cash_account_id: uuid.UUID
    denominations: dict[str, Any]
    lines: list[dict[str, Any]]
    first_counter_user_id: uuid.UUID
    first_count_total: Amount | None
    second_counter_user_id: uuid.UUID | None
    second_count_total: Amount | None
    second_counted_at: datetime | None
    discrepancy: Amount | None
    status: str
    discrepancy_comment: str | None
    posted_by_user_id: uuid.UUID | None
    posted_at: datetime | None
    notes: str | None
    created_at: datetime


# --- Dépenses ------------------------------------------------------------------------


class ExpenseCreate(_In):
    id: uuid.UUID | None = None
    category_id: uuid.UUID
    amount: Amount = Field(gt=0, max_digits=14, decimal_places=2)
    currency: Currency
    description: str = Field(min_length=3)
    department_id: uuid.UUID | None = None


class ExpenseDecision(_In):
    approve: bool
    comment: str | None = None


class ExpensePayment(_In):
    cash_account_id: uuid.UUID
    operation_date: date | None = None
    reference: str | None = Field(default=None, max_length=100)


class ExpenseResponse(_Out):
    id: uuid.UUID
    requested_by_user_id: uuid.UUID
    department_id: uuid.UUID | None
    category_id: uuid.UUID
    amount: Amount
    currency: str
    description: str
    status: str
    decided_by_user_id: uuid.UUID | None
    decided_at: datetime | None
    decision_comment: str | None
    paid_by_user_id: uuid.UUID | None
    paid_at: datetime | None
    transaction_id: uuid.UUID | None
    created_at: datetime


# --- Justificatifs -------------------------------------------------------------------


class AttachmentCreate(_In):
    target_type: AttachmentTarget
    target_id: uuid.UUID
    filename: str = Field(min_length=1, max_length=200)
    content_type: str = Field(max_length=100)
    data_base64: str = Field(min_length=4)


class AttachmentResponse(_Out):
    id: uuid.UUID
    target_type: str
    target_id: uuid.UUID
    filename: str
    content_type: str
    size_bytes: int
    sha256: str
    uploaded_by_user_id: uuid.UUID
    created_at: datetime


# --- Clôtures ------------------------------------------------------------------------


class PeriodClose(_In):
    year: int = Field(ge=2000, le=2100)
    month: int = Field(ge=1, le=12)
    notes: str | None = None


class PeriodResponse(_Out):
    id: uuid.UUID
    year: int
    month: int
    closed_by_user_id: uuid.UUID
    closed_at: datetime
    closing_balances: list[dict[str, Any]]
    notes: str | None


# --- Relevés Mobile Money ------------------------------------------------------------


class StatementLine(_In):
    external_ref: str = Field(min_length=1, max_length=100)
    date: date
    amount: Amount = Field(gt=0, max_digits=14, decimal_places=2)
    fee: Amount = Field(default=Decimal("0"), ge=0, max_digits=14, decimal_places=2)


class StatementCreate(_In):
    cash_account_id: uuid.UUID
    period_start: date
    period_end: date
    lines: list[StatementLine] = Field(min_length=1, max_length=5000)
    notes: str | None = None


class StatementResponse(_Out):
    id: uuid.UUID
    cash_account_id: uuid.UUID
    period_start: date
    period_end: date
    lines: list[dict[str, Any]]
    fees_transaction_id: uuid.UUID | None
    notes: str | None
    created_at: datetime


# --- Dons à encaisser ----------------------------------------------------------------


class PendingDonationResponse(_Out):
    id: uuid.UUID
    donor: str
    type: str
    amount: Amount
    currency: str
    payment_method: str | None
    receipt_number: str | None
    date: date
    suggested_account_id: uuid.UUID | None
    suggested_account_name: str | None


class DonationCashing(_In):
    # Sans caisse : celle du même moyen de paiement et de la même devise.
    cash_account_id: uuid.UUID | None = None
    operation_date: date | None = None


class CashAllResponse(BaseModel):
    cashed: int
    skipped: int
