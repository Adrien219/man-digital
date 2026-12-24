"""Synchronisation hors ligne : applique les écritures du mobile puis renvoie les changements.

Chaque opération est isolée : un refus n'empêche pas les suivantes. En cas de conflit,
le serveur gagne. Une écriture est en conflit si un autre utilisateur a modifié la même
fiche depuis la dernière synchronisation de l'appareil (d'après le journal d'audit).
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from typing import Any, ClassVar

from fastapi import HTTPException
from fastapi.encoders import jsonable_encoder
from pydantic import BaseModel, ValidationError
from sqlalchemy import ColumnElement, false, func, select, true
from sqlalchemy.exc import DataError, IntegrityError
from sqlalchemy.orm import Session

from app.models.accounting import ExpenseRequest, MobileMoneyStatement
from app.models.audit import AuditLog
from app.models.finance import (
    Donation,
    DonationStatus,
    FinancialTransaction,
    PaymentMethod,
    TransactionDirection,
)
from app.models.group import Group, GroupMembership
from app.models.member import Family, Member
from app.models.user import User, UserRole
from app.schemas.sync import (
    DepartmentPayload,
    DonationPayload,
    EntityType,
    FamilyPayload,
    MemberPayload,
    MembershipPayload,
    SyncOperation,
    TransactionPayload,
)
from app.services.accounting.common import get_account, get_category, is_period_closed, local_date
from app.services.accounting.receipts import next_receipt_number
from app.services.members import STAFF_ROLES

# Champs comptables : un mobile ancien ne les envoie pas, la valeur du serveur est gardée.
ACCOUNTING_FIELDS = ("cash_account_id", "category_id", "operation_date")


TREASURY_ROLES = {UserRole.SUPER_ADMIN.value, UserRole.PASTOR.value, UserRole.TREASURER.value}
LEADER_ASSIGN_ROLES = {UserRole.SUPER_ADMIN.value, UserRole.PASTOR.value}

# Relit un peu avant la dernière synchronisation : une écriture concurrente peut être
# validée après la lecture tout en portant une date antérieure.
PULL_OVERLAP = timedelta(minutes=5)


class RejectedError(Exception):
    """Opération refusée ; le message est affiché à l'utilisateur."""


class ConflictError(Exception):
    """La version du serveur est plus récente."""


class EntityHandler:
    """Règles propres à un type de fiche."""

    model: ClassVar[type[Any]]
    payload: ClassVar[type[BaseModel]]

    def visible(self, user: User) -> ColumnElement[bool]:
        raise NotImplementedError

    def can_write(self, user: User, entity_id: uuid.UUID, operation: str) -> bool:
        raise NotImplementedError

    def check(
        self, db: Session, user: User, row: Any | None, data: dict[str, Any], entity_id: uuid.UUID
    ) -> None:
        """Contrôles métier avant création (`row` vide) ou mise à jour."""

    def creation_defaults(self, db: Session, user: User, data: dict[str, Any]) -> dict[str, Any]:
        return {}

    def update_values(self, user: User, row: Any, data: dict[str, Any]) -> dict[str, Any]:
        return data

    def check_editable(self, row: Any) -> None:
        """Refuse la modification d'une fiche verrouillée."""

    def check_deletable(self, db: Session, row: Any) -> None:
        """Refuse la suppression d'une fiche verrouillée."""

    def audit_user_id(self, user: User, row: Any) -> uuid.UUID | None:
        return user.id


class MemberHandler(EntityHandler):
    model = Member
    payload = MemberPayload

    def visible(self, user: User) -> ColumnElement[bool]:
        if user.role in STAFF_ROLES:
            return true()
        return Member.id == user.member_id if user.member_id else false()

    def can_write(self, user: User, entity_id: uuid.UUID, operation: str) -> bool:
        if user.role in STAFF_ROLES:
            return True
        return operation in {"create", "update"} and user.member_id == entity_id

    def check(
        self, db: Session, user: User, row: Any | None, data: dict[str, Any], entity_id: uuid.UUID
    ) -> None:
        if user.role in STAFF_ROLES:
            return
        if row is None or data["status"] != row.status:
            raise RejectedError("Seul le personnel autorisé peut modifier le statut.")


class FamilyHandler(EntityHandler):
    model = Family
    payload = FamilyPayload

    def visible(self, user: User) -> ColumnElement[bool]:
        return true() if user.role in STAFF_ROLES else false()

    def can_write(self, user: User, entity_id: uuid.UUID, operation: str) -> bool:
        return user.role in STAFF_ROLES


