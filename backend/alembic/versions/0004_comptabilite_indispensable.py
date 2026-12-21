"""Comptabilité indispensable : caisses, rubriques, bordereaux, dépenses, clôtures, change

Revision ID: 0004
Revises: 0003
Create Date: 2026-12-21

Crée aussi les rubriques par défaut (plan de comptes simplifié d'église) et les caisses
par défaut. Les opérations existantes reçoivent leur date comptable (date de saisie,
heure de Lubumbashi) ; elles restent sans caisse ni rubrique (« non affectées »).
"""

from collections.abc import Sequence

import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

from alembic import op

revision: str = "0004"
down_revision: str | None = "0003"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

# Copie figée des valeurs par défaut (une migration ne dépend pas du code applicatif).
DEFAULT_CATEGORIES: list[tuple[str, str, str, bool]] = [
    ("dime", "Dîmes", "entree", False),
    ("offrande", "Offrandes", "entree", False),
    ("action_graces", "Actions de grâce", "entree", False),
    ("premices", "Prémices", "entree", False),
    ("don_special", "Dons spéciaux", "entree", False),
    ("projet", "Dons pour projets et construction", "entree", False),
    ("evenement_recette", "Recettes d'événements", "entree", False),
    ("autre_recette", "Autres recettes", "entree", False),
    ("motivations", "Salaires et motivations", "sortie", False),
    ("loyer", "Loyer", "sortie", False),
    ("energie_eau", "Électricité et eau (SNEL, REGIDESO)", "sortie", False),
    ("transport", "Transport", "sortie", False),
    ("missions", "Missions et évangélisation", "sortie", False),
    ("aide_sociale", "Aide sociale", "sortie", False),
    ("entretien", "Entretien et réparations", "sortie", False),
    ("sono_instruments", "Sonorisation et instruments", "sortie", False),
    ("fournitures", "Fournitures de bureau", "sortie", False),
    ("communication", "Communication et internet", "sortie", False),
    ("evenement_depense", "Organisation d'événements", "sortie", False),
    ("reversement", "Reversements (église mère, mission)", "sortie", False),
    ("autre_depense", "Autres dépenses", "sortie", False),
    ("transfert_entrant", "Transfert reçu d'une autre caisse", "entree", True),
    ("transfert_sortant", "Transfert vers une autre caisse", "sortie", True),
    ("frais_operateur", "Frais d'opérateur Mobile Money", "sortie", True),
]

DEFAULT_ACCOUNT_KINDS: list[tuple[str, str]] = [
    ("especes", "Caisse espèces"),
    ("mpesa", "M-Pesa"),
    ("orange_money", "Orange Money"),
    ("airtel_money", "Airtel Money"),
    ("banque", "Banque"),
]


