from pydantic import BaseModel, Field

from app.models.user import UserRole


class RegisterRequest(BaseModel):
    phone_number: str = Field(pattern=r"^\+243[0-9]{9}$")
    password: str = Field(min_length=8, max_length=128)
    role: UserRole = UserRole.MEMBER
    member_id: str | None = None


class LoginRequest(BaseModel):
    phone_number: str = Field(pattern=r"^\+243[0-9]{9}$")
    password: str = Field(min_length=1, max_length=128)


class RefreshRequest(BaseModel):
    refresh_token: str


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class UserResponse(BaseModel):
    id: str
    phone_number: str
    role: UserRole
    member_id: str | None = None
    is_active: bool
