from __future__ import annotations

import uuid
from typing import Any

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.security import hash_password
from app.models.audit import AuditLog
from app.models.member import Member
from app.models.user import User, UserRole

ADMIN_ROLES = {UserRole.SUPER_ADMIN.value, UserRole.PASTOR.value}


def _ensure_admin(user: User) -> None:
    if user.role not in ADMIN_ROLES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Accès réservé aux administrateurs.",
        )


def _ensure_account_manager(user: User) -> None:
    """La gestion des comptes est réservée au super administrateur (ARCHITECTURE.md §5)."""
    if user.role != UserRole.SUPER_ADMIN.value:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Seul le super administrateur peut gérer les comptes.",
        )


def _user_to_dict(user: User) -> dict[str, Any]:
    return {
        "id": str(user.id),
        "phone_number": user.phone_number,
        "role": user.role,
        "member_id": str(user.member_id) if user.member_id else None,
        "is_active": user.is_active,
        "created_at": user.created_at.isoformat() if user.created_at else None,
    }


def member_names(db: Session, member_ids: list[uuid.UUID]) -> dict[uuid.UUID, str]:
    """Prénom et nom des fiches membres liées aux comptes, pour les afficher."""
    if not member_ids:
        return {}
    rows = db.execute(
        select(Member.id, Member.first_name, Member.last_name).where(Member.id.in_(member_ids))
    )
    return {row.id: f"{row.first_name} {row.last_name}".strip() for row in rows}


def _audit_user(
    db: Session,
    *,
    author: User | None,
    action: str,
    user: User,
    before: dict[str, Any] | None,
    password_changed: bool = False,
) -> None:
    """Trace l'écriture sur un compte, sans jamais journaliser le mot de passe."""
    after = _user_to_dict(user)
    if password_changed:
        after["password_changed"] = True
    db.add(
        AuditLog(
            user_id=author.id if author else None,
            action=action,
            table_name=User.__tablename__,
            entity_id=user.id,
            before=before,
            after=after,
        )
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
    names = member_names(db, [u.member_id for u in items if u.member_id])
    return {
        "items": [
            {**_user_to_dict(u), "display_name": names.get(u.member_id) if u.member_id else None}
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
    member_id: uuid.UUID | None = None,
) -> dict[str, Any]:
    _ensure_account_manager(current_user)
    if role not in {r.value for r in UserRole}:
        raise HTTPException(status_code=400, detail="Rôle invalide.")
    if member_id is not None:
        _ensure_free_member(db, member_id)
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
        member_id=member_id,
    )
    db.add(user)
    db.flush()
    db.refresh(user)
    _audit_user(db, author=current_user, action="create", user=user, before=None)
    db.commit()
    return _user_to_dict(user)


def _ensure_free_member(db: Session, member_id: uuid.UUID) -> None:
    """La fiche membre existe, n'est pas archivée et n'a pas déjà de compte."""
    member = db.get(Member, member_id)
    if member is None or member.deleted_at is not None:
        raise HTTPException(status_code=404, detail="Membre introuvable.")
    linked = db.execute(select(User.id).where(User.member_id == member_id)).first()
    if linked is not None:
        raise HTTPException(
            status_code=409,
            detail="Cette fiche membre est déjà liée à un autre compte.",
        )


def update_user(
    db: Session,
    *,
    current_user: User,
    user_id: str,
    changes: dict[str, Any],
) -> dict[str, Any]:
    _ensure_account_manager(current_user)
    try:
        uid = uuid.UUID(user_id)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail="Identifiant invalide.") from exc
    user = db.get(User, uid)
    if not user:
        raise HTTPException(status_code=404, detail="Utilisateur introuvable.")
    # `null` n'a de sens que pour détacher la fiche membre.
    changes = {k: v for k, v in changes.items() if v is not None or k == "member_id"}
    if "role" in changes and changes["role"] not in {r.value for r in UserRole}:
        raise HTTPException(status_code=400, detail="Rôle invalide.")
    if user.id == current_user.id and (
        changes.get("role", user.role) != user.role or changes.get("is_active") is False
    ):
        raise HTTPException(
            status_code=400,
            detail="Vous ne pouvez pas changer votre propre rôle ni désactiver votre compte.",
        )
    if changes.get("member_id") is not None:
        member = db.get(Member, changes["member_id"])
        if member is None or member.deleted_at is not None:
            raise HTTPException(status_code=404, detail="Membre introuvable.")
    before = _user_to_dict(user)
    password = changes.pop("password", None)
    if password is not None:
        user.password_hash = hash_password(password)
    for key, value in changes.items():
        setattr(user, key, value)
    try:
        db.flush()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Ce numéro ou cette fiche membre est déjà lié à un autre compte.",
        ) from exc
    _audit_user(
        db,
        author=current_user,
        action="update",
        user=user,
        before=before,
        password_changed=password is not None,
    )
    db.commit()
    return _user_to_dict(user)


