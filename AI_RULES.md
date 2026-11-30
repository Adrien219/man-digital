# AI_RULES.md — Règles impératives pour les agents IA (Claude, Gemini, autres)

> **À lire en PREMIER, avant toute ligne de code.** Ces règles sont contraignantes. Si une règle bloque une tâche demandée, SIGNALE le conflit et demande la validation humaine — n'improvise pas.

---

## RÈGLE 0 — Contexte avant code

1. Lis `ARCHITECTURE.md` puis `roadmap.md` **au début de chaque session**, avant de coder.
2. Ne travaille que sur **le sprint et les tâches en cours** définis dans `roadmap.md`. Un module futur (ex. M10 Formation) ne doit pas être touché avant son sprint.
3. À la fin de chaque session, produis un **résumé** : fichiers modifiés, migrations créées, tests ajoutés, décisions ouvertes rencontrées (voir §7 d'ARCHITECTURE.md).

## RÈGLE 1 — Conventions de code

**Backend (Python 3.12 / FastAPI)**
- Type hints obligatoires sur toutes les fonctions et signatures.
- Code modulaire : les fichiers de `api/` ne contiennent que routage + validation Pydantic ; la logique va dans `services/`.
- Nommage : `snake_case` (fonctions/variables), `PascalCase` (classes), `UPPER_SNAKE` (constantes).
- Un fichier de modèle SQLAlchemy par domaine, dans `app/models/`.
- Toutes les chaînes visibles par l'utilisateur sont en **français** (jamais de texte anglais dans les réponses API destinées aux membres).
- Formatage : `ruff` (lint + format). Lignes ≤ 100 caractères.

**Mobile (Flutter / Dart)**
- Architecture par feature : `lib/features/<module>/{models,providers,screens,widgets}` (voir arborescence d'ARCHITECTURE.md).
- État : Riverpod uniquement. Réseau : Dio. Stockage local : `drift` (SQLite).
- Aucun texte codé en dur dans les widgets : tout passe par `l10n` (français).
- Chaque écran doit rester utilisable **hors ligne** (lecture depuis le cache, écriture en file locale).

**Général**
- Aucune dépendance ajoutée sans justification en une ligne dans le résumé de session.
- Pas de code mort, pas de blocs commentés abandonnés, pas de `print`/`print()` de debug dans un commit.

## RÈGLE 2 — Actions INTERDITES (sans exception)

1. **Secrets** : ne jamais committer un mot de passe, clé d'API, token ou fichier `.env`. Utiliser `.env.example` comme gabarit. Tout secret vient des variables d'environnement.
2. **Schéma de base de données** : aucun changement de modèle SQLAlchemy sans une **migration Alembic** associée (`alembic revision --autogenerate` revue et corrigée). Ne jamais modifier une migration déjà appliquée.
3. **Suppression** : jamais de `DELETE` physique sur `members`, `donations`, `financial_transactions` — suppression logique (`deleted_at`) uniquement.
4. **Fichiers existants** : ne jamais supprimer ni renommer un fichier sans demande explicite du propriétaire du projet.
5. **Dépendances inexistantes** : ne jamais inventer ou présupposer l'existence d'un paquet. Vérifier l'existence d'un paquet avant de l'importer ; si le paquet n'est pas dans `requirements.txt`/`pubspec.yaml`, l'ajouter explicitement.
6. **Données réelles** : ne jamais copier de données réelles de membres ou de finances dans un environnement de développement ou de test. Utiliser `scripts/seed_demo.py` (données fictives).
7. **Décisions ouvertes** : ne jamais trancher une décision marquée « ouverte » dans ARCHITECTURE.md §7 — implémenter la recommandation par défaut et la signaler.
8. **Paiements** : ne jamais marquer un don comme `confirme` sur la seule réponse initiale de l'API Mobile Money — uniquement sur réception du **webhook** de confirmation, validé par vérification de signature.
9. **Bypass** : ne jamais désactiver ou affaiblir un test pour faire passer la suite de tests.
10. **Périmètre** : ne jamais refactoriser, « améliorer » ou réécrire du code hors de la tâche demandée.

## RÈGLE 3 — Tests obligatoires

- Backend : **pytest**. Toute nouvelle route API a au minimum : 1 test du cas nominal, 1 test d'erreur (validation ou permission refusée). Les routes financières ont en plus un test d'autorisation par rôle.
- Les tests tournent avec : `docker compose exec api pytest` (base de test dédiée, jamais la base de dev).
- Mobile : au moins 1 test unitaire par logique métier nouvelle (providers, synchronisation). Commande : `flutter test`.
- **Critère de terminaison d'une tâche backend : la suite de tests passe intégralement** (`pytest` = vert). Une tâche n'est pas « finie » avec des tests rouges ou sautés.
- Tests organisés en miroir de l'arborescence de `app/`.

## RÈGLE 4 — Git et livrables

- Commits atomiques, message en français au format : `type(domaine): résumé` — ex. `feat(dons): création du don M-Pesa`, `fix(presences): correction du check-in QR`.
- Branches : `main` (protégée), `sprint-N/<tâche>`. Jamais de commit direct sur `main` pour du code fonctionnel.
- Chaque tâche de `roadmap.md` = 1+ commit dédié + mise à jour éventuelle de la checklist de la roadmap.
- Ne jamais forcer un `push` (`--force`) sur `main`.

## RÈGLE 5 — Division du travail entre agents

- **Claude** : génération de code (backend et mobile), refactoring, débogage pointu, revue de code, écriture des tests.
- **Gemini** : analyse des gros fichiers existants, conception des schémas de données, revue d'architecture, documentation, validation des flux logiques avant implémentation.
- Un agent ne réécrit pas le travail de l'autre sans cause documentée (bug, violation des règles). En cas de désaccord technique entre deux agents : exposer les deux options au propriétaire du projet.

## RÈGLE 6 — Style de réponse attendu de l'agent

- Répondre en français.
- Avant de coder : reformuler la tâche en 2–3 lignes + lister les fichiers qui seront touchés.
- Après avoir codé : résumé (fichiers créés/modifiés, migrations, tests, points ouverts) — jamais un simple « c'est fait ».
- En cas d'ambiguïté bloquante : poser la question, ne pas choisir à la place du propriétaire.
