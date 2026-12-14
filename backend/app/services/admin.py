from __future__ import annotations

import uuid
from typing import Any

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.security import hash_password
from app.models.audit import AuditLog
from app.models.user import User, UserRole

ADMIN_ROLES = {UserRole.SUPER_ADMIN.value, UserRole.PASTOR.value}


def _ensure_admin(user: User) -> None:
    if user.role not in ADMIN_ROLES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Accès réservé aux administrateurs.",
        )


def list_users(
    db: Session,
    *,
    current_user: User,
    page: int = 1,
    size: int = 50,
) -> dict[str, Any]:
    _ensure_admin(current_user)
    stmt = select(User).order_by(User.created_at.desc())
    total = db.execute(select(func.count()).select_from(stmt.subquery())).scalar_one()
    items = db.execute(stmt.offset((page - 1) * size).limit(size)).scalars().all()
    return {
        "items": [
            {
                "id": str(u.id),
                "phone_number": u.phone_number,
                "role": u.role,
                "member_id": str(u.member_id) if u.member_id else None,
                "is_active": u.is_active,
                "created_at": u.created_at.isoformat() if u.created_at else None,
            }
            for u in items
        ],
        "page": page,
        "size": size,
        "total": total,
    }


def create_user(
    db: Session,
    *,
    current_user: User,
    phone_number: str,
    password: str,
    role: str,
    is_active: bool = True,
) -> dict[str, Any]:
    _ensure_admin(current_user)
    if role not in {r.value for r in UserRole}:
        raise HTTPException(status_code=400, detail="Rôle invalide.")
    existing = db.execute(
        select(User).where(User.phone_number == phone_number)
    ).scalar_one_or_none()
    if existing:
        raise HTTPException(status_code=409, detail="Ce numéro existe déjà.")
    user = User(
        phone_number=phone_number,
        password_hash=hash_password(password),
        role=role,
        is_active=is_active,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return {
        "id": str(user.id),
        "phone_number": user.phone_number,
        "role": user.role,
        "member_id": str(user.member_id) if user.member_id else None,
        "is_active": user.is_active,
        "created_at": user.created_at.isoformat() if user.created_at else None,
    }


def update_user(
    db: Session,
    *,
    current_user: User,
    user_id: str,
    role: str | None,
    is_active: bool | None,
) -> dict[str, Any]:
    _ensure_admin(current_user)
    try:
        uid = uuid.UUID(user_id)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail="Identifiant invalide.") from exc
    user = db.get(User, uid)
    if not user:
        raise HTTPException(status_code=404, detail="Utilisateur introuvable.")
    if role is not None:
        if role not in {r.value for r in UserRole}:
            raise HTTPException(status_code=400, detail="Rôle invalide.")
        user.role = role
    if is_active is not None:
        user.is_active = is_active
    db.commit()
    db.refresh(user)
    return {
        "id": str(user.id),
        "phone_number": user.phone_number,
        "role": user.role,
        "member_id": str(user.member_id) if user.member_id else None,
        "is_active": user.is_active,
        "created_at": user.created_at.isoformat() if user.created_at else None,
    }


def list_audit_logs(
    db: Session,
    *,
    current_user: User,
    page: int = 1,
    size: int = 50,
) -> dict[str, Any]:
    _ensure_admin(current_user)
    stmt = select(AuditLog).order_by(AuditLog.created_at.desc())
    total = db.execute(select(func.count()).select_from(stmt.subquery())).scalar_one()
    items = db.execute(stmt.offset((page - 1) * size).limit(size)).scalars().all()
    return {
        "items": [
            {
                "id": str(a.id),
                "user_id": str(a.user_id) if a.user_id else None,
                "action": a.action,
                "table_name": a.table_name,
                "entity_id": str(a.entity_id) if a.entity_id else None,
                "before": a.before,
                "after": a.after,
                "created_at": a.created_at.isoformat() if a.created_at else None,
            }
            for a in items
        ],
        "page": page,
        "size": size,
        "total": total,
    }
