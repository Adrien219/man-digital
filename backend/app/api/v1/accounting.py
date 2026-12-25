import uuid
from datetime import date
from typing import Any

from fastapi import APIRouter, Depends, Query
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.session import get_db
from app.models.accounting import AttachmentTarget, ExpenseStatus
from app.models.finance import TransactionDirection
from app.models.user import User
from app.schemas.accounting import (
    AttachmentCreate,
    AttachmentResponse,
    CashAccountChoice,
    CashAccountCreate,
    CashAccountResponse,
    CashAccountUpdate,
    CashAllResponse,
    CategoryCreate,
    CategoryResponse,
    CategoryUpdate,
    CountSheetCreate,
    CountSheetPost,
    CountSheetResponse,
    DonationCashing,
    ExchangeRateCreate,
    ExchangeRateResponse,
    ExpenseCreate,
    ExpenseDecision,
    ExpensePayment,
    ExpenseResponse,
    OperationCreate,
    OperationResponse,
    PaginatedOperations,
    PendingDonationResponse,
    PeriodClose,
    PeriodResponse,
    ReversalCreate,
    SecondCount,
    StatementCreate,
    StatementResponse,
    TransferCreate,
    TransferResponse,
)
from app.services.accounting import (
    attachments,
    closing,
    count_sheets,
    donations,
    expenses,
    ledger,
    receipts,
    reports,
    statements,
)

router = APIRouter(prefix="/comptabilite", tags=["comptabilité"])

Db = Depends(get_db)
CurrentUser = Depends(get_current_user)


# --- Caisses -------------------------------------------------------------------------


@router.get("/caisses", response_model=list[CashAccountResponse])
def list_accounts(db: Session = Db, user: User = CurrentUser) -> Any:
    return ledger.list_accounts(db, user=user)


@router.get("/caisses/choix", response_model=list[CashAccountChoice])
def list_account_choices(db: Session = Db, user: User = CurrentUser) -> Any:
    return ledger.list_account_choices(db, user=user)


