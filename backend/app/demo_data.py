"""Remplit une base de DÉMONSTRATION avec des données fictives et crée un compte par rôle.

Aucune donnée réelle : noms inventés, numéros des membres volontairement invalides
(« +2430… »). À n'utiliser que sur une base de démonstration ou de développement.

Usage (serveur Docker, depuis le dossier infra) :
    docker compose exec -T api python - < ..\\backend\\app\\demo_data.py
ou, dans l'image à jour :
    docker compose exec api python -m app.demo_data
"""

from __future__ import annotations

import random
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.security import hash_password
from app.db.session import SessionLocal
from app.models.finance import Donation, FinancialTransaction
from app.models.group import Group, GroupMembership
from app.models.member import Family, Member
from app.models.user import User

DEMO_PASSWORD = "Demo2026!"
# (rôle, numéro de connexion, prénom, nom)
DEMO_ACCOUNTS: list[tuple[str, str, str, str]] = [
    ("super_admin", "+243900000001", "Admin", "Démo"),
    ("pastor", "+243900000002", "Pasteur", "Démo"),
    ("treasurer", "+243900000003", "Trésorier", "Démo"),
    ("secretary", "+243900000004", "Secrétaire", "Démo"),
    ("department_leader", "+243900000005", "Responsable", "Démo"),
    ("member", "+243900000006", "Membre", "Démo"),
    ("visitor", "+243900000007", "Visiteur", "Démo"),
]
FIRST_NAMES = [
    "Jonathan", "Esther", "Gédéon", "Déborah", "Prosper", "Grâce", "Patrick", "Mireille",
    "Trésor", "Rachel", "Dieudonné", "Divine", "Christian", "Sarah", "Fiston", "Ruth",
    "Héritier", "Priscilla", "Samuel", "Béatrice", "Joël", "Noëlla", "Moïse", "Merveille",
]  # fmt: skip
LAST_NAMES = [
    "Mulenga", "Ilunga", "Kasongo", "Mwamba", "Kalala", "Banza", "Tshibangu", "Kabeya",
    "Mukendi", "Kapend", "Ngoy", "Mutombo", "Kyungu", "Lumbala", "Mwepu", "Kalenga",
    "Nkulu", "Kazadi", "Mbuyi", "Kabamba", "Kitenge", "Mwanza", "Kanyinda", "Lukusa",
    "Mpanga", "Tshiamala", "Kayembe", "Musonda", "Numbi", "Kahilu",
]  # fmt: skip
GROUPS = ["Chorale", "Département des jeunes", "Intercession", "Protocole", "École du dimanche"]
STREETS = ["avenue Kasaï", "avenue Lomami", "avenue des Usines", "avenue Mama Yemo"]


def _phone(rng: random.Random) -> str:
    # « +2430 » : aucun abonné réel n'a ce préfixe.
    return "+2430" + "".join(str(rng.randint(0, 9)) for _ in range(8))


