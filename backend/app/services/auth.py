from __future__ import annotations

import uuid
from dataclasses import dataclass

from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_password,
    verify_password,
)
from app.models.audit import AuditLog
from app.models.user import User, UserRole


@dataclass
class AuthTokens:
    access_token: str
    refresh_token: str


def _user_to_response(user: User) -> dict:
    return {
        "id": str(user.id),
        "phone_number": user.phone_number,
        "role": user.role,
        "member_id": str(user.member_id) if user.member_id else None,
        "is_active": user.is_active,
    }


def register_user(
    db: Session,
    *,
    phone_number: str,
    password: str,
) -> dict:
    """Crée un compte depuis l'inscription publique, toujours avec le rôle `member`."""
    existing = db.execute(
        select(User).where(User.phone_number == phone_number)
    ).scalar_one_or_none()
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Ce numéro de téléphone est déjà utilisé.",
        )
    user = User(
        phone_number=phone_number,
        password_hash=hash_password(password),
        role=UserRole.MEMBER.value,
        is_active=True,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return _user_to_response(user)


def create_first_super_admin(db: Session, *, phone_number: str, password: str) -> dict:
    """Crée le premier super administrateur ; refuse s'il en existe déjà un."""
    existing_admin = db.execute(
        select(User.id).where(User.role == UserRole.SUPER_ADMIN.value).limit(1)
    ).scalar_one_or_none()
    if existing_admin:
        raise ValueError("Un super administrateur existe déjà.")
    existing_phone = db.execute(
        select(User.id).where(User.phone_number == phone_number)
    ).scalar_one_or_none()
    if existing_phone:
        raise ValueError("Ce numéro de téléphone est déjà utilisé.")
    user = User(
        phone_number=phone_number,
        password_hash=hash_password(password),
        role=UserRole.SUPER_ADMIN.value,
        is_active=True,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return _user_to_response(user)


def authenticate_user(db: Session, *, phone_number: str, password: str) -> AuthTokens:
    user = db.execute(select(User).where(User.phone_number == phone_number)).scalar_one_or_none()
    if not user or not user.is_active or not verify_password(password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Numéro de téléphone ou mot de passe incorrect.",
        )
    return AuthTokens(
        access_token=create_access_token(subject=str(user.id), role=user.role),
        refresh_token=create_refresh_token(subject=str(user.id), role=user.role),
    )


def refresh_tokens(db: Session, *, refresh_token: str) -> AuthTokens:
    try:
        payload = decode_token(refresh_token, expected_type="refresh")
    except Exception as exc:  # noqa: BLE001
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Jeton de rafraîchissement invalide ou expiré.",
        ) from exc
    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Jeton invalide.")
    user = db.get(User, uuid.UUID(str(user_id)))
    if not user or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Utilisateur inactif ou introuvable.",
        )
    return AuthTokens(
        access_token=create_access_token(subject=str(user.id), role=user.role),
        refresh_token=create_refresh_token(subject=str(user.id), role=user.role),
    )


def change_password(db: Session, *, user: User, current_password: str, new_password: str) -> None:
    if not verify_password(current_password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Le mot de passe actuel est incorrect.",
        )
    user.password_hash = hash_password(new_password)
    db.add(
        AuditLog(
            user_id=user.id,
            action="change_password",
            table_name=User.__tablename__,
            entity_id=user.id,
        )
    )
    db.commit()


def list_super_admin_phones(db: Session) -> list[str]:
    """Numéros des super administrateurs actifs, du plus ancien au plus récent."""
    stmt = (
        select(User.phone_number)
        .where(User.role == UserRole.SUPER_ADMIN.value, User.is_active.is_(True))
        .order_by(User.created_at)
    )
    return list(db.execute(stmt).scalars())


def reset_password(db: Session, *, phone_number: str, new_password: str) -> None:
    """Redéfinit un mot de passe oublié (commande serveur uniquement, aucune route API)."""
    user = db.execute(select(User).where(User.phone_number == phone_number)).scalar_one_or_none()
    if not user:
        raise ValueError("Aucun compte n'utilise ce numéro de téléphone.")
    if not user.is_active:
        raise ValueError("Ce compte est désactivé.")
    user.password_hash = hash_password(new_password)
    db.add(
        AuditLog(
            user_id=None,
            action="change_password",
            table_name=User.__tablename__,
            entity_id=user.id,
        )
    )
    db.commit()
