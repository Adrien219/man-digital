"""Justificatifs (photo de facture ou de reçu, PDF), rattachés à une pièce comptable."""

from __future__ import annotations

import base64
import binascii
import hashlib
import uuid
from pathlib import Path
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models.accounting import (
    Attachment,
    AttachmentTarget,
    ExpenseRequest,
    MobileMoneyStatement,
    OfferingCountSheet,
)
from app.models.finance import FinancialTransaction
from app.models.user import User
from app.services.accounting.common import (
    COUNTER_ROLES,
    READ_ROLES,
    WRITE_ROLES,
    audit,
    forbidden,
    not_found,
    refused,
)

# Type déclaré → (extension, signature des premiers octets).
ALLOWED_TYPES: dict[str, tuple[str, tuple[bytes, ...]]] = {
    "image/jpeg": ("jpg", (b"\xff\xd8\xff",)),
    "image/png": ("png", (b"\x89PNG\r\n\x1a\n",)),
    "application/pdf": ("pdf", (b"%PDF-",)),
}

TARGET_MODELS: dict[str, type[Any]] = {
    AttachmentTarget.OPERATION.value: FinancialTransaction,
    AttachmentTarget.DEPENSE.value: ExpenseRequest,
    AttachmentTarget.BORDEREAU.value: OfferingCountSheet,
    AttachmentTarget.RELEVE.value: MobileMoneyStatement,
}


def _target(db: Session, target_type: str, target_id: uuid.UUID) -> Any:
    row = db.get(TARGET_MODELS[target_type], target_id)
    if row is None or getattr(row, "deleted_at", None) is not None:
        raise not_found("Pièce comptable")
    return row


def _may_write(user: User, target_type: str, row: Any) -> bool:
    if user.role in WRITE_ROLES:
        return True
    if target_type == AttachmentTarget.DEPENSE.value:
        return row.requested_by_user_id == user.id
    if target_type == AttachmentTarget.BORDEREAU.value:
        return user.role in COUNTER_ROLES
    return False


def _may_read(user: User, target_type: str, row: Any) -> bool:
    return user.role in READ_ROLES or _may_write(user, target_type, row)


def upload_dir() -> Path:
    path = Path(get_settings().upload_dir)
    path.mkdir(parents=True, exist_ok=True)
    return path


def create_attachment(db: Session, *, user: User, data: dict[str, Any]) -> Attachment:
    target_type = data["target_type"]
    row = _target(db, target_type, data["target_id"])
    if not _may_write(user, target_type, row):
        raise forbidden()
    content_type = data["content_type"].lower()
    if content_type not in ALLOWED_TYPES:
        raise refused("Format refusé : envoyez une photo (JPEG, PNG) ou un PDF.")
    extension, signatures = ALLOWED_TYPES[content_type]
    try:
        content = base64.b64decode(data["data_base64"], validate=True)
    except (binascii.Error, ValueError) as exc:
        raise refused("Fichier illisible.") from exc
    if not content:
        raise refused("Fichier vide.")
    if len(content) > get_settings().upload_max_bytes:
        raise refused("Fichier trop volumineux.")
    if not content.startswith(signatures):
        raise refused("Le contenu du fichier ne correspond pas à son format.")
    storage_name = f"{uuid.uuid4().hex}.{extension}"
    (upload_dir() / storage_name).write_bytes(content)
    attachment = Attachment(
        target_type=target_type,
        target_id=data["target_id"],
        filename=Path(data["filename"]).name[:200],
        content_type=content_type,
        size_bytes=len(content),
        sha256=hashlib.sha256(content).hexdigest(),
        storage_name=storage_name,
        uploaded_by_user_id=user.id,
    )
    db.add(attachment)
    audit(db, user=user, action="create", row=attachment, before=None)
    db.commit()
    return attachment


def list_attachments(
    db: Session, *, user: User, target_type: str, target_id: uuid.UUID
) -> list[Attachment]:
    row = _target(db, target_type, target_id)
    if not _may_read(user, target_type, row):
        raise forbidden()
    stmt = (
        select(Attachment)
        .where(Attachment.target_type == target_type, Attachment.target_id == target_id)
        .order_by(Attachment.created_at)
    )
    return list(db.execute(stmt).scalars())


def attachment_file(
    db: Session, *, user: User, attachment_id: uuid.UUID
) -> tuple[Path, Attachment]:
    attachment = db.get(Attachment, attachment_id)
    if attachment is None:
        raise not_found("Justificatif")
    row = _target(db, attachment.target_type, attachment.target_id)
    if not _may_read(user, attachment.target_type, row):
        raise forbidden()
    path = upload_dir() / attachment.storage_name
    if not path.is_file():
        raise not_found("Fichier du justificatif")
    return path, attachment