def main() -> None:
    rng = random.Random(2026)
    db = SessionLocal()
    if db.execute(select(User.id).where(User.phone_number == DEMO_ACCOUNTS[0][1])).first():
        print("Les comptes de démonstration existent déjà : rien n'a été ajouté.")
        return
    now = datetime.now(UTC)

    members: list[Member] = []
    for f in range(30):
        last = LAST_NAMES[f % len(LAST_NAMES)]
        family = Family(
            name=f"Famille {last}",
            address=f"{rng.randint(1, 300)} {rng.choice(STREETS)}, Lubumbashi",
        )
        db.add(family)
        db.flush()
        size = rng.randint(2, 5)
        for i in range(size):
            member = Member(
                family_id=family.id,
                first_name=rng.choice(FIRST_NAMES),
                last_name=last,
                phone_number=_phone(rng) if i < 2 else None,
                date_of_birth=date(rng.randint(1960, 2015), rng.randint(1, 12), rng.randint(1, 28)),
                status=rng.choices(["membre_baptise", "converti", "visiteur"], [70, 20, 10])[0],
            )
            db.add(member)
            members.append(member)
        db.flush()
        family.head_member_id = members[-size].id

    users: dict[str, User] = {}
    for role, phone, first, last in DEMO_ACCOUNTS:
        fiche = Member(first_name=first, last_name=last, status="membre_baptise")
        db.add(fiche)
        db.flush()
        user = User(
            phone_number=phone,
            password_hash=hash_password(DEMO_PASSWORD),
            role=role,
            is_active=True,
            member_id=fiche.id,
        )
        db.add(user)
        users[role] = user
    db.flush()

    leader = users["department_leader"]
    for index, name in enumerate(GROUPS):
        # Un département du même nom existe déjà (vraie base) : on le réutilise
        # sans toucher à son responsable s'il en a un.
        group = db.scalar(
            select(Group).where(func.lower(Group.name) == name.lower(), Group.deleted_at.is_(None))
        )
        if group is None:
            group = Group(name=name)
            db.add(group)
        if group.leader_member_id is None:
            group.leader_member_id = leader.member_id if index == 0 else rng.choice(members).id
            group.leader_user_id = leader.id if index == 0 else None
        db.flush()
        for member in rng.sample(members, 12):
            db.add(GroupMembership(group_id=group.id, member_id=member.id))

    try:
        from app.services.accounting.receipts import next_receipt_number
    except ImportError:  # image antérieure à la comptabilité
        next_receipt_number = None

    donations: list[Donation] = []
    for _ in range(60):
        currency = rng.choice(["USD", "USD", "CDF"])
        amount = (
            Decimal(rng.choice([5, 10, 20, 50, 100]))
            if currency == "USD"
            else Decimal(rng.choice([5000, 10000, 20000, 50000]))
        )
        when = now - timedelta(days=rng.randint(0, 90), hours=rng.randint(0, 12))
        donation = Donation(
            donor_id=rng.choice(members).id,
            amount=amount,
            currency=currency,
            type=rng.choice(["dime", "dime", "offrande", "projet"]),
            status="confirme",
            payment_method=rng.choice(["especes", "especes", "mpesa", "orange_money"]),
            receipt_number=next_receipt_number(db, year=when.year) if next_receipt_number else None,
            created_at=when,
        )
        db.add(donation)
        donations.append(donation)
    db.flush()

    _accounting(db, users, donations)
    db.commit()
    print(f"OK : {len(members)} membres, 30 familles, {len(GROUPS)} départements,")
    print(f"{len(donations)} dons et {len(DEMO_ACCOUNTS)} comptes (mot de passe {DEMO_PASSWORD}).")


def _accounting(session: Session, users: dict[str, User], donations: list[Donation]) -> None:
    """Fait entrer la plupart des dons dans leur caisse et ajoute quelques dépenses."""
    try:
        from app.models.accounting import AccountingCategory, CashAccount, ExpenseRequest
    except ImportError:  # image antérieure à la comptabilité
        return
    accounts = {
        (a.kind, a.currency): a
        for a in session.execute(select(CashAccount).where(CashAccount.deleted_at.is_(None)))
        .scalars()
        .all()
    }
    categories = {c.code: c for c in session.execute(select(AccountingCategory)).scalars().all()}
    if not accounts or not categories:
        return
    treasurer = users["treasurer"]
    # Les 12 dons les plus récents restent « à encaisser » pour la démonstration.
    for donation in sorted(donations, key=lambda d: d.created_at)[:-12]:
        account = accounts.get((donation.payment_method, donation.currency))
        category = categories.get(donation.type) or categories["autre_recette"]
        if account is None:
            continue
        session.add(
            FinancialTransaction(
                direction="entree",
                category=category.label,
                category_id=category.id,
                cash_account_id=account.id,
                amount=donation.amount,
                currency=donation.currency,
                description="Don encaissé",
                reference=donation.receipt_number,
                operation_date=donation.created_at.date(),
                recorded_by_user_id=treasurer.id,
                source_donation_id=donation.id,
            )
        )
    cash_usd = accounts.get(("especes", "USD"))
    if cash_usd is not None:
        for code, label, amount, days in [
            ("loyer", "Loyer de la salle", "150", 40),
            ("energie_eau", "Facture SNEL", "35", 20),
            ("transport", "Transport de la chorale", "20", 8),
        ]:
            category = categories.get(code)
            if category is None:
                continue
            session.add(
                FinancialTransaction(
                    direction="sortie",
                    category=category.label,
                    category_id=category.id,
                    cash_account_id=cash_usd.id,
                    amount=Decimal(amount),
                    currency="USD",
                    description=label,
                    operation_date=date.today() - timedelta(days=days),
                    recorded_by_user_id=treasurer.id,
                )
            )
    sono = categories.get("sono_instruments")
    if sono is not None:
        for description, amount in [("Micro sans fil pour la chorale", "45"), ("Câbles", "12")]:
            session.add(
                ExpenseRequest(
                    requested_by_user_id=users["department_leader"].id,
                    category_id=sono.id,
                    amount=Decimal(amount),
                    currency="USD",
                    description=description,
                    status="soumise",
                )
            )


if __name__ == "__main__":
    main()
