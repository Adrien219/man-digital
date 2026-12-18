from __future__ import annotations

import uuid
from datetime import UTC, datetime
from typing import Any

from fastapi import HTTPException, status
from fastapi.encoders import jsonable_encoder
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from app.models.audit import AuditLog
from app.models.member import Family, Member
from app.models.user import User, UserRole

STAFF_ROLES = {UserRole.SUPER_ADMIN.value, UserRole.PASTOR.value, UserRole.SECRETARY.value}


def _uuid(value: str | None) -> uuid.UUID | None:
    if value is None:
        return None
    try:
        return uuid.UUID(str(value))
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Identifiant invalide.",
        ) from exc


def _member_to_dict(member: Member) -> dict[str, Any]:
    return {
        "id": str(member.id),
        "family_id": str(member.family_id) if member.family_id else None,
        "first_name": member.first_name,
        "last_name": member.last_name,
        "phone_number": member.phone_number,
        "email": member.email,
        "date_of_birth": member.date_of_birth,
        "marriage_date": member.marriage_date,
        "status": member.status,
        "photo_url": member.photo_url,
        "campus_id": str(member.campus_id) if member.campus_id else None,
    }


def _family_to_dict(family: Family) -> dict[str, Any]:
    return {
        "id": str(family.id),
        "name": family.name,
        "head_member_id": str(family.head_member_id) if family.head_member_id else None,
        "address": family.address,
        "campus_id": str(family.campus_id) if family.campus_id else None,
    }


def _audit(
    db: Session,
    *,
    user: User | None,
    action: str,
    table_name: str,
    entity_id: uuid.UUID | None,
    before: dict[str, Any] | None,
    after: dict[str, Any] | None,
) -> None:
    db.add(
        AuditLog(
            user_id=user.id if user else None,
            action=action,
            table_name=table_name,
            entity_id=entity_id,
            # Les dates ne sont pas sérialisables telles quelles en JSONB.
            before=jsonable_encoder(before),
            after=jsonable_encoder(after),
        )
    )


def _ensure_staff_or_self(user: User, member_id: uuid.UUID) -> None:
    if user.role in STAFF_ROLES:
        return
    if user.member_id == member_id:
        return
    raise HTTPException(
        status_code=status.HTTP_403_FORBIDDEN,
        detail="Accès refusé pour ce profil.",
    )


def _ensure_staff(user: User) -> None:
    if user.role not in STAFF_ROLES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Accès réservé au personnel autorisé.",
        )


def create_member(db: Session, *, data: dict[str, Any], current_user: User) -> dict[str, Any]:
    _ensure_staff(current_user)
    member = Member(
        family_id=_uuid(data.get("family_id")),
        first_name=data["first_name"],
        last_name=data["last_name"],
        phone_number=data.get("phone_number"),
        email=data.get("email"),
        date_of_birth=data.get("date_of_birth"),
        marriage_date=data.get("marriage_date"),
        status=data["status"].value if hasattr(data["status"], "value") else data["status"],
        photo_url=data.get("photo_url"),
        campus_id=_uuid(data.get("campus_id")),
    )
    db.add(member)
    db.flush()
    _audit(
        db,
        user=current_user,
        action="create",
        table_name="members",
        entity_id=member.id,
        before=None,
        after=_member_to_dict(member),
    )
    db.commit()
    db.refresh(member)
    return _member_to_dict(member)


def list_members(
    db: Session,
    *,
    q: str | None,
    page: int,
    size: int,
    current_user: User,
) -> dict[str, Any]:
    _ensure_staff(current_user)
    stmt = select(Member).where(Member.deleted_at.is_(None))
    if q:
        pattern = f"%{q.strip().lower()}%"
        stmt = stmt.where(
            or_(
                func.lower(Member.first_name).like(pattern),
                func.lower(Member.last_name).like(pattern),
                func.lower(func.coalesce(Member.phone_number, "")).like(pattern),
            )
        )
    total = db.execute(select(func.count()).select_from(stmt.subquery())).scalar_one()
    items = (
        db.execute(
            stmt.order_by(Member.last_name, Member.first_name)
            .offset((page - 1) * size)
            .limit(size)
        )
        .scalars()
        .all()
    )
    return {
        "items": [_member_to_dict(m) for m in items],
        "page": page,
        "size": size,
        "total": total,
    }


def get_member(db: Session, *, member_id: str, current_user: User) -> dict[str, Any]:
    mid = _uuid(member_id)
    assert mid is not None
    _ensure_staff_or_self(current_user, mid)
    member = db.get(Member, mid)
    if not member or member.deleted_at is not None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Membre introuvable.")
    return _member_to_dict(member)


