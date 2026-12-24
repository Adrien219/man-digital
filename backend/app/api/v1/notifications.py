from typing import Any

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User
from app.schemas.notifications import TodoItem
from app.services import notifications

router = APIRouter(prefix="/notifications", tags=["notifications"])


@router.get("/a-faire", response_model=list[TodoItem])
def list_todo(db: Session = Depends(get_db), user: User = Depends(get_current_user)) -> Any:
    return notifications.todo_items(db, user=user)
