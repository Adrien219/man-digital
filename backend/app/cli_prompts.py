"""Saisies communes aux commandes de gestion des comptes."""

import getpass
import sys

from pydantic import ValidationError
from sqlalchemy.orm import Session

from app.schemas.auth import RegisterRequest
from app.services.auth import list_super_admin_phones

MAX_ATTEMPTS = 5


def print_super_admins(db: Session) -> None:
    phones = ", ".join(list_super_admin_phones(db)) or "aucun"
    sys.stdout.write(f"Super administrateurs actifs : {phones}\n")


def ask_credentials(phone_label: str) -> RegisterRequest:
    """Demande un numéro et un mot de passe, en reposant la question après une erreur."""
    phone_number = input(f"{phone_label} (+243XXXXXXXXX) : ").strip()
    for _ in range(MAX_ATTEMPTS):
        password = getpass.getpass("Mot de passe (8 caractères minimum, saisie invisible) : ")
        if password != getpass.getpass("Le même mot de passe, une seconde fois : "):
            sys.stderr.write("Les deux saisies diffèrent, recommencez.\n")
            continue
        try:
            return RegisterRequest(phone_number=phone_number, password=password)
        except ValidationError as exc:
            if any(error["loc"] == ("phone_number",) for error in exc.errors()):
                raise ValueError("Numéro invalide : +243 suivi de 9 chiffres.") from None
            sys.stderr.write("Mot de passe trop court (8 caractères minimum), recommencez.\n")
    raise ValueError("Trop d'essais : aucun compte n'a été modifié.")
