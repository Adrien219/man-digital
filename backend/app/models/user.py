import uuid
from enum import StrEnum

from sqlalchemy import Boolean, CheckConstraint, ForeignKey, String, Uuid, text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDPrimaryKeyMixin, in_list_check


class UserRole(StrEnum):
    SUPER_ADMIN = "super_admin"
    PASTOR = "pastor"
    TREASURER = "treasurer"
    SECRETARY = "secretary"
    DEPARTMENT_LEADER = "department_leader"
    MEMBER = "member"
    VISITOR = "visitor"


PHONE_FORMAT_CHECK = r"phone_number ~ '^\+243[0-9]{9}$'"


class User(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    __tablename__ = "users"
    __table_args__ = (
        CheckConstraint(in_list_check("role", UserRole), name="role_valid"),
        CheckConstraint(PHONE_FORMAT_CHECK, name="phone_format"),
    )

    phone_number: Mapped[str] = mapped_column(String(20), unique=True)
    password_hash: Mapped[str] = mapped_column(String(255))
    role: Mapped[str] = mapped_column(String(30))
    member_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("members.id"), unique=True, default=None
    )
    is_active: Mapped[bool] = mapped_column(Boolean, server_default=text("true"), default=True)
