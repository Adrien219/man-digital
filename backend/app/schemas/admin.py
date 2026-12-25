import uuid

from pydantic import BaseModel, Field


class AdminUserCreate(BaseModel):
    phone_number: str = Field(pattern=r"^\+243[0-9]{9}$")
    password: str = Field(min_length=8, max_length=128)
    role: str
    is_active: bool = True
    member_id: uuid.UUID | None = None


class AdminUserUpdate(BaseModel):
    """Seuls les champs présents dans la requête sont modifiés."""

    phone_number: str | None = Field(default=None, pattern=r"^\+243[0-9]{9}$")
    password: str | None = Field(default=None, min_length=8, max_length=128)
    # `null` détache le compte de sa fiche membre.
    member_id: uuid.UUID | None = None
    role: str | None = None
    is_active: bool | None = None
