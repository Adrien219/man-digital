import uuid

from sqlalchemy import Boolean, ForeignKey, Index, String, Text, Uuid, func, text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, SoftDeleteMixin, TimestampMixin, UUIDPrimaryKeyMixin


class Group(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    """Département ou ministère de l'église."""

    __tablename__ = "groups"

    name: Mapped[str] = mapped_column(String(150))
    description: Mapped[str | None] = mapped_column(Text, default=None)
    leader_member_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("members.id"), default=None
    )
    leader_user_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid, ForeignKey("users.id"), default=None
    )
    is_active: Mapped[bool] = mapped_column(Boolean, server_default=text("true"), default=True)


class GroupMembership(UUIDPrimaryKeyMixin, TimestampMixin, SoftDeleteMixin, Base):
    """Appartenance d'un membre à un département."""

    __tablename__ = "group_memberships"
    __table_args__ = (
        Index("ix_group_memberships_member_id", "member_id"),
        Index(
            "uq_group_memberships_active",
            "group_id",
            "member_id",
            unique=True,
            postgresql_where=text("deleted_at IS NULL"),
        ),
    )

    group_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("groups.id"))
    member_id: Mapped[uuid.UUID] = mapped_column(Uuid, ForeignKey("members.id"))


Index(
    "uq_groups_name_active",
    func.lower(Group.name),
    unique=True,
    postgresql_where=text("deleted_at IS NULL"),
)
