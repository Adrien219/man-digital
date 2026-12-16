"""Crée le premier super administrateur : `python -m app.create_admin`."""

import getpass
import sys

from pydantic import ValidationError

from app.db.session import SessionLocal
from app.schemas.auth import RegisterRequest
from app.services.auth import create_first_super_admin


def main() -> int:
    phone_number = input("Numéro de téléphone (+243XXXXXXXXX) : ").strip()
    password = getpass.getpass("Mot de passe (8 caractères minimum) : ")
    if password != getpass.getpass("Confirmer le mot de passe : "):
        sys.stderr.write("Les mots de passe ne correspondent pas.\n")
        return 1
    try:
        request = RegisterRequest(phone_number=phone_number, password=password)
    except ValidationError:
        sys.stderr.write("Numéro de téléphone ou mot de passe invalide.\n")
        return 1
    with SessionLocal() as db:
        try:
            create_first_super_admin(
                db, phone_number=request.phone_number, password=request.password
            )
        except ValueError as exc:
            sys.stderr.write(f"{exc}\n")
            return 1
    sys.stdout.write("Super administrateur créé.\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
