from pydantic import BaseModel, Field


class AdminUserCreate(BaseModel):
    phone_number: str = Field(pattern=r"^\+243[0-9]{9}$")
    password: str = Field(min_length=8, max_length=128)
    role: str
    is_active: bool = True


class AdminUserUpdate(BaseModel):
    role: str | None = None
    is_active: bool | None = None
