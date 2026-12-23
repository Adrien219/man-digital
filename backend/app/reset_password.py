"""Redéfinit le mot de passe d'un compte existant : `python -m app.reset_password`."""

import getpass
import sys

from pydantic import ValidationError

from app.db.session import SessionLocal
from app.schemas.auth import RegisterRequest
from app.services.auth import list_super_admin_phones, reset_password


def main() -> int:
    with SessionLocal() as db:
        phones = list_super_admin_phones(db)
        sys.stdout.write(f"Super administrateurs : {', '.join(phones) or 'aucun'}\n")
        phone_number = input("Numéro du compte (+243XXXXXXXXX) : ").strip()
        password = getpass.getpass("Nouveau mot de passe (8 caractères minimum) : ")
        if password != getpass.getpass("Confirmer le mot de passe : "):
            sys.stderr.write("Les mots de passe ne correspondent pas.\n")
            return 1
        try:
            request = RegisterRequest(phone_number=phone_number, password=password)
        except ValidationError:
            sys.stderr.write("Numéro de téléphone ou mot de passe invalide.\n")
            return 1
        try:
            reset_password(db, phone_number=request.phone_number, new_password=request.password)
        except ValueError as exc:
            sys.stderr.write(f"{exc}\n")
            return 1
    sys.stdout.write("Mot de passe modifié.\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