@router.post("/caisses", response_model=CashAccountResponse, status_code=201)
def create_account(payload: CashAccountCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return ledger.create_account(db, user=user, data=payload.model_dump())


@router.patch("/caisses/{account_id}", response_model=CashAccountResponse)
def update_account(
    account_id: uuid.UUID, payload: CashAccountUpdate, db: Session = Db, user: User = CurrentUser
) -> Any:
    return ledger.update_account(
        db, user=user, account_id=account_id, data=payload.model_dump(exclude_unset=True)
    )


# --- Rubriques -----------------------------------------------------------------------


@router.get("/rubriques", response_model=list[CategoryResponse])
def list_categories(
    direction: TransactionDirection | None = None,
    inclure_inactives: bool = False,
    db: Session = Db,
    user: User = CurrentUser,
) -> Any:
    return ledger.list_categories(
        db,
        user=user,
        direction=direction.value if direction else None,
        include_inactive=inclure_inactives,
    )


@router.post("/rubriques", response_model=CategoryResponse, status_code=201)
def create_category(payload: CategoryCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return ledger.create_category(db, user=user, data=payload.model_dump())


@router.patch("/rubriques/{category_id}", response_model=CategoryResponse)
def update_category(
    category_id: uuid.UUID, payload: CategoryUpdate, db: Session = Db, user: User = CurrentUser
) -> Any:
    return ledger.update_category(
        db, user=user, category_id=category_id, data=payload.model_dump(exclude_unset=True)
    )


# --- Opérations, contre-écritures, transferts ----------------------------------------


@router.get("/operations", response_model=PaginatedOperations)
def list_operations(
    caisse: uuid.UUID | None = None,
    du: date | None = None,
    au: date | None = None,
    page: int = Query(1, ge=1),
    size: int = Query(50, ge=1, le=200),
    db: Session = Db,
    user: User = CurrentUser,
) -> Any:
    return ledger.list_operations(
        db, user=user, account_id=caisse, start=du, end=au, page=page, size=size
    )


@router.post("/operations", response_model=OperationResponse, status_code=201)
def create_operation(payload: OperationCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return ledger.create_operation(db, user=user, data=payload.model_dump())


@router.post(
    "/operations/{transaction_id}/contre-ecriture",
    response_model=OperationResponse,
    status_code=201,
)
def reverse_operation(
    transaction_id: uuid.UUID, payload: ReversalCreate, db: Session = Db, user: User = CurrentUser
) -> Any:
    return ledger.reverse_operation(
        db,
        user=user,
        transaction_id=transaction_id,
        reason=payload.reason,
        operation_date=payload.operation_date,
    )


# --- Dons à encaisser ----------------------------------------------------------------


@router.get("/dons-a-encaisser", response_model=list[PendingDonationResponse])
def list_pending_donations(db: Session = Db, user: User = CurrentUser) -> Any:
    return donations.list_pending(db, user=user)


@router.post("/dons-a-encaisser/{donation_id}", response_model=OperationResponse, status_code=201)
def cash_donation(
    donation_id: uuid.UUID, payload: DonationCashing, db: Session = Db, user: User = CurrentUser
) -> Any:
    return donations.cash_donation(
        db,
        user=user,
        donation_id=donation_id,
        cash_account_id=payload.cash_account_id,
        operation_date=payload.operation_date,
    )


@router.post("/dons-a-encaisser", response_model=CashAllResponse)
def cash_all_donations(db: Session = Db, user: User = CurrentUser) -> Any:
    return donations.cash_all_pending(db, user=user)


@router.post("/transferts", response_model=TransferResponse, status_code=201)
def create_transfer(payload: TransferCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return ledger.create_transfer(db, user=user, data=payload.model_dump())


# --- Taux de change ------------------------------------------------------------------


@router.get("/taux", response_model=list[ExchangeRateResponse])
def list_rates(
    limit: int = Query(30, ge=1, le=365), db: Session = Db, user: User = CurrentUser
) -> Any:
    return ledger.list_rates(db, user=user, limit=limit)


@router.post("/taux", response_model=ExchangeRateResponse, status_code=201)
def create_rate(payload: ExchangeRateCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return ledger.create_rate(db, user=user, data=payload.model_dump())


# --- Bordereaux de comptage ----------------------------------------------------------


@router.get("/bordereaux", response_model=list[CountSheetResponse])
def list_sheets(
    limit: int = Query(50, ge=1, le=200), db: Session = Db, user: User = CurrentUser
) -> Any:
    return count_sheets.list_sheets(db, user=user, limit=limit)


@router.post("/bordereaux", response_model=CountSheetResponse, status_code=201)
def create_sheet(payload: CountSheetCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return count_sheets.create_sheet(db, user=user, data=payload.model_dump())


@router.get("/bordereaux/{sheet_id}", response_model=CountSheetResponse)
def get_sheet(sheet_id: uuid.UUID, db: Session = Db, user: User = CurrentUser) -> Any:
    return count_sheets.get_sheet(db, user=user, sheet_id=sheet_id)


@router.post("/bordereaux/{sheet_id}/second-comptage", response_model=CountSheetResponse)
def second_count(
    sheet_id: uuid.UUID, payload: SecondCount, db: Session = Db, user: User = CurrentUser
) -> Any:
    return count_sheets.second_count(
        db, user=user, sheet_id=sheet_id, denominations=payload.denominations
    )


@router.post("/bordereaux/{sheet_id}/comptabiliser", response_model=CountSheetResponse)
def post_sheet(
    sheet_id: uuid.UUID, payload: CountSheetPost, db: Session = Db, user: User = CurrentUser
) -> Any:
    return count_sheets.post_sheet(
        db, user=user, sheet_id=sheet_id, discrepancy_comment=payload.discrepancy_comment
    )


# --- Dépenses ------------------------------------------------------------------------


@router.get("/depenses", response_model=list[ExpenseResponse])
def list_expenses(
    statut: ExpenseStatus | None = None,
    limit: int = Query(100, ge=1, le=500),
    db: Session = Db,
    user: User = CurrentUser,
) -> Any:
    return expenses.list_expenses(
        db, user=user, status=statut.value if statut else None, limit=limit
    )


@router.post("/depenses", response_model=ExpenseResponse, status_code=201)
def create_expense(payload: ExpenseCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return expenses.create_expense(db, user=user, data=payload.model_dump())


@router.get("/depenses/{expense_id}", response_model=ExpenseResponse)
def get_expense(expense_id: uuid.UUID, db: Session = Db, user: User = CurrentUser) -> Any:
    return expenses.get_expense(db, user=user, expense_id=expense_id)


@router.post("/depenses/{expense_id}/decision", response_model=ExpenseResponse)
def decide_expense(
    expense_id: uuid.UUID, payload: ExpenseDecision, db: Session = Db, user: User = CurrentUser
) -> Any:
    return expenses.decide_expense(
        db, user=user, expense_id=expense_id, approve=payload.approve, comment=payload.comment
    )


@router.post("/depenses/{expense_id}/payer", response_model=ExpenseResponse)
def pay_expense(
    expense_id: uuid.UUID, payload: ExpensePayment, db: Session = Db, user: User = CurrentUser
) -> Any:
    return expenses.pay_expense(db, user=user, expense_id=expense_id, data=payload.model_dump())


@router.post("/depenses/{expense_id}/annuler", response_model=ExpenseResponse)
def cancel_expense(expense_id: uuid.UUID, db: Session = Db, user: User = CurrentUser) -> Any:
    return expenses.cancel_expense(db, user=user, expense_id=expense_id)


# --- Justificatifs -------------------------------------------------------------------


@router.post("/justificatifs", response_model=AttachmentResponse, status_code=201)
def create_attachment(payload: AttachmentCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return attachments.create_attachment(db, user=user, data=payload.model_dump())


@router.get("/justificatifs", response_model=list[AttachmentResponse])
def list_attachments(
    cible: AttachmentTarget, cible_id: uuid.UUID, db: Session = Db, user: User = CurrentUser
) -> Any:
    return attachments.list_attachments(db, user=user, target_type=cible.value, target_id=cible_id)


@router.get("/justificatifs/{attachment_id}/fichier", response_class=FileResponse)
def download_attachment(
    attachment_id: uuid.UUID, db: Session = Db, user: User = CurrentUser
) -> FileResponse:
    path, attachment = attachments.attachment_file(db, user=user, attachment_id=attachment_id)
    return FileResponse(path, media_type=attachment.content_type, filename=attachment.filename)


# --- Clôtures ------------------------------------------------------------------------


@router.get("/clotures", response_model=list[PeriodResponse])
def list_periods(db: Session = Db, user: User = CurrentUser) -> Any:
    return closing.list_periods(db, user=user)


@router.post("/clotures", response_model=PeriodResponse, status_code=201)
def close_period(payload: PeriodClose, db: Session = Db, user: User = CurrentUser) -> Any:
    return closing.close_period(
        db, user=user, year=payload.year, month=payload.month, notes=payload.notes
    )


# --- Relevés Mobile Money ------------------------------------------------------------


@router.get("/releves", response_model=list[StatementResponse])
def list_statements(
    limit: int = Query(50, ge=1, le=200), db: Session = Db, user: User = CurrentUser
) -> Any:
    return statements.list_statements(db, user=user, limit=limit)


@router.post("/releves", response_model=StatementResponse, status_code=201)
def create_statement(payload: StatementCreate, db: Session = Db, user: User = CurrentUser) -> Any:
    return statements.create_statement(db, user=user, data=payload.model_dump())


@router.get("/releves/{statement_id}/rapprochement")
def reconcile(statement_id: uuid.UUID, db: Session = Db, user: User = CurrentUser) -> Any:
    return statements.reconcile(db, user=user, statement_id=statement_id)


@router.post("/releves/{statement_id}/frais", response_model=StatementResponse)
def record_fees(statement_id: uuid.UUID, db: Session = Db, user: User = CurrentUser) -> Any:
    return statements.record_fees(db, user=user, statement_id=statement_id)


# --- Rapports et attestations --------------------------------------------------------


@router.get("/rapports/mensuel")
def monthly_report(
    annee: int = Query(ge=2000, le=2100),
    mois: int = Query(ge=1, le=12),
    db: Session = Db,
    user: User = CurrentUser,
) -> Any:
    return reports.monthly_report(db, user=user, year=annee, month=mois)


@router.get("/attestations/donateurs")
def list_donors(
    annee: int = Query(ge=2000, le=2100), db: Session = Db, user: User = CurrentUser
) -> Any:
    return receipts.list_donors(db, user=user, year=annee)


@router.get("/attestations/{member_id}")
def annual_statement(
    member_id: uuid.UUID,
    annee: int = Query(ge=2000, le=2100),
    db: Session = Db,
    user: User = CurrentUser,
) -> Any:
    return receipts.annual_statement(db, user=user, member_id=member_id, year=annee)
