from datetime import date

from pydantic import BaseModel, Field

from app.models.member import MemberStatus


class FamilyCreate(BaseModel):
    name: str = Field(min_length=1, max_length=150)
    head_member_id: str | None = None
    address: str | None = None
    campus_id: str | None = None


class FamilyUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=150)
    head_member_id: str | None = None
    address: str | None = None
    campus_id: str | None = None


class FamilyResponse(BaseModel):
    id: str
    name: str
    head_member_id: str | None = None
    address: str | None = None
    campus_id: str | None = None


class MemberCreate(BaseModel):
    family_id: str | None = None
    first_name: str = Field(min_length=1, max_length=100)
    last_name: str = Field(min_length=1, max_length=100)
    phone_number: str | None = Field(default=None, pattern=r"^\+243[0-9]{9}$")
    email: str | None = None
    date_of_birth: date | None = None
    marriage_date: date | None = None
    status: MemberStatus
    photo_url: str | None = None
    campus_id: str | None = None


class MemberUpdate(BaseModel):
    family_id: str | None = None
    first_name: str | None = Field(default=None, min_length=1, max_length=100)
    last_name: str | None = Field(default=None, min_length=1, max_length=100)
    phone_number: str | None = Field(default=None, pattern=r"^\+243[0-9]{9}$")
    email: str | None = None
    date_of_birth: date | None = None
    marriage_date: date | None = None
    status: MemberStatus | None = None
    photo_url: str | None = None
    campus_id: str | None = None


class MemberResponse(BaseModel):
    id: str
    family_id: str | None = None
    first_name: str
    last_name: str
    phone_number: str | None = None
    email: str | None = None
    date_of_birth: date | None = None
    marriage_date: date | None = None
    status: MemberStatus
    photo_url: str | None = None
    campus_id: str | None = None


class PaginatedMembers(BaseModel):
    items: list[MemberResponse]
    page: int
    size: int
    total: int
