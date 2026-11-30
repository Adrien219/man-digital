# roadmap.md — Plan d'implémentation « MAN Digital »

> **Mode d'emploi** : chaque tâche est dimensionnée pour **une session d'un agent**. Cocher `[x]` à la fin de chaque tâche terminée. Ne jamais commencer une tâche avant que ses dépendances soient cochées. Règles applicables : voir `AI_RULES.md`. Stack et périmètre : voir `ARCHITECTURE.md`.
> **Phases 0 → 3 = MVP.** Les phases 4 → 6 viennent ensuite.

---

## Phase 0 — Fondations du projet (avant tout code métier)

- [ ] **T0.1 — Initialisation du dépôt** — Créer le monorepo selon l'arborescence d'ARCHITECTURE.md §4 ; `git init`, README.md (français), `.gitignore` (Python + Flutter + `.env`), dossier `docs/`. **Acceptation** : arborescence complète vide mais en place ; premier commit sur `main`.
- [ ] **T0.2 — Docker Compose de base** — `infra/docker-compose.yml` avec services : `api`, `db` (PostgreSQL 16), `redis`, `worker` (Celery). Fichier `.env.example` complet. **Acceptation** : `docker compose up` démarre les 4 services ; l'API répond sur `/api/v1/health`.
- [ ] **T0.3 — Squelette FastAPI** — `app/main.py`, `core/config.py` (settings via variables d'environnement), routeur `/health`, CORS configuré, préfixe `/api/v1`. **Acceptation** : OpenAPI accessible sur `/docs` ; `pytest` vide passe.
- [ ] **T0.4 — Squelette Flutter** — Créer `mobile/` (Flutter + Riverpod + Dio + drift + go_router), thème de base, l10n français. **Acceptation** : `flutter run` affiche un écran d'accueil avec texte en français depuis `l10n` ; `flutter test` passe.
- [ ] **T0.5 — Script de données de démonstration** — `scripts/seed_demo.py` : génère des membres, familles, groupes et cultes **fictifs** (noms inventés). **Acceptation** : exécutable en une commande, aucune donnée réelle.

## Phase 1 — Socle : membres, authentification, rôles (Modules M01 + base)

- [ ] **T1.1 — Modèles de base + migrations initiales** — Tables `users`, `members`, `families`, `audit_log` (cf. §5 d'ARCHITECTURE.md) ; UUID, timestamps, `deleted_at` ; première migration Alembic. **Acceptation** : `alembic upgrade head` crée le schéma ; champ `campus_id` nullable présent.
- [ ] **T1.2 — Authentification JWT** — Inscription/connexion par numéro de téléphone (+243) et mot de passe (argon2) ; access 15 min + refresh 30 jours ; limitation de débit sur `/auth`. **Tests** : nominal, mauvais mot de passe, rate limit. **Acceptation** : cycle complet de connexion/refresh fonctionne.
- [ ] **T1.3 — RBAC (rôles et permissions)** — Dépendances FastAPI `require_role(...)` ; les 7 rôles de §5. **Tests** : accès autorisé/refusé par rôle. **Acceptation** : toute route protégée renvoie 403 pour un rôle insuffisant.
- [ ] **T1.4 — CRUD Membres & Familles** — Endpoints membres/familles (création, lecture, mise à jour, suppression logique), recherche par nom/téléphone, pagination ; écritures tracées dans `audit_log`. **Tests** : CRUD nominal + permission secrétaire/pasteur + trace d'audit. **Acceptation** : un `member` ne peut modifier que son propre profil.
- [ ] **T1.5 — Écrans mobiles Membres** — Écrans : connexion, mon profil, annuaire (visible selon rôle), fiche membre détaillée, édition ; lecture depuis le cache drift, écriture en file locale. **Acceptation** : parcours complet utilisable en mode avion (données resynchronisées au retour du réseau).
- [ ] **T1.6 — Moteur de synchronisation (v1)** — Endpoint `/api/v1/sync` (push des écritures locales par lot, pull des changements depuis un `last_sync_at`) ; résolution de conflit « serveur gagne ». **Tests** : conflit simple. **Acceptation** : deux appareils hors ligne convergent vers l'état serveur.

## Phase 2 — Vie de l'église : cultes, présences, groupes, événements (Modules M02, M04, M05)

- [ ] **T2.1 — Modèles cultes/présences/groupes/événements** — Tables `services`, `attendance`, `visitors`, `groups`, `group_memberships`, `events`, `event_registrations` + migration. **Acceptation** : migration propre, relations FK cohérentes.
- [ ] **T2.2 — API Cultes & Présences** — Création des cultes (type : `dominical`, `devotion_aube`, `ligne_priere` ; série « LUMIÈRE » avec numéro), enregistrement de présence par QR code (token à durée limitée) et saisie manuelle (rôle secrétaire), statistiques de fréquentation par période. **Tests** : QR expiré refusé, permission manuelle, stats exactes.
- [ ] **T2.3 — API Départements & Événements** — CRUD groupes avec `leader_id` ; un `department_leader` n'administre que ses groupes ; événements + inscriptions. **Tests** : cloisonnement par rôle du chef de département.
- [ ] **T2.4 — Écrans mobiles Cultes & Présence** — Calendrier des cultes (avec les horaires réels : culte dominical, dévotions mar–ven 6h–8h), scan QR au check-in, feuille de présence pour les responsables, écrans événements/inscription.
- [ ] **T2.5 — Écrans mobiles Groupes** — Liste des départements, membre du groupe, planning de service (rotations), fil de discussion simple du groupe.
- [ ] **T2.6 — Notifications push (M08, partie 1)** — Intégration FCM via adaptateur isolé `integrations/push/` ; envoi d'une notification à la création d'un événement ou d'une annonce ; table `notifications_log`. **Tests** : log d'envoi écrit même en cas d'échec FCM.

## Phase 3 — Finances : dîmes, offrandes, Mobile Money (Modules M03 + M09) ⚠️ cœur critique

- [ ] **T3.1 — Modèles dons & finances** — Tables `donations`, `donation_receipts`, `financial_transactions` + migration ; devise USD/CDF ; types et statuts selon §5. **Acceptation** : migration propre ; aucun `DELETE` physique possible sur ces tables.
- [ ] **T3.2 — Adaptateur Mobile Money + abstraction** — Classe abstraite `MobileMoneyAdapter` ; implémentation **M-Pesa (Dar API)** en premier (décision ouverte D2) ; endpoints d'initiation et de **webhook de confirmation signé** ; statut du don passe `initie → confirme` uniquement au webhook (RÈGLE 2.8). **Tests** : webhook avec signature invalide refusé ; double remise (replay) rejetée.
- [ ] **T3.3 — API Dons & reçus** — Don en ligne (mobile money), don en espèces saisi par `treasurer`, dons anonymes (`donor_id` nullable), génération asynchrone des reçus PDF (Celery) avec numéro séquentiel, tableau de bord trésorier (totaux par type/période). **Tests** : autorisation par rôle sur chaque route financière ; audit_log écrit à chaque écriture.
- [ ] **T3.4 — API Comptabilité simplifiée (M09)** — Recettes/dépenses avec catégorie et justificatif (upload de fichier), rapport exportable CSV/PDF.
- [ ] **T3.5 — Écrans mobiles Dons** — Écran de don (montant, type, opérateur mobile money), historique de ses dons, reçu consultable/partageable ; **écran fonctionnel hors ligne** (mise en file du don, complétion à la synchronisation).
- [ ] **T3.6 — Tableau de bord trésorier** — Écran dédié (rôle treasurer/pastor) : entrées, sorties, solde, export. **Acceptation** : aucune donnée financière accessible à un rôle `member`.

## Phase 4 — Prière, médias, communication (Modules M06, M07, M08 suite)

- [ ] **T4.1 — API Demandes de prière** — Requêtes privées/publiques, statuts (`en_attente`, `pris_en_charge`, `exauce`), témoignage de dénouement ; validation par `pastor` pour le fil public. **Tests** : une requête privée n'est visible ni des membres ni dans le fil public.
- [ ] **T4.2 — API Médias & intégration YouTube** — Modèle `sermons` ; synchronisation de la chaîne **@mantv243** via YouTube Data API (adaptateur isolé), classement par série d'enseignement (ex. « Année de la Lumière 3 ») ; métadonnées audio téléchargeables pour écoute hors ligne.
- [ ] **T4.3 — Écrans mobiles Prière & Médias** — Fil de prière publique, dépôt privé, ma demande et son suivi ; liste des sermons par série, lecteur vidéo (YouTube embarqué) et téléchargement audio hors ligne.
- [ ] **T4.4 — SMS de masse (M08, partie 2)** — Adaptateur SMS (type Africa's Talking), envoi ciblé (par groupe / tout le membres / absents d'un culte), file Celery, `notifications_log`. **Tests** : pagination de l'envoi en lots, log exhaustif.

## Phase 5 — Durcissement, back-office, déploiement

- [ ] **T5.1 — Audit de sécurité complet** — Revue : permissions de chaque route (script de vérification automatique), validation des entrées, limitation de débit, secrets hors git, HTTPS/Nginx, sauvegarde quotidienne PostgreSQL (`infra/backup/`). **Acceptation** : rapport de revue dans `docs/`, aucune faille bloquante ouverte.
- [ ] **T5.2 — Back-office web** — Trancher la décision ouverte D1 (recommandation : Flutter Web réutilisant le code) ; écrans admin : membres, présences, dons, annonces. **Acceptation** : les tâches administratives quotidiennes se font sans mobile.
- [ ] **T5.3 — Staging** — Déploiement Docker Compose sur VPS (recommandation : Contabo/Hetzner — décision ouverte D3), données fictives uniquement, HTTPS Let's Encrypt. **Acceptation** : l'app mobile de test se connecte au staging et se synchronise.
- [ ] **T5.4 — Formation & documentation** — Guide utilisateur (français) par rôle, guide d'exploitation (sauvegarde/restauration, logs, mise à jour), documentation API exportée depuis OpenAPI.

## Phase 6 — After MVP (différé — ne PAS coder avant la fin de la Phase 5)

- [ ] **T6.1 — Module Formation (M10)** — École biblique : cours, quiz, suivi de progression.
- [ ] **T6.2 — Adaptateurs Orange Money et Airtel Money** (après la mise en production éprouvée de M-Pesa).
- [ ] **T6.3 — Multi-campus** (activation de l'interface sur `campus_id` si l'église ouvre des annexes).
- [ ] **T6.4 — Statistiques avancées** — Tendances de fréquentation, rétention des nouveaux convertis, rapport annuel.

---

## Jalons de validation

| Jalon | Contenu | Validation attendue |
|---|---|---|
| **J1** (fin Phase 1) | Membres + auth + sync offline | Le secrétaire peut inscrire et retrouver des membres depuis le téléphone, même hors ligne |
| **J2** (fin Phase 2) | Cultes, présences, groupes, événements | Un culte dominical complet : check-in QR de tous les présents, visible en statistiques |
| **J3** (fin Phase 3) | Dons mobile money | Un don M-Pesa de test déclenche un reçu et apparaît dans le tableau de bord trésorier |
| **J4** (fin Phase 5) | MVP en production | L'église utilise l'app sur un vrai VPS avec sauvegardes |

## Risques connus

| Risque | Mitigation |
|---|---|
| Délais d'activation des API Mobile Money (contrats opérateurs RDC) | Lancer la démarche M-Pesa dès la Phase 2 ; en attendant, don en espèces saisi par le trésorier (T3.3 couvre ce cas) |
| Bande passante limitée pour la sync | Synchronisation par lots compressés, priorité aux données critiques (présences, dons) |
| Adoptions par les membres sans smartphone | Double canal SMS + saisie manuelle des présences par le secrétaire |