class DepartmentHandler(EntityHandler):
    model = Group
    payload = DepartmentPayload

    def visible(self, user: User) -> ColumnElement[bool]:
        return false() if user.role == UserRole.VISITOR.value else true()

    def can_write(self, user: User, entity_id: uuid.UUID, operation: str) -> bool:
        return user.role in STAFF_ROLES

    def check(
        self, db: Session, user: User, row: Any | None, data: dict[str, Any], entity_id: uuid.UUID
    ) -> None:
        if user.role not in LEADER_ASSIGN_ROLES:
            before = (row.leader_member_id, row.leader_user_id) if row else (None, None)
            if (data["leader_member_id"], data["leader_user_id"]) != before:
                raise RejectedError("Seul le pasteur peut désigner un responsable.")
        duplicate = db.execute(
            select(Group.id).where(
                Group.deleted_at.is_(None),
                Group.id != entity_id,
                func.lower(Group.name) == func.lower(data["name"]),
            )
        ).first()
        if duplicate:
            raise RejectedError("Un département porte déjà ce nom.")


class MembershipHandler(EntityHandler):
    model = GroupMembership
    payload = MembershipPayload

    def visible(self, user: User) -> ColumnElement[bool]:
        if user.role in STAFF_ROLES:
            return true()
        return GroupMembership.member_id == user.member_id if user.member_id else false()

    def can_write(self, user: User, entity_id: uuid.UUID, operation: str) -> bool:
        return user.role in STAFF_ROLES

    def check(
        self, db: Session, user: User, row: Any | None, data: dict[str, Any], entity_id: uuid.UUID
    ) -> None:
        duplicate = db.execute(
            select(GroupMembership.id).where(
                GroupMembership.deleted_at.is_(None),
                GroupMembership.id != entity_id,
                GroupMembership.group_id == data["group_id"],
                GroupMembership.member_id == data["member_id"],
            )
        ).first()
        if duplicate:
            raise RejectedError("Ce membre fait déjà partie du département.")

    def update_values(self, user: User, row: Any, data: dict[str, Any]) -> dict[str, Any]:
        # Une appartenance se retire ou se rétablit, elle ne change pas de membre.
        return {}


class DonationHandler(EntityHandler):
    model = Donation
    payload = DonationPayload

    def visible(self, user: User) -> ColumnElement[bool]:
        if user.role in TREASURY_ROLES:
            return true()
        return Donation.donor_id == user.member_id if user.member_id else false()

    def can_write(self, user: User, entity_id: uuid.UUID, operation: str) -> bool:
        return operation == "create" or user.role in TREASURY_ROLES

    def check(
        self, db: Session, user: User, row: Any | None, data: dict[str, Any], entity_id: uuid.UUID
    ) -> None:
        if user.role in TREASURY_ROLES or data["donor_id"] is None:
            return
        if data["donor_id"] != user.member_id:
            raise RejectedError("Vous ne pouvez enregistrer un don qu'à votre nom.")

    def creation_defaults(self, db: Session, user: User, data: dict[str, Any]) -> dict[str, Any]:
        # Le webhook de paiement confirme les dons en ligne. Un don en espèces saisi
        # par la trésorerie est confirmé tout de suite, avec son numéro de reçu.
        if user.role in TREASURY_ROLES and data.get("payment_method") == PaymentMethod.ESPECES:
            return {
                "status": DonationStatus.CONFIRME.value,
                "receipt_number": next_receipt_number(db),
            }
        return {"status": DonationStatus.INITIE.value}

    def update_values(self, user: User, row: Any, data: dict[str, Any]) -> dict[str, Any]:
        # Un membre peut renvoyer une création déjà reçue, jamais modifier un don.
        return _without_same_date(row, data) if user.role in TREASURY_ROLES else {}

    def check_editable(self, row: Any) -> None:
        if row.status != DonationStatus.INITIE.value:
            raise RejectedError("Un don confirmé ou échoué ne peut plus être modifié.")

    def audit_user_id(self, user: User, row: Any) -> uuid.UUID | None:
        # Le journal ne doit pas révéler l'auteur d'un don anonyme.
        if row.donor_id is None and user.role not in TREASURY_ROLES:
            return None
        return user.id


