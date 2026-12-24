from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user, require_role
from app.db.session import get_db
from app.models.user import User, UserRole
from app.schemas.admin import AdminUserCreate, AdminUserUpdate
from app.services import admin as admin_service

router = APIRouter(prefix="/admin", tags=["administration"])


@router.get("/ping")
def admin_ping(current_user: User = Depends(require_role(UserRole.SUPER_ADMIN, UserRole.PASTOR))):
    return {"status": "ok", "role": current_user.role}


@router.get("/me")
def me(current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    member_id = current_user.member_id
    names = admin_service.member_names(db, [member_id] if member_id else [])
    return {
        "id": str(current_user.id),
        "phone_number": current_user.phone_number,
        "role": current_user.role,
        "member_id": str(member_id) if member_id else None,
        "display_name": names.get(member_id) if member_id else None,
    }


@router.get("/users")
def list_users(
    page: int = Query(1, ge=1),
    size: int = Query(50, ge=1, le=100),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return admin_service.list_users(db, current_user=current_user, page=page, size=size)


@router.post("/users", status_code=201)
def create_user(
    payload: AdminUserCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return admin_service.create_user(
        db,
        current_user=current_user,
        phone_number=payload.phone_number,
        password=payload.password,
        role=payload.role,
        is_active=payload.is_active,
        member_id=payload.member_id,
    )


@router.patch("/users/{user_id}")
def update_user(
    user_id: str,
    payload: AdminUserUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return admin_service.update_user(
        db,
        current_user=current_user,
        user_id=user_id,
        changes=payload.model_dump(exclude_unset=True),
    )


@router.get("/audit-logs")
def list_audit_logs(
    page: int = Query(1, ge=1),
    size: int = Query(50, ge=1, le=100),
    table_name: str | None = Query(None, max_length=64),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return admin_service.list_audit_logs(
        db, current_user=current_user, page=page, size=size, table_name=table_name
    )
