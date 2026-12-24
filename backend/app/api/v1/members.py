from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User
from app.schemas.members import (
    FamilyCreate,
    FamilyResponse,
    FamilyUpdate,
    MemberCreate,
    MemberResponse,
    MemberUpdate,
    PaginatedMembers,
)
from app.services import members as members_service

router = APIRouter(tags=["membres"])


@router.post("/members", response_model=MemberResponse, status_code=201)
def create_member(
    payload: MemberCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return members_service.create_member(db, data=payload.model_dump(), current_user=current_user)


@router.get("/members", response_model=PaginatedMembers)
def list_members(
    q: str | None = None,
    page: int = Query(1, ge=1),
    size: int = Query(20, ge=1, le=100),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return members_service.list_members(db, q=q, page=page, size=size, current_user=current_user)


@router.get("/members/{member_id}", response_model=MemberResponse)
def get_member(
    member_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return members_service.get_member(db, member_id=member_id, current_user=current_user)


@router.patch("/members/{member_id}", response_model=MemberResponse)
def update_member(
    member_id: str,
    payload: MemberUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = payload.model_dump(exclude_unset=True)
    return members_service.update_member(
        db,
        member_id=member_id,
        data=data,
        current_user=current_user,
    )


@router.delete("/members/{member_id}", status_code=204)
def delete_member(
    member_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    members_service.soft_delete_member(db, member_id=member_id, current_user=current_user)
    return None


@router.post("/families", response_model=FamilyResponse, status_code=201)
def create_family(
    payload: FamilyCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return members_service.create_family(db, data=payload.model_dump(), current_user=current_user)


@router.get("/families", response_model=dict)
def list_families(
    page: int = Query(1, ge=1),
    size: int = Query(20, ge=1, le=100),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return members_service.list_families(db, page=page, size=size, current_user=current_user)


@router.get("/families/{family_id}", response_model=FamilyResponse)
def get_family(
    family_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return members_service.get_family(db, family_id=family_id, current_user=current_user)


@router.patch("/families/{family_id}", response_model=FamilyResponse)
def update_family(
    family_id: str,
    payload: FamilyUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = payload.model_dump(exclude_unset=True)
    return members_service.update_family(
        db,
        family_id=family_id,
        data=data,
        current_user=current_user,
    )


@router.delete("/families/{family_id}", status_code=204)
def delete_family(
    family_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    members_service.soft_delete_family(db, family_id=family_id, current_user=current_user)
    return None