class TransactionHandler(EntityHandler):
    model = FinancialTransaction
    payload = TransactionPayload

    def visible(self, user: User) -> ColumnElement[bool]:
        return true() if user.role in TREASURY_ROLES else false()

    def can_write(self, user: User, entity_id: uuid.UUID, operation: str) -> bool:
        return user.role in TREASURY_ROLES

    def check(
        self, db: Session, user: User, row: Any | None, data: dict[str, Any], entity_id: uuid.UUID
    ) -> None:
        if row is not None:
            self._check_unlocked(db, row)
        day = data["operation_date"] or local_date(data["created_at"])
        if is_period_closed(db, day):
            raise RejectedError(_CLOSED_MESSAGE)
        self._check_accounting(db, data)
        donation_id = data["source_donation_id"]
        if donation_id is None:
            return
        if data["direction"] != TransactionDirection.ENTREE.value:
            raise RejectedError("Seule une entrée peut être rattachée à un don.")
        donation = db.get(Donation, donation_id)
        if (
            donation is None
            or donation.deleted_at is not None
            or donation.status != DonationStatus.CONFIRME.value
        ):
            raise RejectedError("Le don rattaché doit être confirmé.")
        already_linked = db.execute(
            select(FinancialTransaction.id).where(
                FinancialTransaction.source_donation_id == donation_id,
                FinancialTransaction.deleted_at.is_(None),
                FinancialTransaction.id != entity_id,
            )
        ).first()
        if already_linked:
            raise RejectedError("Ce don est déjà encaissé.")

    def creation_defaults(self, db: Session, user: User, data: dict[str, Any]) -> dict[str, Any]:
        return {
            "recorded_by_user_id": user.id,
            "operation_date": data["operation_date"] or local_date(data["created_at"]),
        }

    def update_values(self, user: User, row: Any, data: dict[str, Any]) -> dict[str, Any]:
        # L'ancienne version reste dans le journal d'audit.
        values = _without_same_date(row, data)
        return {
            key: value
            for key, value in values.items()
            if not (key in ACCOUNTING_FIELDS and value is None)
        }

    def check_deletable(self, db: Session, row: Any) -> None:
        self._check_unlocked(db, row)

    @staticmethod
    def _check_accounting(db: Session, data: dict[str, Any]) -> None:
        try:
            if data["category_id"] is not None:
                category = get_category(db, data["category_id"], direction=data["direction"])
                data["category"] = category.label
            if data["cash_account_id"] is not None:
                account = get_account(db, data["cash_account_id"])
                if account.currency != data["currency"]:
                    raise RejectedError(
                        "La caisse choisie n'est pas dans la devise de l'opération."
                    )
        except HTTPException as exc:
            raise RejectedError(str(exc.detail)) from exc

    @staticmethod
    def _check_unlocked(db: Session, row: Any) -> None:
        """Un mois clôturé et les écritures produites par la comptabilité sont figés."""
        if is_period_closed(db, row.operation_date):
            raise RejectedError(_CLOSED_MESSAGE)
        linked = (
            row.transfer_group_id is not None
            or row.count_sheet_id is not None
            or row.reverses_transaction_id is not None
            or db.execute(
                select(ExpenseRequest.id).where(ExpenseRequest.transaction_id == row.id)
            ).first()
            or db.execute(
                select(MobileMoneyStatement.id).where(
                    MobileMoneyStatement.fees_transaction_id == row.id
                )
            ).first()
        )
        if linked:
            raise RejectedError(
                "Cette opération vient de la comptabilité : corrigez-la par une contre-écriture."
            )


_CLOSED_MESSAGE = "Ce mois est clôturé : corrigez par une contre-écriture dans un mois ouvert."


HANDLERS: dict[EntityType, EntityHandler] = {
    EntityType.MEMBER: MemberHandler(),
    EntityType.FAMILY: FamilyHandler(),
    EntityType.DEPARTMENT: DepartmentHandler(),
    EntityType.MEMBERSHIP: MembershipHandler(),
    EntityType.DONATION: DonationHandler(),
    EntityType.TRANSACTION: TransactionHandler(),
}


def _without_same_date(row: Any, data: dict[str, Any]) -> dict[str, Any]:
    """Le mobile garde les dates à la seconde : un écart inférieur n'est pas une modification."""
    if abs(row.created_at - data["created_at"]) < timedelta(seconds=1):
        return {key: value for key, value in data.items() if key != "created_at"}
    return data


def _serialize(row: Any) -> dict[str, Any]:
    values = {column.key: getattr(row, column.key) for column in row.__table__.columns}
    return jsonable_encoder(values)


def _audit(
    db: Session,
    *,
    user_id: uuid.UUID | None,
    action: str,
    row: Any,
    before: dict[str, Any] | None,
) -> None:
    db.add(
        AuditLog(
            user_id=user_id,
            action=action,
            table_name=row.__tablename__,
            entity_id=row.id,
            before=before,
            after=_serialize(row),
        )
    )
    db.flush()


def _modified_by_someone_else(
    db: Session, *, row: Any, user: User, last_sync_at: datetime | None
) -> bool:
    stmt = select(AuditLog.id).where(
        AuditLog.table_name == row.__tablename__,
        AuditLog.entity_id == row.id,
        AuditLog.user_id.is_distinct_from(user.id),
    )
    if last_sync_at is not None:
        stmt = stmt.where(AuditLog.created_at > last_sync_at)
    return db.execute(stmt.limit(1)).first() is not None