def upgrade() -> None:
    op.create_table(
        "accounting_categories",
        sa.Column("code", sa.String(length=50), nullable=False),
        sa.Column("label", sa.String(length=100), nullable=False),
        sa.Column("direction", sa.String(length=10), nullable=False),
        sa.Column("is_system", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("is_active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.Column("sort_order", sa.Integer(), server_default=sa.text("100"), nullable=False),
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint(
            "direction IN ('entree', 'sortie')",
            name=op.f("ck_accounting_categories_direction_valid"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_accounting_categories")),
        sa.UniqueConstraint("code", name="uq_accounting_categories_code"),
    )
    op.create_table(
        "cash_accounts",
        sa.Column("name", sa.String(length=100), nullable=False),
        sa.Column("kind", sa.String(length=20), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column(
            "opening_balance",
            sa.Numeric(precision=14, scale=2),
            server_default=sa.text("0"),
            nullable=False,
        ),
        sa.Column("is_active", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint(
            "currency IN ('USD', 'CDF')", name=op.f("ck_cash_accounts_currency_valid")
        ),
        sa.CheckConstraint(
            "kind IN ('especes', 'mpesa', 'orange_money', 'airtel_money', 'banque')",
            name=op.f("ck_cash_accounts_kind_valid"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_cash_accounts")),
    )
    op.create_index(
        "uq_cash_accounts_name_active",
        "cash_accounts",
        [sa.literal_column("lower(name)")],
        unique=True,
        postgresql_where=sa.text("deleted_at IS NULL"),
    )
    op.create_table(
        "receipt_sequences",
        sa.Column("year", sa.Integer(), autoincrement=False, nullable=False),
        sa.Column("last_number", sa.Integer(), nullable=False),
        sa.PrimaryKeyConstraint("year", name=op.f("pk_receipt_sequences")),
    )
    op.create_table(
        "accounting_periods",
        sa.Column("year", sa.Integer(), nullable=False),
        sa.Column("month", sa.Integer(), nullable=False),
        sa.Column("closed_by_user_id", sa.Uuid(), nullable=False),
        sa.Column(
            "closed_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False
        ),
        sa.Column("closing_balances", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.CheckConstraint(
            "month BETWEEN 1 AND 12", name=op.f("ck_accounting_periods_month_valid")
        ),
        sa.ForeignKeyConstraint(
            ["closed_by_user_id"],
            ["users.id"],
            name=op.f("fk_accounting_periods_closed_by_user_id_users"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_accounting_periods")),
        sa.UniqueConstraint("year", "month", name="uq_accounting_periods_year_month"),
    )
    op.create_table(
        "attachments",
        sa.Column("target_type", sa.String(length=20), nullable=False),
        sa.Column("target_id", sa.Uuid(), nullable=False),
        sa.Column("filename", sa.String(length=200), nullable=False),
        sa.Column("content_type", sa.String(length=100), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("storage_name", sa.String(length=100), nullable=False),
        sa.Column("uploaded_by_user_id", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.CheckConstraint(
            "target_type IN ('operation', 'depense', 'bordereau', 'releve')",
            name=op.f("ck_attachments_target_type_valid"),
        ),
        sa.CheckConstraint("size_bytes > 0", name=op.f("ck_attachments_size_positive")),
        sa.ForeignKeyConstraint(
            ["uploaded_by_user_id"],
            ["users.id"],
            name=op.f("fk_attachments_uploaded_by_user_id_users"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_attachments")),
        sa.UniqueConstraint("storage_name", name=op.f("uq_attachments_storage_name")),
    )
    op.create_index(
        "ix_attachments_target", "attachments", ["target_type", "target_id"], unique=False
    )
    op.create_table(
        "exchange_rates",
        sa.Column("rate_date", sa.Date(), nullable=False),
        sa.Column("cdf_per_usd", sa.Numeric(precision=14, scale=4), nullable=False),
        sa.Column("source", sa.String(length=100), nullable=True),
        sa.Column("recorded_by_user_id", sa.Uuid(), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.CheckConstraint("cdf_per_usd > 0", name=op.f("ck_exchange_rates_rate_positive")),
        sa.ForeignKeyConstraint(
            ["recorded_by_user_id"],
            ["users.id"],
            name=op.f("fk_exchange_rates_recorded_by_user_id_users"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_exchange_rates")),
        sa.UniqueConstraint("rate_date", name="uq_exchange_rates_rate_date"),
    )
    op.create_table(
        "offering_count_sheets",
        sa.Column("service_date", sa.Date(), nullable=False),
        sa.Column("service_label", sa.String(length=150), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column("cash_account_id", sa.Uuid(), nullable=False),
        sa.Column("denominations", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("lines", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("first_counter_user_id", sa.Uuid(), nullable=False),
        sa.Column("first_count_total", sa.Numeric(precision=14, scale=2), nullable=False),
        sa.Column("second_counter_user_id", sa.Uuid(), nullable=True),
        sa.Column("second_count_total", sa.Numeric(precision=14, scale=2), nullable=True),
        sa.Column("second_counted_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("status", sa.String(length=30), nullable=False),
        sa.Column("discrepancy_comment", sa.Text(), nullable=True),
        sa.Column("posted_by_user_id", sa.Uuid(), nullable=True),
        sa.Column("posted_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint(
            "currency IN ('USD', 'CDF')", name=op.f("ck_offering_count_sheets_currency_valid")
        ),
        sa.CheckConstraint(
            "status IN ('en_attente_second_comptage', 'concordant', 'ecart', 'comptabilise')",
            name=op.f("ck_offering_count_sheets_status_valid"),
        ),
        sa.CheckConstraint(
            "second_counter_user_id IS NULL OR second_counter_user_id <> first_counter_user_id",
            name=op.f("ck_offering_count_sheets_counters_distinct"),
        ),
        sa.ForeignKeyConstraint(
            ["cash_account_id"],
            ["cash_accounts.id"],
            name=op.f("fk_offering_count_sheets_cash_account_id_cash_accounts"),
        ),
        sa.ForeignKeyConstraint(
            ["first_counter_user_id"],
            ["users.id"],
            name=op.f("fk_offering_count_sheets_first_counter_user_id_users"),
        ),
        sa.ForeignKeyConstraint(
            ["posted_by_user_id"],
            ["users.id"],
            name=op.f("fk_offering_count_sheets_posted_by_user_id_users"),
        ),
        sa.ForeignKeyConstraint(
            ["second_counter_user_id"],
            ["users.id"],
            name=op.f("fk_offering_count_sheets_second_counter_user_id_users"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_offering_count_sheets")),
    )
    op.create_index(
        "ix_offering_count_sheets_service_date",
        "offering_count_sheets",
        ["service_date"],
        unique=False,
    )
    op.create_table(
        "expense_requests",
        sa.Column("requested_by_user_id", sa.Uuid(), nullable=False),
        sa.Column("department_id", sa.Uuid(), nullable=True),
        sa.Column("category_id", sa.Uuid(), nullable=False),
        sa.Column("amount", sa.Numeric(precision=14, scale=2), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("status", sa.String(length=20), nullable=False),
        sa.Column("decided_by_user_id", sa.Uuid(), nullable=True),
        sa.Column("decided_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("decision_comment", sa.Text(), nullable=True),
        sa.Column("paid_by_user_id", sa.Uuid(), nullable=True),
        sa.Column("paid_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("transaction_id", sa.Uuid(), nullable=True),
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint(
            "currency IN ('USD', 'CDF')", name=op.f("ck_expense_requests_currency_valid")
        ),
        sa.CheckConstraint(
            "status IN ('soumise', 'approuvee', 'rejetee', 'payee', 'annulee')",
            name=op.f("ck_expense_requests_status_valid"),
        ),
        sa.CheckConstraint("amount > 0", name=op.f("ck_expense_requests_amount_positive")),
        sa.ForeignKeyConstraint(
            ["category_id"],
            ["accounting_categories.id"],
            name=op.f("fk_expense_requests_category_id_accounting_categories"),
        ),
        sa.ForeignKeyConstraint(
            ["decided_by_user_id"],
            ["users.id"],
            name=op.f("fk_expense_requests_decided_by_user_id_users"),
        ),
        sa.ForeignKeyConstraint(
            ["department_id"], ["groups.id"], name=op.f("fk_expense_requests_department_id_groups")
        ),
        sa.ForeignKeyConstraint(
            ["paid_by_user_id"],
            ["users.id"],
            name=op.f("fk_expense_requests_paid_by_user_id_users"),
        ),
        sa.ForeignKeyConstraint(
            ["requested_by_user_id"],
            ["users.id"],
            name=op.f("fk_expense_requests_requested_by_user_id_users"),
        ),
        sa.ForeignKeyConstraint(
            ["transaction_id"],
            ["financial_transactions.id"],
            name=op.f("fk_expense_requests_transaction_id_financial_transactions"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_expense_requests")),
    )
    op.create_index("ix_expense_requests_status", "expense_requests", ["status"], unique=False)
    op.create_table(
        "mobile_money_statements",
        sa.Column("cash_account_id", sa.Uuid(), nullable=False),
        sa.Column("period_start", sa.Date(), nullable=False),
        sa.Column("period_end", sa.Date(), nullable=False),
        sa.Column("lines", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("recorded_by_user_id", sa.Uuid(), nullable=False),
        sa.Column("fees_transaction_id", sa.Uuid(), nullable=True),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.CheckConstraint(
            "period_end >= period_start", name=op.f("ck_mobile_money_statements_period_valid")
        ),
        sa.ForeignKeyConstraint(
            ["cash_account_id"],
            ["cash_accounts.id"],
            name=op.f("fk_mobile_money_statements_cash_account_id_cash_accounts"),
        ),
        sa.ForeignKeyConstraint(
            ["fees_transaction_id"],
            ["financial_transactions.id"],
            name=op.f("fk_mobile_money_statements_fees_transaction_id_financial_transactions"),
        ),
        sa.ForeignKeyConstraint(
            ["recorded_by_user_id"],
            ["users.id"],
            name=op.f("fk_mobile_money_statements_recorded_by_user_id_users"),
        ),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_mobile_money_statements")),
    )
    op.add_column("financial_transactions", sa.Column("cash_account_id", sa.Uuid(), nullable=True))
    op.add_column("financial_transactions", sa.Column("category_id", sa.Uuid(), nullable=True))
    op.add_column(
        "financial_transactions",
        sa.Column(
            "operation_date", sa.Date(), server_default=sa.text("CURRENT_DATE"), nullable=False
        ),
    )
    op.add_column(
        "financial_transactions", sa.Column("reverses_transaction_id", sa.Uuid(), nullable=True)
    )
    op.add_column(
        "financial_transactions", sa.Column("transfer_group_id", sa.Uuid(), nullable=True)
    )
    op.add_column(
        "financial_transactions",
        sa.Column("exchange_rate", sa.Numeric(precision=14, scale=4), nullable=True),
    )
    op.add_column("financial_transactions", sa.Column("count_sheet_id", sa.Uuid(), nullable=True))
    op.create_index(
        "ix_financial_transactions_cash_account_id",
        "financial_transactions",
        ["cash_account_id"],
        unique=False,
    )
    op.create_index(
        "ix_financial_transactions_operation_date",
        "financial_transactions",
        ["operation_date"],
        unique=False,
    )
    op.create_index(
        "uq_financial_transactions_reverses_active",
        "financial_transactions",
        ["reverses_transaction_id"],
        unique=True,
        postgresql_where=sa.text("deleted_at IS NULL AND reverses_transaction_id IS NOT NULL"),
    )
    op.create_foreign_key(
        op.f("fk_financial_transactions_count_sheet_id_offering_count_sheets"),
        "financial_transactions",
        "offering_count_sheets",
        ["count_sheet_id"],
        ["id"],
    )
    op.create_foreign_key(
        op.f("fk_financial_transactions_reverses_transaction_id_financial_transactions"),
        "financial_transactions",
        "financial_transactions",
        ["reverses_transaction_id"],
        ["id"],
    )
    op.create_foreign_key(
        op.f("fk_financial_transactions_cash_account_id_cash_accounts"),
        "financial_transactions",
        "cash_accounts",
        ["cash_account_id"],
        ["id"],
    )
    op.create_foreign_key(
        op.f("fk_financial_transactions_category_id_accounting_categories"),
        "financial_transactions",
        "accounting_categories",
        ["category_id"],
        ["id"],
    )
    op.create_check_constraint(
        op.f("ck_financial_transactions_exchange_rate_positive"),
        "financial_transactions",
        "exchange_rate IS NULL OR exchange_rate > 0",
    )
    op.execute(
        "UPDATE financial_transactions "
        "SET operation_date = (created_at AT TIME ZONE 'Africa/Lubumbashi')::date"
    )
    _seed()


def _seed() -> None:
    categories = sa.table(
        "accounting_categories",
        sa.column("code", sa.String),
        sa.column("label", sa.String),
        sa.column("direction", sa.String),
        sa.column("is_system", sa.Boolean),
        sa.column("sort_order", sa.Integer),
    )
    op.bulk_insert(
        categories,
        [
            {
                "code": code,
                "label": label,
                "direction": direction,
                "is_system": system,
                "sort_order": index * 10,
            }
            for index, (code, label, direction, system) in enumerate(DEFAULT_CATEGORIES)
        ],
    )
    accounts = sa.table(
        "cash_accounts",
        sa.column("name", sa.String),
        sa.column("kind", sa.String),
        sa.column("currency", sa.String),
    )
    op.bulk_insert(
        accounts,
        [
            {"name": f"{label} {currency}", "kind": kind, "currency": currency}
            for kind, label in DEFAULT_ACCOUNT_KINDS
            for currency in ("USD", "CDF")
        ],
    )


def downgrade() -> None:
    op.drop_constraint(
        op.f("ck_financial_transactions_exchange_rate_positive"),
        "financial_transactions",
        type_="check",
    )
    op.drop_constraint(
        op.f("fk_financial_transactions_category_id_accounting_categories"),
        "financial_transactions",
        type_="foreignkey",
    )
    op.drop_constraint(
        op.f("fk_financial_transactions_cash_account_id_cash_accounts"),
        "financial_transactions",
        type_="foreignkey",
    )
    op.drop_constraint(
        op.f("fk_financial_transactions_reverses_transaction_id_financial_transactions"),
        "financial_transactions",
        type_="foreignkey",
    )
    op.drop_constraint(
        op.f("fk_financial_transactions_count_sheet_id_offering_count_sheets"),
        "financial_transactions",
        type_="foreignkey",
    )
    op.drop_index(
        "uq_financial_transactions_reverses_active",
        table_name="financial_transactions",
        postgresql_where=sa.text("deleted_at IS NULL AND reverses_transaction_id IS NOT NULL"),
    )
    op.drop_index("ix_financial_transactions_operation_date", table_name="financial_transactions")
    op.drop_index("ix_financial_transactions_cash_account_id", table_name="financial_transactions")
    op.drop_column("financial_transactions", "count_sheet_id")
    op.drop_column("financial_transactions", "exchange_rate")
    op.drop_column("financial_transactions", "transfer_group_id")
    op.drop_column("financial_transactions", "reverses_transaction_id")
    op.drop_column("financial_transactions", "operation_date")
    op.drop_column("financial_transactions", "category_id")
    op.drop_column("financial_transactions", "cash_account_id")
    op.drop_table("mobile_money_statements")
    op.drop_index("ix_expense_requests_status", table_name="expense_requests")
    op.drop_table("expense_requests")
    op.drop_index("ix_offering_count_sheets_service_date", table_name="offering_count_sheets")
    op.drop_table("offering_count_sheets")
    op.drop_table("exchange_rates")
    op.drop_index("ix_attachments_target", table_name="attachments")
    op.drop_table("attachments")
    op.drop_table("accounting_periods")
    op.drop_table("receipt_sequences")
    op.drop_index(
        "uq_cash_accounts_name_active",
        table_name="cash_accounts",
        postgresql_where=sa.text("deleted_at IS NULL"),
    )
    op.drop_table("cash_accounts")
    op.drop_table("accounting_categories")
