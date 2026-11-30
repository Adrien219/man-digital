"""Génère des données de démonstration FICTIVES pour MAN Digital (tâche T0.5).

Aucune donnée réelle : noms composés au hasard, numéros de téléphone volontairement invalides
(le chiffre suivant « +243 » est toujours 0, ce qu'aucun abonné réel n'a), adresses fictives.
Les mêmes paramètres (--seed, --date, ...) produisent toujours exactement les mêmes données.

Usage : python scripts/seed_demo.py [--seed 42] [--familles 30] [--semaines 8] [--sortie FICHIER]
"""

import argparse
import json
import random
import sys
import uuid
from datetime import date, datetime, time, timedelta
from pathlib import Path
from typing import Any

Record = dict[str, Any]

FIRST_NAMES: list[str] = [
    "Jonathan", "Esther", "Gédéon", "Déborah", "Prosper", "Grâce", "Patrick", "Mireille",
    "Trésor", "Rachel", "Dieudonné", "Divine", "Christian", "Sarah", "Fiston", "Ruth",
    "Héritier", "Priscilla", "Samuel", "Béatrice", "Joël", "Noëlla", "Moïse", "Merveille",
]  # fmt: skip
LAST_NAMES: list[str] = [
    "Mulenga", "Ilunga", "Kasongo", "Mwamba", "Kalala", "Banza", "Tshibangu", "Kabeya",
    "Mukendi", "Kapend", "Ngoy", "Mutombo", "Kyungu", "Lumbala", "Mwepu", "Kalenga",
    "Nkulu", "Kazadi", "Mbuyi", "Kabamba",
]  # fmt: skip
GROUPS: list[tuple[str, str]] = [
    ("chorale", "Chorale"),
    ("jeunes", "Département des jeunes"),
    ("intercession", "Intercession"),
    ("protocole", "Protocole"),
    ("ecole_dimanche", "École du dimanche"),
]
ADULT_STATUSES: list[str] = ["membre_baptise", "converti", "visiteur"]
ADULT_WEIGHTS: list[int] = [70, 20, 10]
CHILD_STATUSES: list[str] = ["membre_baptise", "converti"]
DEVOTION_WEEKDAY_OFFSETS: list[int] = [2, 3, 4, 5]  # mardi à vendredi, depuis le dimanche
MIN_FAMILIES = len(GROUPS)


def _new_id(rng: random.Random) -> str:
    return str(uuid.UUID(int=rng.getrandbits(128), version=4))


def _random_date(rng: random.Random, start: date, end: date) -> date:
    return start + timedelta(days=rng.randint(0, (end - start).days))


def _phone(index: int) -> str:
    return f"+243{index:09d}"


def _member(
    rng: random.Random,
    family_id: str,
    last_name: str,
    birth: date,
    phone: str | None,
    status: str,
    stamp: str,
) -> Record:
    return {
        "id": _new_id(rng),
        "family_id": family_id,
        "first_name": rng.choice(FIRST_NAMES),
        "last_name": last_name,
        "phone_number": phone,
        "date_of_birth": birth.isoformat(),
        "status": status,
        "campus_id": None,
        "created_at": stamp,
        "updated_at": stamp,
        "deleted_at": None,
    }


def _build_families_and_members(
    rng: random.Random, family_count: int, stamp: str
) -> tuple[list[Record], list[Record]]:
    families: list[Record] = []
    members: list[Record] = []
    phone_index = 0
    for number in range(1, family_count + 1):
        last_name = rng.choice(LAST_NAMES)
        family_id = _new_id(rng)
        head_birth = _random_date(rng, date(1960, 1, 1), date(1996, 12, 31))
        household: list[Record] = []
        adult_births = [head_birth]
        if rng.random() < 0.8:
            adult_births.append(head_birth + timedelta(days=rng.randint(-1800, 1800)))
        for birth in adult_births:
            phone_index += 1
            status = rng.choices(ADULT_STATUSES, weights=ADULT_WEIGHTS)[0]
            household.append(
                _member(rng, family_id, last_name, birth, _phone(phone_index), status, stamp)
            )
        for _ in range(rng.randint(0, 4)):
            birth = _random_date(rng, date(2004, 1, 1), date(2022, 12, 31))
            status = rng.choice(CHILD_STATUSES)
            household.append(_member(rng, family_id, last_name, birth, None, status, stamp))
        families.append(
            {
                "id": family_id,
                "name": f"Famille {last_name}",
                "head_member_id": household[0]["id"],
                "address": f"{number}, Avenue de la Démo, Lubumbashi (adresse fictive)",
                "campus_id": None,
                "created_at": stamp,
                "updated_at": stamp,
                "deleted_at": None,
            }
        )
        members.extend(household)
    return families, members