def _validate(handler: EntityHandler, payload: dict[str, Any]) -> dict[str, Any]:
    try:
        return handler.payload.model_validate(payload).model_dump()
    except ValidationError as exc:
        fields = sorted({str(error["loc"][0]) for error in exc.errors() if error["loc"]})
        raise RejectedError(f"Données invalides : {', '.join(fields)}.") from exc


def _apply(
    db: Session, *, user: User, operation: SyncOperation, last_sync_at: datetime | None
) -> None:
    handler = HANDLERS[operation.entity_type]
    entity_id = operation.entity_id
    if not handler.can_write(user, entity_id, operation.operation):
        raise RejectedError("Accès refusé pour ce rôle.")
    row = db.execute(
        select(handler.model)
        .where(handler.model.id == entity_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    ).scalar_one_or_none()

    if operation.operation == "soft_delete":
        if row is None or row.deleted_at is not None:
            return
        if _modified_by_someone_else(db, row=row, user=user, last_sync_at=last_sync_at):
            raise ConflictError
        handler.check_deletable(db, row)
        before = _serialize(row)
        row.deleted_at = datetime.now(UTC)
        if isinstance(row, Group):
            row.is_active = False
        db.flush()
        db.refresh(row)
        _audit(db, user_id=user.id, action="delete", row=row, before=before)
        return

    data = _validate(handler, operation.payload)
    if row is None:
        if operation.operation != "create":
            raise RejectedError("Fiche introuvable sur le serveur.")
        handler.check(db, user, None, data, entity_id)
        row = handler.model(id=entity_id, **{**data, **handler.creation_defaults(db, user, data)})
        db.add(row)
        db.flush()
        db.refresh(row)
        _audit(db, user_id=handler.audit_user_id(user, row), action="create", row=row, before=None)
        return

    # Une création déjà reçue (réponse perdue) est traitée comme une mise à jour.
    values = handler.update_values(user, row, data)
    changed = {key: value for key, value in values.items() if getattr(row, key) != value}
    restoring = operation.operation == "restore" and row.deleted_at is not None
    if not changed and not restoring:
        return
    if (row.deleted_at is not None and not restoring) or _modified_by_someone_else(
        db, row=row, user=user, last_sync_at=last_sync_at
    ):
        raise ConflictError
    if changed:
        handler.check_editable(row)
    handler.check(db, user, row, data, entity_id)
    before = _serialize(row)
    for key, value in changed.items():
        setattr(row, key, value)
    if restoring:
        row.deleted_at = None
    db.flush()
    db.refresh(row)
    action = "restore" if restoring else "update"
    _audit(db, user_id=user.id, action=action, row=row, before=before)


def _apply_isolated(
    db: Session, *, user: User, operation: SyncOperation, last_sync_at: datetime | None
) -> dict[str, Any]:
    status, detail = "applied", None
    try:
        with db.begin_nested():
            _apply(db, user=user, operation=operation, last_sync_at=last_sync_at)
    except ConflictError:
        status, detail = "conflict", "Une version plus récente existe sur le serveur."
    except RejectedError as exc:
        status, detail = "rejected", str(exc)
    except (IntegrityError, DataError):
        status = "rejected"
        detail = "Enregistrement refusé : valeur déjà utilisée ou référence introuvable."
    return {"op_id": operation.op_id, "status": status, "detail": detail}


def _changes(
    db: Session, *, user: User, last_sync_at: datetime | None
) -> dict[EntityType, list[dict[str, Any]]]:
    changes: dict[EntityType, list[dict[str, Any]]] = {}
    for entity_type, handler in HANDLERS.items():
        stmt = select(handler.model).where(handler.visible(user))
        if last_sync_at is not None:
            stmt = stmt.where(handler.model.updated_at > last_sync_at - PULL_OVERLAP)
        rows = db.execute(stmt.order_by(handler.model.updated_at)).scalars()
        changes[entity_type] = [_serialize(row) for row in rows]
    return changes


def synchronize(
    db: Session,
    *,
    current_user: User,
    last_sync_at: datetime | None,
    operations: list[SyncOperation],
) -> dict[str, Any]:
    results = [
        _apply_isolated(db, user=current_user, operation=operation, last_sync_at=last_sync_at)
        for operation in operations
    ]
    db.commit()
    server_time = datetime.now(UTC)
    return {
        "server_time": server_time,
        "results": results,
        "changes": _changes(db, user=current_user, last_sync_at=last_sync_at),
    }
