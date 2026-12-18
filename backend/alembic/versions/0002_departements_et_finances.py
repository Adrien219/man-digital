"""Départements, dons et opérations de trésorerie (T1.6, T2.1 partiel, T3.1 partiel)

Revision ID: 0002
Revises: 0001
Create Date: 2026-12-16
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0002"
down_revision: str | None = "0001"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

UUID_DEFAULT = sa.text("gen_random_uuid()")
NOW = sa.text("now()")


def _id_column() -> sa.Column:
    return sa.Column("id", sa.Uuid(), server_default=UUID_DEFAULT, nullable=False)


def _timestamp_columns() -> list[sa.Column]:
    return [
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=NOW, nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=NOW, nullable=False),
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
    ]


def upgrade() -> None:
    op.create_table(
        "groups",
        _id_column(),
        sa.Column("name", sa.String(length=150), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("leader_member_id", sa.Uuid(), nullable=True),
        sa.Column("leader_user_id", sa.Uuid(), nullable=True),
        sa.Column("is_active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        *_timestamp_columns(),
        sa.ForeignKeyConstraint(
            ["leader_member_id"], ["members.id"], name=op.f("fk_groups_leader_member_id_members")
        ),
        sa.ForeignKeyConstraint(
            ["leader_user_id"], ["users.id"], name=op.f("fk_groups_leader_user_id_users")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_groups")),
    )
    op.create_index(
        "uq_groups_name_active",
        "groups",
        [sa.text("lower(name)")],
        unique=True,
        postgresql_where=sa.text("deleted_at IS NULL"),
    )

    op.create_table(
        "donations",
        _id_column(),
        sa.Column("donor_id", sa.Uuid(), nullable=True),
        sa.Column("donor_name", sa.String(length=200), nullable=True),
        sa.Column("amount", sa.Numeric(14, 2), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column("type", sa.String(length=20), nullable=False),
        sa.Column("status", sa.String(length=20), nullable=False),
        sa.Column("payment_method", sa.String(length=20), nullable=True),
        sa.Column("external_ref", sa.String(length=100), nullable=True),
        sa.Column("receipt_number", sa.String(length=50), nullable=True),
        sa.Column("notes", sa.Text(), nullable=True),
        *_timestamp_columns(),
        sa.CheckConstraint("amount > 0", name=op.f("ck_donations_amount_positive")),
        sa.CheckConstraint("currency IN ('USD', 'CDF')", name=op.f("ck_donations_currency_valid")),
        sa.CheckConstraint(
            "type IN ('dime', 'offrande', 'don_special', 'projet')",
            name=op.f("ck_donations_type_valid"),
        ),
        sa.CheckConstraint(
            "status IN ('initie', 'confirme', 'echoue')", name=op.f("ck_donations_status_valid")
        ),
        sa.CheckConstraint(
            "payment_method IN ('mpesa', 'orange_money', 'airtel_money', 'especes')",
            name=op.f("ck_donations_payment_method_valid"),
        ),
        sa.ForeignKeyConstraint(
            ["donor_id"], ["members.id"], name=op.f("fk_donations_donor_id_members")
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_donations")),
        sa.UniqueConstraint("receipt_number", name=op.f("uq_donations_receipt_number")),
    )
    op.create_index("ix_donations_donor_id", "donations", ["donor_id"])

    op.create_table(
        "financial_transactions",
        _id_column(),
        sa.Column("direction", sa.String(length=10), nullable=False),
        sa.Column("category", sa.String(length=100), nullable=False),
        sa.Column("amount", sa.Numeric(14, 2), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("reference", sa.String(length=100), nullable=True),
        sa.Column("source_donation_id", sa.Uuid(), nullable=True),
        sa.Column("department_id", sa.Uuid(), nullable=True),
        sa.Column("project_label", sa.String(length=150), nullable=True),
        sa.Column("recorded_by_user_id", sa.Uuid(), nullable=False),
        *_timestamp_columns(),
        sa.CheckConstraint("amount > 0", name=op.f("ck_financial_transactions_amount_positive")),
        sa.CheckConstraint(
            "currency IN ('USD', 'CDF')", name=op.f("ck_financial_transactions_currency_valid")
        ),
        sa.CheckConstraint(
            "direction IN ('entree', 'sortie')",
            name=op.f("ck_financial_transactions_direction_valid"),
        ),
        sa.CheckConstraint(
            "source_donation_id IS NULL OR direction = 'entree'",
            name=op.f("ck_financial_transactions_source_donation_entree"),
        ),
        sa.ForeignKeyConstraint(
            ["source_donation_id"],
            ["donations.id"],
            name=op.f("fk_financial_transactions_source_donation_id_donations"),
        ),
        sa.ForeignKeyConstraint(
            ["department_id"],
            ["groups.id"],
            name=op.f("fk_financial_transactions_department_id_groups"),
        ),
        sa.ForeignKeyConstraint(
            ["recorded_by_user_id"],
            ["users.id"],
            name=op.f("fk_financial_transactions_recorded_by_user_id_users"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_financial_transactions")),
    )
    op.create_index(
        "uq_financial_transactions_source_donation_active",
        "financial_transactions",
        ["source_donation_id"],
        unique=True,
        postgresql_where=sa.text("deleted_at IS NULL AND source_donation_id IS NOT NULL"),
    )


def downgrade() -> None:
    op.drop_table("financial_transactions")
    op.drop_table("donations")
    op.drop_table("groups")