def update_member(
    db: Session,
    *,
    member_id: str,
    data: dict[str, Any],
    current_user: User,
) -> dict[str, Any]:
    mid = _uuid(member_id)
    assert mid is not None
    _ensure_staff_or_self(current_user, mid)
    member = db.get(Member, mid)
    if not member or member.deleted_at is not None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Membre introuvable.")
    before = _member_to_dict(member)
    for field in ["family_id", "campus_id"]:
        if field in data and data[field] is not None:
            setattr(member, field, _uuid(data[field]))
        elif field in data and data[field] is None:
            setattr(member, field, None)
    for field in [
        "first_name",
        "last_name",
        "phone_number",
        "email",
        "date_of_birth",
        "marriage_date",
        "photo_url",
    ]:
        if field in data and data[field] is not None:
            setattr(member, field, data[field])
    if "status" in data and data["status"] is not None:
        if current_user.role not in STAFF_ROLES:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Seul le personnel autorisé peut modifier le statut.",
            )
        member.status = data["status"].value if hasattr(data["status"], "value") else data["status"]
    _audit(
        db,
        user=current_user,
        action="update",
        table_name="members",
        entity_id=member.id,
        before=before,
        after=_member_to_dict(member),
    )
    db.commit()
    db.refresh(member)
    return _member_to_dict(member)


def soft_delete_member(db: Session, *, member_id: str, current_user: User) -> None:
    _ensure_staff(current_user)
    mid = _uuid(member_id)
    assert mid is not None
    member = db.get(Member, mid)
    if not member or member.deleted_at is not None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Membre introuvable.")
    before = _member_to_dict(member)
    member.deleted_at = datetime.now(UTC)
    _audit(
        db,
        user=current_user,
        action="delete",
        table_name="members",
        entity_id=member.id,
        before=before,
        after=_member_to_dict(member),
    )
    db.commit()


# Families


def create_family(db: Session, *, data: dict[str, Any], current_user: User) -> dict[str, Any]:
    _ensure_staff(current_user)
    family = Family(
        name=data["name"],
        head_member_id=_uuid(data.get("head_member_id")),
        address=data.get("address"),
        campus_id=_uuid(data.get("campus_id")),
    )
    db.add(family)
    db.flush()
    _audit(
        db,
        user=current_user,
        action="create",
        table_name="families",
        entity_id=family.id,
        before=None,
        after=_family_to_dict(family),
    )
    db.commit()
    db.refresh(family)
    return _family_to_dict(family)


def list_families(db: Session, *, page: int, size: int, current_user: User) -> dict[str, Any]:
    _ensure_staff(current_user)
    stmt = select(Family).where(Family.deleted_at.is_(None))
    total = db.execute(select(func.count()).select_from(stmt.subquery())).scalar_one()
    items = (
        db.execute(stmt.order_by(Family.name).offset((page - 1) * size).limit(size))
        .scalars()
        .all()
    )
    return {
        "items": [_family_to_dict(f) for f in items],
        "page": page,
        "size": size,
        "total": total,
    }


def get_family(db: Session, *, family_id: str, current_user: User) -> dict[str, Any]:
    _ensure_staff(current_user)
    fid = _uuid(family_id)
    family = db.get(Family, fid)
    if not family or family.deleted_at is not None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Famille introuvable.")
    return _family_to_dict(family)


def update_family(
    db: Session,
    *,
    family_id: str,
    data: dict[str, Any],
    current_user: User,
) -> dict[str, Any]:
    _ensure_staff(current_user)
    fid = _uuid(family_id)
    family = db.get(Family, fid)
    if not family or family.deleted_at is not None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Famille introuvable.")
    before = _family_to_dict(family)
    for field in ["name", "address"]:
        if field in data and data[field] is not None:
            setattr(family, field, data[field])
    for field in ["head_member_id", "campus_id"]:
        if field in data:
            setattr(family, field, _uuid(data[field]) if data[field] is not None else None)
    _audit(
        db,
        user=current_user,
        action="update",
        table_name="families",
        entity_id=family.id,
        before=before,
        after=_family_to_dict(family),
    )
    db.commit()
    db.refresh(family)
    return _family_to_dict(family)


def soft_delete_family(db: Session, *, family_id: str, current_user: User) -> None:
    _ensure_staff(current_user)
    fid = _uuid(family_id)
    family = db.get(Family, fid)
    if not family or family.deleted_at is not None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Famille introuvable.")
    before = _family_to_dict(family)
    family.deleted_at = datetime.now(UTC)
    _audit(
        db,
        user=current_user,
        action="delete",
        table_name="families",
        entity_id=family.id,
        before=before,
        after=_family_to_dict(family),
    )
    db.commit()
