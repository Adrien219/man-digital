# ARCHITECTURE.md — Application « MAN Digital »

> **Projet :** MAN Digital — application de numérisation complète des activités de la **Maison d'Adoration pour les Nations (M.A.N)**, 2094, Avenue Kapenda, Lubumbashi, RDC. Pasteur principal : Rév. Pasteur Israël Kayembe.
> **Devise de l'église :** « Ramener les nations à genoux ».
> **Statut du document :** Fichier de référence. Toute IA (Claude, Gemini, autre) doit le lire AVANT d'écrire du code. En cas de contradiction entre ce document et un prompt ponctuel, CE document gagne.
> **Dernière mise à jour :** 2026-10-16 — Version 1.0

---

## 1. Vision produit

Rendre **entièrement numérique** toutes les activités de l'église : tout ce qui se fait physiquement doit soit se faire dans l'application, soit y **laisser une trace** (traçabilité complète).

### 1.1 Contraintes locales non négociables (Lubumbashi, RDC)

| Contrainte | Conséquence technique |
|---|---|
| Connexion internet intermittente et coûteuse | Architecture **offline-first** : l'app mobile fonctionne hors ligne et se synchronise dès que le réseau revient |
| Mobile d'abord : la majorité des membres n'ont pas d'ordinateur | Application **mobile native** (Android prioritaire), interface en **français** |
| Paiements par Mobile Money (M-Pesa, Orange Money, Airtel Money) — les cartes bancaires sont marginales | Module de dons/dîmes/offrandes **construit autour du Mobile Money**, avec adaptateurs par opérateur |
| Tout le monde n'a pas de smartphone | Double canal de communication : **notifications push + SMS de masse** ; feuille de présence par QR code ET par saisie manuelle par le secrétaire |
| Données sensibles (membres, finances d'une église) | Authentification forte, rôles stricts, chiffrement, sauvegardes quotidiennes, hébergement maîtrisé |
| Cultes déjà retransmis en direct sur YouTube (@mantv243, ~5 000 abonnés) | **Intégration YouTube** : l'app ne remplace pas la chaîne, elle l'agrège (VOD + live embarqué) |

### 1.2 Énoncé du produit en une phrase

Une application mobile (avec back-office web) offline-first, en français, qui gère les membres, les cultes et présences, les dons par Mobile Money, les départements, les événements, la prière, les médias et la communication de l'église M.A.N.

---

## 2. Stack technique (définitive — ne pas proposer d'alternative sans validation humaine)

| Couche | Choix | Justification |
|---|---|---|
| **Backend** | **Python 3.12 + FastAPI** | Asynchrone, typage natif (Pydantic), documentation OpenAPI automatique, écosystème mature, facile à faire travailler par des IA |
| **ORM / Migrations** | **SQLAlchemy 2.0 + Alembic** | Migrations versionnées obligatoires pour tout changement de schéma |
| **Base de données** | **PostgreSQL 16** | Relationnel (membres, dons, présences), transactionnel (finances), robuste |
| **Cache / tâches de fond** | **Redis + Celery** | Envoi SMS/push en file, génération de reçus PDF, synchronisations |
| **Application mobile** | **Flutter 3.x (Dart)** + Riverpod | Un seul codebase Android/iOS ; l'architecture offline-first est bien outillée (paquet `drift` = SQLite local + moteur de synchronisation) |
| **Back-office web** | **Flutter Web** (même codebase) ou page admin générée par FastAPI (template Jinja2 minimal) | Voir §7 — décision au Sprint 3 |
| **Authentification** | **JWT (access + refresh)** + RBAC par rôles | Voir §5 |
| **Stockage fichiers** | Stockage local sur serveur (uploads audio/photos) via volume Docker | Éviter la dépendance cloud payante ; exposition via Nginx |
| **Déploiement** | **VPS Ubuntu (Contabo/Hetzner ou hébergeur local RDC) + Docker Compose + Nginx (reverse proxy + HTTPS Let's Encrypt)** | Maîtrise totale des données, coût faible, sauvegardes locales |
| **Intégrations** | YouTube Data API v3 · Firebase Cloud Messaging (push) · passerelle SMS type Africa's Talking · adaptateurs Mobile Money (M-Pesa Daraja, Orange Money API, Airtel Money) | Chaque intégration passe par un **adaptateur** isolé (voir §6) |

### 2.1 Ce que ce projet n'est PAS

- Ce n'est **pas** un fork de ChurchCRM/EcclesiaCRM (option (c) = from scratch). Ces projets servent d'**inspiration fonctionnelle** uniquement (liste de modules, modèles de données).
- Pas de monétisation, pas de publicité, pas de revente de données.
- Pas de code payant ni de service dont la licence interdit l'usage libre par une église.

---

## 3. Modules fonctionnels (périmètre verrouillé)

Chaque module correspond à une activité réelle de l'église M.A.N (source : dossier de recherche du projet) :

| Code | Module | Contenu |
|---|---|---|
| `M01` | **Membres & Familles** | Fiches membres (profil, contacts, famille, date de naissance/mariage, photos), visiteurs, statuts (membre baptisé, converti, visiteur), anniversaires |
| `M02` | **Cultes & Présences** | Calendrier des cultes (culte dominical série « LUMIÈRE », dévotions de l'aube mardi–vendredi 6h–8h, lignes de prière), **feuille de présence numérique** (QR code + saisie manuelle + GPS facultatif), statistiques de fréquentation |
| `M03` | **Dons (Dîmes & Offrandes)** | Don en ligne Mobile Money (M-Pesa, Orange Money, Airtel Money), don en espèces saisi par le trésorier, reçus numériques (PDF), tableaux de bord, reçus fiscaux |
| `M04` | **Départements & Bénévoles** | Groupes (chorale, jeunes, intercession, protocole, école du dimanche…), admins par groupe, plannings de service, messagerie interne du groupe |
| `M05` | **Événements** | Création d'événements (séminaires, conventions, « Célébration Hallelujah »), inscriptions, billetterie facultative, galerie photos |
| `M06` | **Prière & Counseling** | Demandes de prière (privées/publiques), chaîne de prière, suivi du dénouement (témoignages) |
| `M07` | **Médias & Sermons** | Bibliothèque de sermons : intégration de la chaîne YouTube @mantv243 (live + VOD), séries d'enseignement (ex. « Année de la Lumière 3 – 2026 »), audio téléchargeable hors ligne |
| `M08` | **Communication** | Notifications push ciblées, SMS de masse, annonces, bulletins numériques |
| `M09` | **Administration & Finances** | Comptabilité simplifiée (recettes/dépenses), rapports exportables (CSV/PDF), gestion documentaire |
| `M10` | **Formation (v2)** | École biblique : cours, quiz, suivi de progression — **différé en Phase 2, ne pas coder avant la roadmap le dit** |

### 3.1 Hors périmètre (NE PAS coder sans validation humaine)

- Comptabilité complète multi-événements type ERP
- Live streaming (l'église streame déjà via OBS/YouTube)
- Multi-églises / multi-campuses (prévu dans le modèle de données par un champ `campus_id` nullable, mais sans interface)
- Application web publique (site vitrine de l'église)

---

## 4. Arborescence du dépôt (monorepo)

```
man-digital/
├── ARCHITECTURE.md          # ce fichier
├── AI_RULES.md              # règles impératives pour les IA
├── roadmap.md               # plan d'implémentation par sprints
├── backend/                 # FastAPI (Python 3.12)
│   ├── app/
│   │   ├── main.py          # point d'entrée FastAPI
│   │   ├── core/            # config, sécurité (JWT), dépendances
│   │   ├── models/          # modèles SQLAlchemy (un fichier par domaine)
│   │   ├── schemas/         # schémas Pydantic (entrée/sortie API)
│   │   ├── api/             # routeurs: /auth /members /services /donations ...
│   │   ├── services/        # logique métier (les routeurs n'ont PAS de logique)
│   │   ├── integrations/    # ADAPTATEURS: youtube/, mobile_money/, sms/, push/
│   │   │   └── mobile_money/
│   │   │       ├── base.py  # classe abstraite MobileMoneyAdapter
│   │   │       ├── mpesa.py
│   │   │       ├── orange_money.py
│   │   │       └── airtel_money.py
│   │   ├── workers/         # tâches Celery (SMS, reçus PDF, notifs)
│   │   └── utils/
│   ├── alembic/             # migrations (une migration par changement de schéma)
│   ├── tests/               # pytest, miroir de app/ (même arborescence)
│   ├── .env.example         # JAMAIS de .env réel dans git
│   ├── requirements.txt
│   └── Dockerfile
├── mobile/                  # Flutter (client membres)
│   ├── lib/
│   │   ├── main.dart
│   │   ├── core/            # thème, routing, DI (Riverpod), config
│   │   ├── data/            # clients API (Dio), DTOs
│   │   ├── local/           # base SQLite (drift) + moteur de synchronisation
│   │   ├── features/        # un dossier par module (members, services,
│   │   │                    #   donations, prayer, media, events, ...)
│   │   │   └── <module>/
│   │   │       ├── models/
│   │   │       ├── providers/
│   │   │       ├── screens/
│   │   │       └── widgets/
│   │   └── l10n/            # traductions (fr obligatoire)
│   ├── test/
│   └── pubspec.yaml
├── infra/                   # déploiement
│   ├── docker-compose.yml   # api + db + redis + worker + nginx
│   ├── nginx/nginx.conf
│   └── backup/              # script de sauvegarde quotidien PostgreSQL
└── docs/                    # notes de sprint, décisions, schémas
```

---

## 5. Modèle de données (cœur)

Vue d'ensemble des tables principales (les champs détaillés seront créés migration par migration) :

- **users** — compte d'accès : `id`, `phone_number` (identifiant principal, format +243), `password_hash`, `role`, `member_id` (nullable — un visiteur peut avoir un compte sans fiche membre), `is_active`
- **roles** (RBAC statique, pas de table modifiable à l'exécution) :
  | Rôle | Droits |
  |---|---|
  | `super_admin` | Tout, y compris gestion des comptes et configuration système |
  | `pastor` | Tout en lecture, validation des demandes de prière, gestion des membres |
  | `treasurer` | Module dons et finances (M03, M09) en écriture |
  | `secretary` | Présences, membres, événements, annonces |
  | `department_leader` | Son/ses départements uniquement (M04) |
  | `member` | Lecture de son profil, dons, événements, prière, médias |
  | `visitor` | Contenu public uniquement (médias, événements publics) |
- **members** — fiche de personne : identité, contacts, `family_id`, `campus_id` (nullable, cf. §3.1), photos, dates clés
- **families** — foyer (chef de famille, adresse)
- **groups** + **group_memberships** — départements/ministères avec un `leader_id` et un type
- **services** — un culte/réunion : type (`dominical`, `devotion_aube`, `ligne_priere`, `autre`), `series_name` (ex. « LUMIÈRE »), numéro de série, date/heure, prédicateur
- **attendance** — présence par (service_id, member_id ou visiteur), méthode (`qr`, `manuelle`, `gps`), timestamp
- **visitors** — visiteurs avec relance (rattachable ensuite à members)
- **donations** — montant, `currency` (USD/CDF), type (`dime`, `offrande`, `don_special`, `projet`), `payment_method` (`mpesa`, `orange_money`, `airtel_money`, `especes`), statut (`initie`, `confirme`, `echoue`), `external_ref` (référence opérateur), `donor_id` nullable (dons anonymes permis)
- **donation_receipts** — reçu PDF généré, numéro séquentiel
- **financial_transactions** — comptabilité : recettes/dépenses, catégorie, justificatif
- **prayer_requests** — texte, confidentialité (`prive`/`public`), statut (`en_attente`, `pris_en_charge`, `exauce`), témoignage
- **events** + **event_registrations** — événements et inscriptions
- **sermons** — titre, série, prédicateur, `youtube_video_id`, date, notes
- **announcements** + **notifications_log** — annonces et trace de chaque envoi push/SMS
- **audit_log** — TOUTE écriture sur les données financières ou de membres laisse une trace : `user_id`, `action`, `table`, `entity_id`, `before/after` (JSON), timestamp

**Règles transverses :** clés primaires UUID ; timestamps `created_at/updated_at` partout ; suppression **logique** (`deleted_at`) pour membres, dons et transactions — jamais de `DELETE` physique sur ces tables.

---

## 6. Principes d'architecture

1. **Offline-first (mobile)** : toute donnée de lecture passe par le cache SQLite local (`drift`). Les écritures sont mises en file locale puis synchronisées (endpoint `/sync` par lot, avec résolution de conflit « serveur gagne » sauf mention contraire). L'app doit rester utilisable sans réseau.
2. **Adaptateurs d'intégration** : YouTube, SMS, push et chaque opérateur Mobile Money sont isolés derrière une interface (classe abstraite `MobileMoneyAdapter`). Aucun code métier n'appelle un API externe directement. Le webhook de confirmation de paiement est le seul point qui confirme un don (jamais la réponse initiale de l'API).
3. **Routeurs minces, services épais** : les fichiers de `api/` ne contiennent que du routage et de la validation Pydantic ; la logique est dans `services/`.
4. **Auditabilité** : tout changement sur `members`, `donations`, `financial_transactions` passe par l'`audit_log`.
5. **Sécurité** : mots de passe hashés (bcrypt/argon2) ; JWT 15 min + refresh 30 jours ; endpoints financiers réservés par rôle ; HTTPS obligatoire ; secrets uniquement dans `.env` (jamais dans git) ; limitation de débit sur `/auth` et les webhooks.
6. **API** : préfixe `/api/v1`, REST JSON, pagination standard (`?page=&size=`), erreurs au format `{"detail": ...}`, documentation OpenAPI auto.
7. **Langue** : interface et chaînes utilisateur en français uniquement (via `l10n` côté Flutter, pas de texte codé en dur dans les widgets).

---

## 7. Décisions ouvertes (à trancher par le propriétaire du projet, pas par les IA)

| # | Décision | Recommandation de départ |
|---|---|---|
| D1 | Back-office web : Flutter Web (réutilise le code) vs templates Jinja2 (plus rapide) | Trancher au Sprint 3, après le MVP mobile |
| D2 | Opérateur Mobile Money prioritaire pour le MVP | M-Pesa (dominant à Lubumbashi) ; les autres adaptateurs suivent |
| D3 | Hébergeur du VPS | À décider avec le budget de l'église |

> Les IA ne tranchent JAMAIS une décision ouverte : elles implémentent la recommandation par défaut et signalent le point dans leur résumé de session.

---

## 8. Environnements

| Environnement | Usage | Accès |
|---|---|---|
| `local` | Développement : Docker Compose local, base de test | Chaque agent/développeur |
| `staging` | VPS de test, données fictives uniquement | Validation avant mise en prod |
| `production` | VPS final, données réelles de l'église | Déploiement manuel uniquement par le propriétaire, après sauvegarde |

**Données de production :** les IA n'y touchent jamais. Aucune donnée réelle de membre ne doit être copiée dans un environnement de développement — utiliser le script `scripts/seed_demo.py` (données fictives).
