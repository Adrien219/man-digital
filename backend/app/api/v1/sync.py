from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User
from app.schemas.sync import SyncRequest, SyncResponse
from app.services import sync as sync_service

router = APIRouter(tags=["synchronisation"])


@router.post("/sync", response_model=SyncResponse)
def synchronize(
    payload: SyncRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> dict:
    return sync_service.synchronize(
        db,
        current_user=current_user,
        last_sync_at=payload.last_sync_at,
        operations=payload.operations,
    )
