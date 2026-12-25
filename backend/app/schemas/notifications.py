from datetime import datetime
from decimal import Decimal
from enum import StrEnum
from typing import Literal

from pydantic import BaseModel


class TodoKind(StrEnum):
    DEPENSE_A_APPROUVER = "depense_a_approuver"
    DEPENSE_A_PAYER = "depense_a_payer"
    BORDEREAU_A_RECOMPTER = "bordereau_a_recompter"
    DEPENSE_APPROUVEE = "depense_approuvee"
    DEPENSE_REJETEE = "depense_rejetee"
    DEPENSE_PAYEE = "depense_payee"


class TodoItem(BaseModel):
    """Élément qui attend l'utilisateur ou le concerne ; le texte est composé par l'app."""

    key: str
    kind: TodoKind
    target: Literal["depense", "bordereau"]
    target_id: str
    label: str
    amount: Decimal
    currency: str
    at: datetime