def add_super_admin(db: Session, *, phone_number: str, password: str) -> None:
    """Ajoute un super administrateur (commande serveur uniquement, aucune route API)."""
    if db.execute(select(User.id).where(User.phone_number == phone_number)).first():
        raise ValueError("Ce numéro de téléphone est déjà utilisé par un compte.")
    user = User(
        phone_number=phone_number,
        password_hash=hash_password(password),
        role=UserRole.SUPER_ADMIN.value,
        is_active=True,
    )
    db.add(user)
    db.flush()
    db.refresh(user)
    _audit_user(db, author=None, action="create", user=user, before=None)
    db.commit()


def deactivate_super_admin(db: Session, *, phone_number: str) -> None:
    """Désactive un super administrateur, sans effacer le compte ni son historique."""
    # Verrou : deux désactivations simultanées ne doivent pas retirer les derniers comptes.
    stmt = (
        select(User)
        .where(User.role == UserRole.SUPER_ADMIN.value, User.is_active.is_(True))
        .order_by(User.id)
        .with_for_update()
    )
    active = {user.phone_number: user for user in db.execute(stmt).scalars()}
    user = active.get(phone_number)
    if user is None:
        raise ValueError("Aucun super administrateur actif n'utilise ce numéro.")
    if len(active) == 1:
        raise ValueError("C'est le dernier super administrateur actif : ajoutez-en un autre avant.")
    before = _user_to_dict(user)
    user.is_active = False
    _audit_user(db, author=None, action="update", user=user, before=before)
    db.commit()


def reactivate_super_admin(db: Session, *, phone_number: str) -> None:
    """Réactive un super administrateur désactivé, sans toucher à son mot de passe."""
    stmt = select(User).where(
        User.phone_number == phone_number,
        User.role == UserRole.SUPER_ADMIN.value,
        User.is_active.is_(False),
    )
    user = db.execute(stmt).scalar_one_or_none()
    if user is None:
        raise ValueError("Aucun super administrateur désactivé n'utilise ce numéro.")
    before = _user_to_dict(user)
    user.is_active = True
    _audit_user(db, author=None, action="update", user=user, before=before)
    db.commit()


def list_audit_logs(
    db: Session,
    *,
    current_user: User,
    page: int = 1,
    size: int = 50,
    table_name: str | None = None,
) -> dict[str, Any]:
    _ensure_admin(current_user)
    stmt = select(AuditLog, User.phone_number).outerjoin(User, User.id == AuditLog.user_id)
    if table_name:
        stmt = stmt.where(AuditLog.table_name == table_name)
    total = db.execute(select(func.count()).select_from(stmt.subquery())).scalar_one()
    rows = db.execute(
        stmt.order_by(AuditLog.created_at.desc()).offset((page - 1) * size).limit(size)
    ).all()
    return {
        "items": [
            {
                "id": str(a.id),
                "user_id": str(a.user_id) if a.user_id else None,
                "user_phone_number": phone,
                "action": a.action,
                "table_name": a.table_name,
                "entity_id": str(a.entity_id) if a.entity_id else None,
                "before": a.before,
                "after": a.after,
                "created_at": a.created_at.isoformat() if a.created_at else None,
            }
            for a, phone in rows
        ],
        "page": page,
        "size": size,
        "total": total,
    }
