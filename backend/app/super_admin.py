"""Gère les super administrateurs : `python -m app.super_admin ajouter|desactiver|reactiver|lister`."""

import argparse
import sys

from app.cli_prompts import ask_credentials, print_super_admins
from app.db.session import SessionLocal
from app.services.admin import add_super_admin, deactivate_super_admin, reactivate_super_admin


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="python -m app.super_admin")
    parser.add_argument("action", choices=["ajouter", "desactiver", "reactiver", "lister"])
    action = parser.parse_args(argv).action
    with SessionLocal() as db:
        print_super_admins(db)
        try:
            if action == "ajouter":
                request = ask_credentials("Numéro du nouveau super administrateur")
                add_super_admin(db, phone_number=request.phone_number, password=request.password)
                sys.stdout.write(f"Super administrateur {request.phone_number} ajouté.\n")
            elif action == "desactiver":
                phone_number = input("Numéro à désactiver (+243XXXXXXXXX) : ").strip()
                deactivate_super_admin(db, phone_number=phone_number)
                sys.stdout.write(f"Compte {phone_number} désactivé (rien n'est effacé).\n")
            elif action == "reactiver":
                phone_number = input("Numéro à réactiver (+243XXXXXXXXX) : ").strip()
                reactivate_super_admin(db, phone_number=phone_number)
                sys.stdout.write(f"Compte {phone_number} réactivé, mot de passe inchangé.\n")
        except ValueError as exc:
            sys.stderr.write(f"{exc}\n")
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
