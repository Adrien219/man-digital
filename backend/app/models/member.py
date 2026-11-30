import uuid
from datetime import date
from enum import StrEnum

from sqlalchemy import CheckConstraint, Date, ForeignKey, Index, String, Text, Uuid, text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, SoftDeleteMixin, TimestampMixin, UUIDPrimaryKeyMixin, in_list_check


class MemberStatus(StrEnum):
    MEMBRE_BAPTISE = "membre_baptise"
    CONVERTI = "converti"
    VISITEUR = "visiteur"


class Family(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    __tablename__ = "families"

    name: Mapped[str] = mapped_column(String(150))
    head_member_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid,
        ForeignKey("members.id", use_alter=True, name="fk_families_head_member_id_members"),
        default=None,
    )
    address: Mapped[str | None] = mapped_column(Text, default=None)
    campus_id: Mapped[uuid.UUID | None] = mapped_column(Uuid, default=None)


class Member(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    __tablename__ = "members"
    __table_args__ = (
        CheckConstraint(in_list_check("status", MemberStatus), name="status_valid"),
        Index("ix_members_family_id", "family_id"),
        Index(
            "uq_members_phone_active",
            "phone_number",
            unique=True,
            postgresql_where=text("deleted_at IS NULL AND phone_number IS NOT NULL"),
        ),
    )

    family_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("families.id"), default=None
    )
    first_name: Mapped[str] = mapped_column(String(100))
    last_name: Mapped[str] = mapped_column(String(100))
    phone_number: Mapped[str | None] = mapped_column(String(20), default=None)
    email: Mapped[str | None] = mapped_column(String(255), default=None)
    date_of_birth: Mapped[date | None] = mapped_column(Date, default=None)
    marriage_date: Mapped[date | None] = mapped_column(Date, default=None)
    status: Mapped[str] = mapped_column(String(20))
    photo_url: Mapped[str | None] = mapped_column(String(500), default=None)
    campus_id: Mapped[uuid.UUID | None] = mapped_column(Uuid, default=None)
