import uuid
from datetime import date
from decimal import Decimal
from enum import StrEnum
from typing import Any, Literal

from pydantic import AwareDatetime, BaseModel, ConfigDict, Field

from app.models.finance import Currency, DonationType, PaymentMethod, TransactionDirection
from app.models.member import MemberStatus


class EntityType(StrEnum):
    MEMBER = "member"
    FAMILY = "family"
    DEPARTMENT = "department"
    MEMBERSHIP = "membership"
    DONATION = "donation"
    TRANSACTION = "transaction"


class SyncOperation(BaseModel):
    op_id: str = Field(min_length=1, max_length=64)
    entity_type: EntityType
    entity_id: uuid.UUID
    # `restore` annule une suppression et applique en même temps la version envoyée.
    operation: Literal["create", "update", "soft_delete", "restore"]
    payload: dict[str, Any] = Field(default_factory=dict)


class SyncRequest(BaseModel):
    last_sync_at: AwareDatetime | None = None
    operations: list[SyncOperation] = Field(default_factory=list, max_length=500)


class SyncOperationResult(BaseModel):
    op_id: str
    # `conflict` : la version du serveur gagne, l'écriture locale est abandonnée.
    status: Literal["applied", "conflict", "rejected"]
    detail: str | None = None


class SyncResponse(BaseModel):
    server_time: AwareDatetime
    results: list[SyncOperationResult]
    changes: dict[EntityType, list[dict[str, Any]]]


class _Payload(BaseModel):
    model_config = ConfigDict(use_enum_values=True, str_strip_whitespace=True)


class MemberPayload(_Payload):
    family_id: uuid.UUID | None = None
    first_name: str = Field(min_length=1, max_length=100)
    last_name: str = Field(min_length=1, max_length=100)
    phone_number: str | None = Field(default=None, pattern=r"^\+243[0-9]{9}$")
    email: str | None = Field(default=None, max_length=255)
    date_of_birth: date | None = None
    marriage_date: date | None = None
    status: MemberStatus
    photo_url: str | None = Field(default=None, max_length=500)
    campus_id: uuid.UUID | None = None


class FamilyPayload(_Payload):
    name: str = Field(min_length=1, max_length=150)
    head_member_id: uuid.UUID | None = None
    address: str | None = None
    campus_id: uuid.UUID | None = None


class DepartmentPayload(_Payload):
    name: str = Field(min_length=1, max_length=150)
    description: str | None = None
    leader_member_id: uuid.UUID | None = None
    leader_user_id: uuid.UUID | None = None
    is_active: bool = True


class MembershipPayload(_Payload):
    group_id: uuid.UUID
    member_id: uuid.UUID


class DonationPayload(_Payload):
    """Le statut et le numéro de reçu envoyés par le mobile sont ignorés."""

    donor_id: uuid.UUID | None = None
    donor_name: str | None = Field(default=None, max_length=200)
    amount: Decimal = Field(gt=0, max_digits=14, decimal_places=2)
    currency: Currency
    type: DonationType
    payment_method: PaymentMethod | None = None
    notes: str | None = None
    created_at: AwareDatetime


class TransactionPayload(_Payload):
    """L'auteur est toujours l'utilisateur connecté, jamais celui envoyé par le mobile."""

    direction: TransactionDirection
    category: str = Field(min_length=1, max_length=100)
    amount: Decimal = Field(gt=0, max_digits=14, decimal_places=2)
    currency: Currency
    description: str
    reference: str | None = Field(default=None, max_length=100)
    source_donation_id: uuid.UUID | None = None
    department_id: uuid.UUID | None = None
    project_label: str | None = Field(default=None, max_length=150)
    created_at: AwareDatetime
    # Comptabilité : absents des anciennes versions du mobile.
    cash_account_id: uuid.UUID | None = None
    category_id: uuid.UUID | None = None
    operation_date: date | None = None