def _build_groups(rng: random.Random, members: list[Record], stamp: str) -> list[Record]:
    adults = [member for member in members if member["phone_number"] is not None]
    leaders = rng.sample(adults, len(GROUPS))
    return [
        {
            "id": _new_id(rng),
            "name": name,
            "type": group_type,
            "leader_id": leader["id"],
            "campus_id": None,
            "created_at": stamp,
            "updated_at": stamp,
            "deleted_at": None,
        }
        for (group_type, name), leader in zip(GROUPS, leaders, strict=True)
    ]


def _build_services(
    rng: random.Random, members: list[Record], reference_date: date, weeks: int, stamp: str
) -> list[Record]:
    adults = [member for member in members if member["phone_number"] is not None]
    last_sunday = reference_date - timedelta(days=(reference_date.weekday() + 1) % 7)
    services: list[Record] = []

    def add(service_type: str, day: date, hour: int, series_number: int | None) -> None:
        preacher = rng.choice(adults)
        services.append(
            {
                "id": _new_id(rng),
                "type": service_type,
                "series_name": "LUMIÈRE" if service_type == "dominical" else None,
                "series_number": series_number,
                "starts_at": datetime.combine(day, time(hour=hour)).isoformat(),
                "preacher_name": f"{preacher['first_name']} {preacher['last_name']}",
                "campus_id": None,
                "created_at": stamp,
                "updated_at": stamp,
                "deleted_at": None,
            }
        )

    for age in range(weeks):
        sunday = last_sunday - timedelta(weeks=age)
        add("dominical", sunday, 9, weeks - age)
        for offset in DEVOTION_WEEKDAY_OFFSETS:
            day = sunday + timedelta(days=offset)
            if day <= reference_date:
                add("devotion_aube", day, 6, None)
    services.sort(key=lambda service: service["starts_at"])
    return services


def generate_demo_data(
    seed: int, family_count: int, weeks: int, reference_date: date
) -> dict[str, Any]:
    """Construit l'ensemble des données fictives (déterministe pour des paramètres donnés)."""
    rng = random.Random(seed)
    stamp = f"{reference_date.isoformat()}T00:00:00"
    families, members = _build_families_and_members(rng, family_count, stamp)
    return {
        "meta": {
            "fictif": True,
            "seed": seed,
            "reference_date": reference_date.isoformat(),
        },
        "families": families,
        "members": members,
        "groups": _build_groups(rng, members, stamp),
        "services": _build_services(rng, members, reference_date, weeks, stamp),
    }


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Génère des données de démo FICTIVES (T0.5).")
    parser.add_argument("--seed", type=int, default=42, help="graine aléatoire (défaut : 42)")
    parser.add_argument("--familles", type=int, default=30, help="nombre de familles (min. 5)")
    parser.add_argument("--semaines", type=int, default=8, help="semaines de cultes (min. 1)")
    parser.add_argument(
        "--date",
        type=date.fromisoformat,
        default=date.today(),
        help="date de référence AAAA-MM-JJ (défaut : aujourd'hui)",
    )
    parser.add_argument(
        "--sortie",
        type=Path,
        default=Path(__file__).parent / "demo_data.json",
        help="fichier JSON de sortie (défaut : scripts/demo_data.json)",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = _build_parser()
    args = parser.parse_args(argv)
    if args.familles < MIN_FAMILIES:
        parser.error(f"--familles doit être supérieur ou égal à {MIN_FAMILIES}")
    if args.semaines < 1:
        parser.error("--semaines doit être supérieur ou égal à 1")
    data = generate_demo_data(args.seed, args.familles, args.semaines, args.date)
    args.sortie.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    sys.stdout.write(
        f"Données FICTIVES écrites dans {args.sortie} : "
        f"{len(data['families'])} familles, {len(data['members'])} membres, "
        f"{len(data['groups'])} groupes, {len(data['services'])} cultes.\n"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
