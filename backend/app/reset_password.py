"""Redéfinit le mot de passe d'un compte existant : `python -m app.reset_password`."""

import sys

from app.cli_prompts import ask_credentials, print_super_admins
from app.db.session import SessionLocal
from app.services.auth import reset_password


def main() -> int:
    with SessionLocal() as db:
        print_super_admins(db)
        try:
            request = ask_credentials("Numéro du compte")
            reset_password(db, phone_number=request.phone_number, new_password=request.password)
        except ValueError as exc:
            sys.stderr.write(f"{exc}\n")
            return 1
    sys.stdout.write("Mot de passe modifié.\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
