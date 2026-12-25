// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle =>
      'Centre d\'Évangélisation et de Discipolat Le Chandelier';

  @override
  String get appShortName => 'C.E.D.C Le Chandelier';

  @override
  String get homeWelcome =>
      'Bienvenue au Centre d\'Évangélisation et de Discipolat Le Chandelier';

  @override
  String get homeQuickAccessSection => 'Accès rapide';

  @override
  String get authLoginSubtitle => 'Connectez-vous pour continuer';

  @override
  String get homeMotto => 'Ramener les nations à genoux';

  @override
  String get authLoginTitle => 'Connexion';

  @override
  String get authPhoneLabel => 'Numéro de téléphone (+243)';

  @override
  String get authPhoneHint => '+243XXXXXXXXX';

  @override
  String get authPasswordLabel => 'Mot de passe';

  @override
  String get authLoginButton => 'Se connecter';

  @override
  String get authInvalidPhoneError =>
      'Format attendu : +243 suivi de 9 chiffres';

  @override
  String get authLogoutButton => 'Déconnexion';

  @override
  String get profileTitle => 'Mon profil';

  @override
  String get directoryTitle => 'Annuaire des membres';

  @override
  String get memberDetailTitle => 'Fiche membre';

  @override
  String get memberEditTitle => 'Modifier le membre';

  @override
  String get memberCreateTitle => 'Nouveau membre';

  @override
  String get memberFirstNameLabel => 'Prénom';

  @override
  String get memberLastNameLabel => 'Nom';

  @override
  String get memberEmailLabel => 'Adresse e-mail';

  @override
  String get memberStatusLabel => 'Statut';

  @override
  String get memberStatusBaptise => 'Membre baptisé';

  @override
  String get memberStatusConverti => 'Converti';

  @override
  String get memberStatusVisiteur => 'Visiteur';

  @override
  String get memberSaveButton => 'Enregistrer';

  @override
  String get memberSearchHint => 'Rechercher par nom ou téléphone';

  @override
  String get memberEmptyList => 'Aucun membre trouvé';

  @override
  String get memberNotFound => 'Membre introuvable';

  @override
  String get roleAccessDenied => 'Accès réservé aux responsables autorisés';

  @override
  String get offlineQueuedNotice =>
      'Enregistré hors ligne — synchronisation prévue au retour du réseau';

  @override
  String get pendingSyncBadge => 'En attente de synchronisation';

  @override
  String get homeFinanceSection => 'Finances';

  @override
  String get homeFinanceDonate => 'Faire un don';

  @override
  String get homeFinanceHistory => 'Historique des dons';

  @override
  String get homeFinanceTreasury => 'Comptabilité / trésorerie';

  @override
  String get offlineBadge => 'Hors ligne';

  @override
  String get donationFormTitle => 'Nouveau don';

  @override
  String get donationHistoryTitle => 'Historique des dons';

  @override
  String get treasurerDashboardTitle => 'Tableau de bord trésorier';

  @override
  String get financeAccessDeniedTitle => 'Accès refusé';

  @override
  String get financeAccessDeniedMessage =>
      'Le tableau de bord trésorier et les écritures comptables globales sont réservés aux trésoriers, aux pasteurs et aux super administrateurs.';

  @override
  String get financeBackHome => 'Retour à l\'accueil';

  @override
  String get financeCancelButton => 'Annuler';

  @override
  String get financeGenericError =>
      'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get donationAmountLabel => 'Montant';

  @override
  String get donationAmountHint => '0,00';

  @override
  String get donationAmountInvalid => 'Saisissez un montant supérieur à 0';

  @override
  String get donationCurrencyLabel => 'Devise';

  @override
  String get donationTypeLabel => 'Type de don';

  @override
  String get donationTypeDime => 'Dîme';

  @override
  String get donationTypeOffrande => 'Offrande';

  @override
  String get donationTypeProjet => 'Don projet';

  @override
  String get donationAnonymousLabel => 'Don anonyme';

  @override
  String get donationAnonymousHelper =>
      'Le don ne sera rattaché à aucun membre';

  @override
  String get donationNotesLabel => 'Note (optionnel)';

  @override
  String get donationNotesHint => 'Ex. enveloppe n°12, culte du dimanche';

  @override
  String get donationSubmitButton => 'Enregistrer le don';

  @override
  String get donationSavingLabel => 'Enregistrement en cours…';

  @override
  String get donationSavedOffline =>
      'Don enregistré localement — il sera synchronisé au retour du réseau';

  @override
  String get currencyUsd => 'USD';

  @override
  String get currencyCdf => 'CDF';

  @override
  String get donationStatusInitie => 'Initié';

  @override
  String get donationStatusEnAttenteSync => 'En attente de sync';

  @override
  String get donationStatusConfirme => 'Confirmé';

  @override
  String get donationStatusEchoue => 'Échoué';

  @override
  String get donationStatusAnnule => 'Annulé';

  @override
  String get donationFilterAll => 'Toutes les devises';

  @override
  String get donationEmptyList => 'Aucun don enregistré pour le moment';

  @override
  String donationListCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dons',
      one: '1 don',
      zero: 'Aucun don',
    );
    return '$_temp0';
  }

  @override
  String get donationReceiptTitle => 'Aperçu du reçu';

  @override
  String get donationReceiptNumberLabel => 'N° de reçu';

  @override
  String get donationReceiptDateLabel => 'Date';

  @override
  String get donationReceiptAmountLabel => 'Montant';

  @override
  String get donationReceiptTypeLabel => 'Type';

  @override
  String get donationReceiptStatusLabel => 'Statut';

  @override
  String get donationReceiptMissing => 'Reçu non encore émis';

  @override
  String get donationReceiptPending =>
      'Le reçu définitif est émis après confirmation par le serveur.';

  @override
  String get donationDonorLabel => 'Donateur';

  @override
  String get donationDonorAnonymous => 'Donateur anonyme';

  @override
  String get donationDeleteButton => 'Supprimer';

  @override
  String get donationDeleteConfirmTitle => 'Supprimer ce don ?';

  @override
  String get donationDeleteConfirmMessage =>
      'Le don sera retiré des listes mais conservé pour l\'audit (suppression logique, aucune suppression physique).';

  @override
  String get donationDetailClose => 'Fermer';

  @override
  String get treasurySummaryTitle => 'Synthèse par devise';

  @override
  String get treasuryEntries => 'Entrées';

  @override
  String get treasuryExits => 'Sorties';

  @override
  String get treasuryBalance => 'Solde';

  @override
  String get treasuryJournalTitle => 'Journal des opérations';

  @override
  String get treasuryJournalEmpty => 'Aucune opération enregistrée';

  @override
  String get treasuryAddOperation => 'Nouvelle opération';

  @override
  String get treasuryOperationFormTitle => 'Nouvelle opération';

  @override
  String get treasuryDirectionLabel => 'Sens de l\'opération';

  @override
  String get treasuryDirectionEntree => 'Entrée';

  @override
  String get treasuryDirectionSortie => 'Sortie';

  @override
  String get treasuryCategoryLabel => 'Catégorie';

  @override
  String get treasuryCategoryHint => 'Ex. salaire, loyer, offrande du culte';

  @override
  String get treasuryDescriptionLabel => 'Description / motif';

  @override
  String get treasuryDescriptionHint => 'Ex. achat de chaises';

  @override
  String get treasuryReferenceLabel => 'Référence (optionnel)';

  @override
  String get treasuryReferenceHint => 'Ex. pièce n°2026-014';

  @override
  String get treasurySaveButton => 'Enregistrer l\'opération';

  @override
  String get treasurySavingLabel => 'Enregistrement en cours…';

  @override
  String get treasurySavedOffline =>
      'Opération enregistrée localement (hors ligne)';

  @override
  String get treasuryFieldRequired => 'Ce champ est obligatoire';

  @override
  String get departmentsTitle => 'Départements';

  @override
  String get departmentCreateTitle => 'Nouveau département';

  @override
  String get departmentEditTitle => 'Modifier le département';

  @override
  String get departmentNameLabel => 'Nom du département';

  @override
  String get departmentDescriptionLabel => 'Description';

  @override
  String get departmentLeaderLabel => 'Responsable (fonction)';

  @override
  String get departmentActiveLabel => 'Département actif';

  @override
  String get departmentSaveButton => 'Enregistrer';

  @override
  String get departmentArchiveButton => 'Archiver';

  @override
  String get departmentArchivedLabel => 'Département archivé';

  @override
  String get departmentEmpty => 'Aucun département';

  @override
  String get departmentNameRequired => 'Nom obligatoire';

  @override
  String get departmentNameDuplicate => 'Ce département existe déjà';

  @override
  String get departmentSaved => 'Département enregistré';

  @override
  String get departmentArchived => 'Département archivé';

  @override
  String get supervisionTitle => 'Supervision';

  @override
  String get supervisionKpiMembers => 'Effectifs';

  @override
  String get supervisionKpiDepartments => 'Départements actifs';

  @override
  String get supervisionKpiDepartmentsArchived => 'Départements archivés';

  @override
  String get supervisionKpiDepartmentsNoLeader => 'Sans responsable';

  @override
  String get supervisionKpiPendingSync => 'En attente de synchronisation';

  @override
  String get supervisionFinancialTitle => 'Indicateurs financiers (agrégés)';

  @override
  String get supervisionEntries => 'Entrées';

  @override
  String get supervisionExits => 'Sorties';

  @override
  String get supervisionBalance => 'Solde';

  @override
  String get supervisionConfirmedNotCashed => 'Dons confirmés non encaissés';

  @override
  String get supervisionDonationsCount => 'Nombre de dons';

  @override
  String get supervisionTransactionsCount => 'Nombre de transactions';

  @override
  String get supervisionByDepartment => 'Activité des départements';

  @override
  String get supervisionByStatus => 'Répartition des effectifs';

  @override
  String get supervisionInsufficientData =>
      'Données insuffisantes pour préserver l\'anonymat';

  @override
  String get supervisionNoAccess =>
      'Accès réservé au pasteur et à l\'administrateur';

  @override
  String get auditTitle => 'Journal d\'audit';

  @override
  String get auditEmpty => 'Aucune opération';

  @override
  String get auditFilterAll => 'Tous';

  @override
  String get auditFilterEntity => 'Type d\'entité';

  @override
  String get auditFilterAction => 'Action';

  @override
  String get auditActionCreate => 'Créé';

  @override
  String get auditActionUpdate => 'Modifié';

  @override
  String get auditActionSoftDelete => 'Archivé';

  @override
  String get auditEntityMember => 'Membre';

  @override
  String get auditEntityDonation => 'Don';

  @override
  String get auditEntityTransaction => 'Transaction';

  @override
  String get auditEntityDepartment => 'Département';

  @override
  String get auditEntityFamily => 'Famille';

  @override
  String get auditActorRole => 'Rôle';

  @override
  String get accessDeniedTitle => 'Accès refusé';

  @override
  String get accessDeniedBody =>
      'Vous n\'avez pas les droits nécessaires pour accéder à cette section.';

  @override
  String get treasuryConfirmedNotCashed => 'Dons confirmés non encaissés';

  @override
  String get treasuryManualEntries => 'Encaissements / entrées manuelles';

  @override
  String get treasuryLinkDonationLabel =>
      'Rattacher à un don confirmé (optionnel)';

  @override
  String get treasurySourceDonationInvalid =>
      'Seul un don confirmé peut être encaissé';

  @override
  String get departmentLeaderRoleLabel => 'Responsable de département';

  @override
  String supervisionMembersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membres',
      one: '1 membre',
      zero: 'Aucun membre',
    );
    return '$_temp0';
  }

  @override
  String supervisionDepartmentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count départements',
      one: '1 département',
      zero: 'Aucun département',
    );
    return '$_temp0';
  }

  @override
  String get treasuryTitle => 'Tableau de bord trésorier';

  @override
  String get treasurySubtitle =>
      'Suivi des entrées, sorties et soldes par devise.';

  @override
  String treasuryPendingSync(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations en attente de synchronisation',
      one: '1 opération en attente de synchronisation',
      zero: 'Aucune opération en attente de synchronisation',
    );
    return '$_temp0';
  }

  @override
  String get treasuryTransactionsTitle => 'Opérations récentes';

  @override
  String get treasuryNoTransactions => 'Aucune opération enregistrée.';

  @override
  String get treasuryFormTitle => 'Enregistrer une opération';

  @override
  String get treasuryDirectionIn => 'Entrée';

  @override
  String get treasuryDirectionOut => 'Sortie';

  @override
  String get treasuryCategoryRequired => 'Catégorie obligatoire';

  @override
  String get treasuryDescriptionRequired => 'Description obligatoire';

  @override
  String get syncPendingLabel => 'En attente de synchronisation';

  @override
  String get adminDashboardTitle => 'Espace administration';

  @override
  String get adminTitle => 'Administration';

  @override
  String get adminSpaceLabel => 'Espace administrateur';

  @override
  String get adminOverviewTitle => 'Vue d\'ensemble';

  @override
  String get adminStatMembersTotal => 'Membres (total)';

  @override
  String get adminStatBaptised => 'Baptisés';

  @override
  String get adminStatConverts => 'Convertis';

  @override
  String get adminStatVisitors => 'Visiteurs';

  @override
  String get adminManagementTitle => 'Gestion administrative';

  @override
  String get adminEntryFinanceTitle => 'Comptabilité / trésorerie';

  @override
  String get adminEntryFinanceSubtitle =>
      'Entrées/sorties USD et CDF, dons, soldes';

  @override
  String get adminEntryDepartmentsTitle => 'Départements';

  @override
  String get adminEntryDepartmentsSubtitle =>
      'Création, modification, archivage (sans données nominatives)';

  @override
  String get adminEntrySupervisionTitle =>
      'Supervision globale (Pasteur / Admin)';

  @override
  String get adminEntrySupervisionSubtitle =>
      'Indicateurs globaux de l\'église, sans données personnelles';

  @override
  String get adminEntryMembersTitle => 'Membres';

  @override
  String get adminEntryMembersSubtitle =>
      'Consulter, rechercher, modifier les fiches';

  @override
  String get adminEntryNewMemberTitle => 'Nouveau membre';

  @override
  String get adminEntryNewMemberSubtitle => 'Créer une fiche membre';

  @override
  String get adminEntryFamiliesTitle => 'Familles';

  @override
  String get adminEntryFamiliesSubtitle =>
      'Créer et consulter les foyers (local, hors ligne)';

  @override
  String get adminEntryUsersTitle => 'Utilisateurs & rôles';

  @override
  String get adminEntryUsersSubtitle =>
      'Gestion des comptes (nécessite API backend)';

  @override
  String get adminEntryLocalAuditTitle => 'Journal d\'audit (local)';

  @override
  String get adminEntryLocalAuditSubtitle =>
      'Actions enregistrées sur cet appareil (hors ligne)';

  @override
  String get adminEntryServerAuditTitle => 'Journal d\'audit (serveur)';

  @override
  String get adminEntryServerAuditSubtitle =>
      'Nécessite la connexion API backend';

  @override
  String get adminSyncTitle => 'Synchronisation locale';

  @override
  String adminSyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments en attente de synchronisation',
      one: '1 élément en attente de synchronisation',
      zero: 'Aucune donnée en attente',
    );
    return '$_temp0';
  }

  @override
  String get adminDescription =>
      'Cette console admin couvre la comptabilité, les départements, la supervision globale, les membres, familles, utilisateurs/rôles et l\'audit. Les compteurs et écritures utilisent la base locale (hors ligne) et se synchronisent quand l\'API est disponible.';

  @override
  String get offlineLoginRoleLabel => 'Rôle (démo hors ligne)';

  @override
  String get offlineLoginRoleSuperAdmin => 'Super administrateur';

  @override
  String get offlineLoginRolePastor => 'Pasteur';

  @override
  String get offlineLoginRoleTreasurer => 'Trésorier';

  @override
  String get offlineLoginRoleSecretary => 'Secrétaire';

  @override
  String get offlineLoginRoleDepartmentLeader => 'Responsable de département';

  @override
  String get offlineLoginRoleMember => 'Membre';

  @override
  String get offlineLoginRoleVisitor => 'Visiteur';

  @override
  String get offlineLoginDemoButton => 'Connexion hors ligne (démo)';

  @override
  String get homeNotConnected =>
      'Vous n\'êtes pas connecté. Connectez-vous pour voir les modules autorisés.';

  @override
  String homeConnectedAs(String role) {
    return 'Connecté en tant que : $role';
  }

  @override
  String get homeLogoutButton => 'Déconnexion';

  @override
  String get actionCancel => 'Annuler';

  @override
  String get actionCreate => 'Créer';

  @override
  String get actionSave => 'Enregistrer';

  @override
  String get adminFamiliesTitle => 'Familles';

  @override
  String get adminFamiliesRefresh => 'Actualiser';

  @override
  String get adminFamiliesEmpty =>
      'Aucune famille enregistrée localement.\nAjoutez une famille : elle sera sauvegardée hors ligne.';

  @override
  String get adminFamilyUnnamed => '(Sans nom)';

  @override
  String get adminFamilyNoAddress => 'Adresse non renseignée';

  @override
  String adminFamilyLoadError(String error) {
    return 'Impossible de charger les familles locales.\n$error';
  }

  @override
  String get adminFamilyNewTitle => 'Nouvelle famille';

  @override
  String get adminFamilyNameLabel => 'Nom de la famille';

  @override
  String get adminFamilyAddressLabel => 'Adresse';

  @override
  String get adminFamilySaved => 'Famille enregistrée localement.';

  @override
  String adminFailure(String error) {
    return 'Échec : $error';
  }

  @override
  String get adminUsersTitle => 'Utilisateurs & rôles';

  @override
  String get adminUsersShortTitle => 'Utilisateurs';

  @override
  String get adminUsersOfflineEmpty =>
      'Gestion des utilisateurs/rôles indisponible hors ligne.\nConnectez-vous au backend pour gérer les comptes.';

  @override
  String get adminUsersApiEmpty => 'Aucun utilisateur chargé depuis l\'API.';

  @override
  String adminUsersUnavailable(String error) {
    return 'Utilisateurs/rôles indisponibles (hors ligne ou API inaccessible).\nCette gestion nécessite le backend.\n\nDétail : $error';
  }

  @override
  String adminUserRoleStatus(String role, String status) {
    return 'Rôle : $role · $status';
  }

  @override
  String get adminUserActive => 'Actif';

  @override
  String get adminUserInactive => 'Inactif';

  @override
  String get adminUserNewTitle => 'Nouvel utilisateur';

  @override
  String get adminUserPhoneLabel => 'Téléphone (+243...)';

  @override
  String get adminUserPasswordLabel => 'Mot de passe (min 8)';

  @override
  String get adminUserRoleLabel => 'Rôle';

  @override
  String adminUserEditTitle(String phone) {
    return 'Modifier $phone';
  }

  @override
  String get adminUserActiveLabel => 'Actif';

  @override
  String get adminUserCreated => 'Utilisateur créé.';

  @override
  String get adminUserUpdated => 'Utilisateur mis à jour.';

  @override
  String get adminAuditTitle => 'Journal d\'audit';

  @override
  String get adminAuditOfflineEmpty =>
      'Aucune connexion API active. Le journal d\'audit serveur n\'est pas disponible hors ligne.\nUtilisez le Journal d\'audit local pour les actions enregistrées sur cet appareil.';

  @override
  String get adminAuditApiEmpty =>
      'Aucune entrée d\'audit chargée depuis l\'API.';

  @override
  String adminAuditUnavailable(String error) {
    return 'Journal d\'audit serveur indisponible (hors ligne ou API inaccessible).\nUtilisez le Journal d\'audit local.\n\nDétail : $error';
  }

  @override
  String adminAuditEntity(String id, String created) {
    return 'Entité : $id\n$created';
  }

  @override
  String get departmentLeaderIdLabel => 'Responsable (ID membre, optionnel)';

  @override
  String get departmentLeaderIdHint =>
      'Laisser vide pour ne pas affecter de responsable';

  @override
  String get departmentShowArchived => 'Archivés';

  @override
  String get departmentShowActive => 'Actifs';

  @override
  String supervisionAnonymityNotice(int threshold) {
    return 'Les totaux globaux sont visibles dès le premier enregistrement. Les ventilations détaillées restent masquées en dessous de $threshold personnes pour protéger l\'anonymat.';
  }

  @override
  String get supervisionCountsTitle => 'Volumes enregistrés';

  @override
  String get treasuryNoConfirmedDonations => 'Aucun don confirmé disponible';

  @override
  String treasuryLinkedDonationInfo(String donationId) {
    return 'Rattachement : $donationId';
  }

  @override
  String get syncNowButton => 'Synchroniser';

  @override
  String get syncUpToDate => 'Données synchronisées';

  @override
  String get syncInProgress => 'Synchronisation en cours…';

  @override
  String get syncServerUnreachable =>
      'Serveur injoignable. Vos données restent enregistrées sur l\'appareil.';

  @override
  String syncRejectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enregistrements refusés par le serveur',
      one: '1 enregistrement refusé par le serveur',
    );
    return '$_temp0';
  }

  @override
  String get actionCall => 'Appeler';

  @override
  String get actionSms => 'SMS';

  @override
  String get actionWhatsapp => 'WhatsApp';

  @override
  String get actionEmail => 'E-mail';

  @override
  String get actionClear => 'Effacer';

  @override
  String get actionClose => 'Fermer';

  @override
  String get actionCopy => 'Copier';

  @override
  String get actionDelete => 'Supprimer';

  @override
  String get actionDuplicate => 'Dupliquer';

  @override
  String get actionEdit => 'Modifier';

  @override
  String get actionExportCsv => 'Exporter en CSV';

  @override
  String get actionPrint => 'Imprimer';

  @override
  String get actionPrintAndShare => 'Imprimer, partager, exporter';

  @override
  String get actionRefresh => 'Actualiser';

  @override
  String get actionRemove => 'Retirer';

  @override
  String get actionRestore => 'Restaurer';

  @override
  String get actionSendPdf => 'Envoyer en PDF';

  @override
  String get actionShare => 'Partager';

  @override
  String get actionUnavailable => 'Action indisponible sur cet appareil.';

  @override
  String get copiedNotice => 'Copié dans le presse-papiers.';

  @override
  String phoneCopiedNotice(String phone) {
    return 'Numéro $phone copié : composez-le depuis votre téléphone.';
  }

  @override
  String get deletedNotice => 'Supprimé (restaurable depuis la corbeille).';

  @override
  String get restoredNotice => 'Restauré.';

  @override
  String get savedNotice => 'Enregistré.';

  @override
  String get notProvided => 'Non renseigné';

  @override
  String get optionNone => 'Aucun';

  @override
  String get phoneLabel => 'Téléphone';

  @override
  String get createdAtLabel => 'Créé le';

  @override
  String get recordNotFound => 'Élément introuvable.';

  @override
  String get serverUnavailable =>
      'Serveur injoignable. Réessayez lorsque la connexion est rétablie.';

  @override
  String get churchName =>
      'Centre d\'Évangélisation et de Discipolat Le Chandelier';

  @override
  String reportGeneratedAt(String date) {
    return 'Généré le $date';
  }

  @override
  String get demoModeNotice =>
      'Mode démo : les données restent sur cet appareil. Connectez-vous au serveur pour synchroniser et gérer les comptes.';

  @override
  String get filterDeleted => 'Corbeille';

  @override
  String get filterPeriod => 'Période';

  @override
  String get showAmounts => 'Afficher les montants';

  @override
  String get hideAmounts => 'Masquer les montants';

  @override
  String deleteConfirmTitle(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get deleteConfirmMessage =>
      'La fiche sera retirée des listes. Elle reste dans la corbeille et peut être restaurée.';

  @override
  String get operationSearchHint =>
      'Rechercher par catégorie, description, référence…';

  @override
  String get operationDateLabel => 'Date de l\'opération';

  @override
  String get operationDepartmentLabel => 'Département (optionnel)';

  @override
  String get operationProjectLabel => 'Projet (optionnel)';

  @override
  String get operationProjectShortLabel => 'Projet';

  @override
  String get operationReferenceLabel => 'Référence';

  @override
  String get operationLinkedDonationLabel => 'Don rattaché';

  @override
  String get operationDetailTitle => 'Détail de l\'opération';

  @override
  String get operationVoucherTitle => 'Bon d\'opération';

  @override
  String get treasuryEditTitle => 'Corriger l\'opération';

  @override
  String get syncStateLabel => 'État de synchronisation';

  @override
  String get syncDoneLabel => 'Synchronisé';

  @override
  String get restoreLinkedDonationError =>
      'Impossible de restaurer : le don associé est déjà rattaché à une autre opération.';

  @override
  String get donationLocked =>
      'Ce don est confirmé ou échoué : il ne peut plus être modifié.';

  @override
  String get donationEditTitle => 'Modifier le don';

  @override
  String get donationDateLabel => 'Date du don';

  @override
  String get donationDonorHelper => 'Nom du donateur, ou choisissez un membre';

  @override
  String get donationDonorLinked => 'Lié à la fiche membre';

  @override
  String get donationDonorRequired =>
      'Indiquez le donateur ou cochez « Don anonyme »';

  @override
  String get donationNotesShortLabel => 'Note';

  @override
  String get donationSearchHint => 'Rechercher par donateur, note ou reçu';

  @override
  String get paymentMethodLabel => 'Moyen de paiement';

  @override
  String get paymentMethodCash => 'Espèces';

  @override
  String get receiptTitle => 'Reçu';

  @override
  String get receiptProvisionalTitle => 'Reçu provisoire';

  @override
  String get emailInvalid => 'Adresse e-mail invalide';

  @override
  String get memberAddButton => 'Ajouter un membre';

  @override
  String get memberPickTooltip => 'Choisir un membre';

  @override
  String get memberBirthDateLabel => 'Date de naissance';

  @override
  String get memberMarriageDateLabel => 'Date de mariage';

  @override
  String get memberStatusStaffOnly => 'Seul le personnel modifie le statut.';

  @override
  String get memberNoFamilyYet => 'Aucune famille enregistrée.';

  @override
  String get profileOpenMember => 'Ouvrir ma fiche';

  @override
  String get profileNoMember => 'Aucune fiche membre liée à ce compte';

  @override
  String get changePasswordTitle => 'Changer le mot de passe';

  @override
  String get currentPasswordLabel => 'Mot de passe actuel';

  @override
  String get newPasswordLabel => 'Nouveau mot de passe';

  @override
  String get confirmPasswordLabel => 'Confirmer le nouveau mot de passe';

  @override
  String get passwordTooShort => 'Au moins 8 caractères';

  @override
  String get passwordMismatch => 'Les mots de passe ne correspondent pas';

  @override
  String get changePasswordDone => 'Mot de passe modifié.';

  @override
  String get familyEditTitle => 'Modifier la famille';

  @override
  String get familyEmpty => 'Aucune famille. Ajoutez-en une avec le bouton +.';

  @override
  String get familyHeadLabel => 'Chef de famille';

  @override
  String familyReportTitle(String name) {
    return 'Famille $name';
  }

  @override
  String get familySearchHint => 'Rechercher une famille ou une adresse';

  @override
  String get adminUserMemberLabel => 'Fiche membre liée';

  @override
  String get adminUserResetPassword => 'Réinitialiser le mot de passe';

  @override
  String get adminUserSelfNotice =>
      'Vous ne pouvez pas changer votre propre rôle ni vous désactiver.';

  @override
  String get departmentSearchHint => 'Rechercher un département';

  @override
  String get departmentInactiveLabel => 'Inactif';

  @override
  String get departmentLeaderAssigned => 'Responsable désigné';

  @override
  String get departmentLeaderPastorOnly =>
      'Seul le pasteur désigne le responsable.';

  @override
  String departmentAsLeader(String name) {
    return '$name (responsable)';
  }

  @override
  String departmentMemberAdded(String name) {
    return '$name ajouté au département.';
  }

  @override
  String departmentMemberRemoveTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String get departmentMemberRemoveMessage =>
      'Le membre reste dans l\'annuaire ; seule son appartenance à ce département est retirée.';

  @override
  String departmentArchiveTitle(String name) {
    return 'Archiver « $name » ?';
  }

  @override
  String get departmentArchiveMessage =>
      'Le département sera archivé. Il reste consultable et peut être restauré.';

  @override
  String get treasuryDirectionLabelShort => 'Sens';

  @override
  String get auditEntityUser => 'Compte';

  @override
  String get auditEntityMembership => 'Affectation';

  @override
  String get auditActionPasswordChange => 'Mot de passe changé';

  @override
  String get adminAuditFilterAll => 'Tout';

  @override
  String adminAuditBy(String author, String date) {
    return 'Par $author · $date';
  }

  @override
  String get adminAuditSystemAuthor => 'Système';

  @override
  String get adminAuditLoadMore => 'Afficher plus';

  @override
  String adminAuditCount(int shown, int total) {
    return '$shown sur $total entrées';
  }

  @override
  String get adminAuditNoDetail => 'Aucun champ modifié à afficher.';

  @override
  String get adminAuditFieldsTitle => 'Champs modifiés';

  @override
  String get adminAuditEmptyValue => '(vide)';

  @override
  String get adminAuditYes => 'Oui';

  @override
  String get adminAuditNo => 'Non';

  @override
  String get navHome => 'Accueil';

  @override
  String get navDirectory => 'Annuaire';

  @override
  String get navDepartments => 'Départements';

  @override
  String get navGiving => 'Dons';

  @override
  String get navProfile => 'Profil';

  @override
  String get homeGreetingMorning => 'Bonjour';

  @override
  String get homeGreetingEvening => 'Bonsoir';

  @override
  String get homeHighlightsSection => 'À la une';

  @override
  String get homeSpacesSection => 'Mes espaces';

  @override
  String get carouselSundayTitle => 'Culte dominical';

  @override
  String get carouselSundayBody =>
      'Chaque dimanche, toute la famille du Chandelier se rassemble pour adorer.';

  @override
  String get carouselDevotionTitle => 'Dévotions de l\'aube';

  @override
  String get carouselDevotionBody =>
      'Du mardi au vendredi, de 6 h à 8 h : commencez la journée dans la prière.';

  @override
  String get carouselGiveTitle => 'Semer avec joie';

  @override
  String get carouselGiveBody =>
      'Dîmes et offrandes en quelques gestes, même sans connexion.';

  @override
  String get carouselGiveAction => 'Donner maintenant';

  @override
  String get carouselServeTitle => 'Servir ensemble';

  @override
  String get carouselServeBody =>
      'Découvrez les départements et trouvez votre place dans le service.';

  @override
  String get carouselServeAction => 'Voir les départements';

  @override
  String get carouselJoinTitle => 'Votre espace membre';

  @override
  String get carouselJoinBody =>
      'Connectez-vous pour retrouver vos dons, vos départements et les annonces.';

  @override
  String get carouselJoinAction => 'Se connecter';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'Aucune notification pour le moment.';

  @override
  String get notificationsMarkAllRead => 'Tout marquer comme lu';

  @override
  String get notificationsClear => 'Tout effacer';

  @override
  String get notificationsWelcomeTitle => 'Bienvenue !';

  @override
  String notificationsWelcomeBody(String role) {
    return 'Vous êtes connecté en tant que $role.';
  }

  @override
  String get notificationsOfflineTitle => 'Hors connexion';

  @override
  String get notificationsOfflineBody =>
      'Vos modifications restent sur l\'appareil et partiront dès le retour du réseau.';

  @override
  String get notificationsBackOnlineTitle => 'Connexion rétablie';

  @override
  String get notificationsBackOnlineBody =>
      'Vos données sont de nouveau synchronisées.';

  @override
  String get notificationsRejectedTitle => 'Modifications refusées';

  @override
  String notificationsRejectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications ont été refusées par le serveur.',
      one: '1 modification a été refusée par le serveur.',
    );
    return '$_temp0 Consultez l\'accueil pour la corriger.';
  }

  @override
  String get notificationsExpenseToApproveTitle => 'Dépense à approuver';

  @override
  String get notificationsExpenseToPayTitle => 'Dépense à payer';

  @override
  String get notificationsCountToRecheckTitle => 'Bordereau à recompter';

  @override
  String get notificationsExpenseApprovedTitle => 'Votre dépense est approuvée';

  @override
  String get notificationsExpenseRejectedTitle => 'Votre dépense est refusée';

  @override
  String get notificationsExpensePaidTitle => 'Votre dépense est payée';

  @override
  String notificationsTodoBody(String label, String amount) {
    return '$label · $amount';
  }

  @override
  String get notificationsJustNow => 'À l\'instant';

  @override
  String notificationsMinutesAgo(int count) {
    return 'Il y a $count min';
  }

  @override
  String notificationsHoursAgo(int count) {
    return 'Il y a $count h';
  }

  @override
  String notificationsDaysAgo(int count) {
    return 'Il y a $count j';
  }

  @override
  String get notificationsOpen => 'Ouvrir les notifications';

  @override
  String get notificationsDismiss => 'Fermer';

  @override
  String get accTitle => 'Comptabilité';

  @override
  String get accAccountsTitle => 'Caisses et comptes';

  @override
  String get accAccountLabel => 'Caisse';

  @override
  String get accCategoryLabel => 'Rubrique';

  @override
  String get accRequiredField => 'Champ obligatoire';

  @override
  String get accInvalidAmount => 'Montant invalide';

  @override
  String get accOperationDate => 'Date de l\'opération';

  @override
  String get accNotesLabel => 'Remarques';

  @override
  String get accStatusLabel => 'Statut';

  @override
  String get accEmptyList => 'Aucun élément pour le moment.';

  @override
  String get accSavedNotice => 'Enregistré.';

  @override
  String get accQueuedNotice =>
      'Pas de réseau : enregistré sur l\'appareil, envoi automatique au retour du réseau.';

  @override
  String get accOfflineActionError =>
      'Cette action demande une connexion au serveur.';

  @override
  String accCachedNotice(String date) {
    return 'Hors ligne : données du $date';
  }

  @override
  String accOutboxTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envois en attente',
      one: '1 envoi en attente',
    );
    return '$_temp0';
  }

  @override
  String get accOutboxSend => 'Envoyer maintenant';

  @override
  String accOutboxSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments envoyés.',
      one: '1 élément envoyé.',
      zero: 'Rien n\'a pu être envoyé.',
    );
    return '$_temp0';
  }

  @override
  String get accOutboxDiscard => 'Écarter';

  @override
  String accOutboxOperationLabel(String description) {
    return 'Opération : $description';
  }

  @override
  String accOutboxExpenseLabel(String description) {
    return 'Demande de dépense : $description';
  }

  @override
  String accOutboxSheetLabel(String date, String label) {
    return 'Bordereau $label du $date';
  }

  @override
  String get accNewOperation => 'Nouvelle opération';

  @override
  String get accJournalTitle => 'Journal des opérations';

  @override
  String get accIsReversal => 'Contre-écriture d\'une opération antérieure.';

  @override
  String get accReverseTitle => 'Contre-écriture';

  @override
  String get accReverseHint =>
      'Une opération inverse annule celle-ci dans le mois en cours. L\'originale reste visible.';

  @override
  String get accReverseReason => 'Motif de la correction';

  @override
  String get accReverseAction => 'Contre-écriture';

  @override
  String get accTransferTitle => 'Transfert ou change';

  @override
  String get accTransferHint =>
      'Entre deux caisses de même devise : transfert. Entre USD et CDF : change au taux indiqué ou au taux du jour enregistré.';

  @override
  String get accTransferFrom => 'Caisse de départ';

  @override
  String get accTransferTo => 'Caisse d\'arrivée';

  @override
  String get accRatesTitle => 'Taux de change';

  @override
  String get accRatesHint =>
      'Nombre de francs congolais pour 1 dollar. Le dernier taux enregistré s\'applique jusqu\'au suivant.';

  @override
  String get accNewRate => 'Taux du jour';

  @override
  String get accRateLabel => 'Taux (CDF pour 1 USD)';

  @override
  String get accRateOptionalHint =>
      'Laisser vide pour utiliser le taux du jour enregistré';

  @override
  String get accRateSource => 'Source (marché, banque…)';

  @override
  String accRateValue(String value) {
    return '1 USD = $value CDF';
  }

  @override
  String get accNoRate => 'Aucun taux enregistré pour ce mois';

  @override
  String get accSheetsTitle => 'Bordereaux de comptage';

  @override
  String get accSheetsHint =>
      'Les offrandes d\'un culte sont comptées par deux personnes. Un écart entre les deux comptages est signalé et doit être expliqué.';

  @override
  String get accNewSheet => 'Nouveau bordereau';

  @override
  String get accServiceLabel => 'Culte';

  @override
  String get accServiceLabelHint => 'Ex. Culte dominical LUMIÈRE 42';

  @override
  String get accServiceDate => 'Date du culte';

  @override
  String get accBilletageTitle => 'Billetage';

  @override
  String get accCountHidden => 'Masqué jusqu\'au second comptage';

  @override
  String accBillLabel(String face) {
    return 'Billets de $face';
  }

  @override
  String accCountTotal(String total) {
    return 'Total compté : $total';
  }

  @override
  String get accAllocationTitle => 'Ventilation par rubrique';

  @override
  String get accAddLine => 'Ajouter une rubrique';

  @override
  String get accAllocationOk => 'La ventilation correspond au billetage.';

  @override
  String accAllocationGap(String amount) {
    return 'Reste à ventiler : $amount';
  }

  @override
  String get accAllocationMismatch =>
      'La ventilation doit être égale au total du billetage.';

  @override
  String get accSaveFirstCount => 'Enregistrer le premier comptage';

  @override
  String get accFirstCount => 'Premier comptage';

  @override
  String get accSecondCount => 'Second comptage';

  @override
  String get accSecondCountHint =>
      'Recomptez sans regarder le premier comptage, puis saisissez votre billetage.';

  @override
  String get accSaveSecondCount => 'Enregistrer le second comptage';

  @override
  String get accGapLabel => 'Écart';

  @override
  String accGapShort(String amount) {
    return 'Écart $amount';
  }

  @override
  String get accGapComment => 'Explication de l\'écart';

  @override
  String get accPostSheet => 'Comptabiliser';

  @override
  String get accSheetStatusWaiting => 'En attente du second comptage';

  @override
  String get accSheetStatusMatching => 'Comptages concordants';

  @override
  String get accSheetStatusGap => 'Écart entre les comptages';

  @override
  String get accSheetStatusPosted => 'Comptabilisé';

  @override
  String get accExpensesTitle => 'Demandes de dépense';

  @override
  String get accExpensesHint =>
      'Le demandeur soumet, le pasteur approuve, le trésorier paie depuis une caisse.';

  @override
  String get accNewExpense => 'Nouvelle demande';

  @override
  String get accExpenseReason => 'Objet de la dépense';

  @override
  String get accSubmitExpense => 'Soumettre la demande';

  @override
  String get accRequestedOn => 'Demandée le';

  @override
  String get accDecisionComment => 'Commentaire';

  @override
  String get accApprove => 'Approuver';

  @override
  String get accReject => 'Refuser';

  @override
  String get accPay => 'Payer depuis cette caisse';

  @override
  String get accCancelExpense => 'Annuler la demande';

  @override
  String get accExpenseStatusSubmitted => 'En attente d\'approbation';

  @override
  String get accExpenseStatusApproved => 'Approuvée, à payer';

  @override
  String get accExpenseStatusRejected => 'Refusée';

  @override
  String get accExpenseStatusPaid => 'Payée';

  @override
  String get accExpenseStatusCancelled => 'Annulée';

  @override
  String get accAttachmentsTitle => 'Justificatifs';

  @override
  String get accAttachmentAdd => 'Ajouter';

  @override
  String get accAttachmentAdded => 'Justificatif ajouté.';

  @override
  String get accAttachmentsEmpty => 'Aucun justificatif (photo ou PDF).';

  @override
  String get accClosingTitle => 'Clôtures mensuelles';

  @override
  String get accClosingHint =>
      'Un mois clôturé ne se modifie plus : toute correction passe par une contre-écriture dans un mois ouvert.';

  @override
  String get accCloseAction => 'Clôturer le mois';

  @override
  String accCloseTitle(String month) {
    return 'Clôturer $month ?';
  }

  @override
  String get accCloseWarning =>
      'Les opérations de ce mois ne pourront plus être modifiées ni supprimées.';

  @override
  String accClosedOn(String date) {
    return 'Clôturé le $date';
  }

  @override
  String get accNoClosedMonth => 'Aucun mois clôturé.';

  @override
  String get accPreviousMonth => 'Mois précédent';

  @override
  String get accNextMonth => 'Mois suivant';

  @override
  String get accPreviousYear => 'Année précédente';

  @override
  String get accNextYear => 'Année suivante';

  @override
  String get accReportTitle => 'Rapport mensuel';

  @override
  String accReportDocumentTitle(String month) {
    return 'Rapport financier de $month';
  }

  @override
  String get accMonthClosed => 'Mois clôturé';

  @override
  String get accMonthOpen => 'Mois ouvert (provisoire)';

  @override
  String get accThisMonth => 'Ce mois';

  @override
  String get accVariation => 'Variation';

  @override
  String get accTotalIncome => 'Total des recettes';

  @override
  String get accTotalExpenses => 'Total des dépenses';

  @override
  String get accResult => 'Résultat du mois';

  @override
  String get accPreviousResult => 'Résultat du mois précédent';

  @override
  String accIncomeOf(String currency) {
    return 'Recettes $currency';
  }

  @override
  String accExpensesOf(String currency) {
    return 'Dépenses $currency';
  }

  @override
  String get accOpening => 'Solde initial';

  @override
  String get accClosing => 'Solde final';

  @override
  String get accConsolidatedTitle => 'Total consolidé en USD';

  @override
  String get accCashTotal => 'Trésorerie totale';

  @override
  String get accSheetsCount => 'Bordereaux du mois';

  @override
  String get accPendingExpenses => 'Demandes de dépense en cours';

  @override
  String get accUnassignedOperations => 'Opérations anciennes sans caisse';

  @override
  String get accGapsTitle => 'Écarts de comptage';

  @override
  String get accStatementsTitle => 'Relevés Mobile Money';

  @override
  String get accStatementsHint =>
      'Comparez le relevé de l\'opérateur avec les dons de l\'application. Le rapprochement ne confirme jamais un don : seule la confirmation de l\'opérateur le fait.';

  @override
  String get accNewStatement => 'Nouveau relevé';

  @override
  String get accPeriodStart => 'Début de période';

  @override
  String get accPeriodEnd => 'Fin de période';

  @override
  String get accStatementPaste => 'Lignes du relevé';

  @override
  String get accStatementFormat =>
      'Une ligne par paiement : référence;date;montant;frais (copiez depuis le relevé ou un tableur).';

  @override
  String accStatementPreview(int count, String fees, String total) {
    return '$count lignes lues · total $total · frais $fees';
  }

  @override
  String accStatementRejected(String lines) {
    return 'Lignes illisibles : $lines';
  }

  @override
  String get accStatementIncomplete =>
      'Choisissez une caisse Mobile Money et collez au moins une ligne.';

  @override
  String accLinesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes',
      one: '1 ligne',
    );
    return '$_temp0';
  }

  @override
  String get accReconciliationTitle => 'Rapprochement';

  @override
  String get accReconciled => 'Relevé et application concordent.';

  @override
  String get accNotReconciled => 'Des différences sont à vérifier.';

  @override
  String get accReconcileNoConfirm =>
      'Aucun don n\'est confirmé par cet écran.';

  @override
  String get accStatementTotal => 'Total du relevé';

  @override
  String get accAppTotal => 'Dons confirmés dans l\'application';

  @override
  String get accFeesTotal => 'Frais de l\'opérateur';

  @override
  String get accMatched => 'Concordants';

  @override
  String get accAmountMismatch => 'Montants différents';

  @override
  String accAppAmount(String amount) {
    return 'Montant dans l\'application : $amount';
  }

  @override
  String get accStatementOnly => 'Sur le relevé seulement';

  @override
  String get accAppOnly => 'Dans l\'application seulement';

  @override
  String get accRecordFees => 'Enregistrer les frais en dépense';

  @override
  String get accFeesRecorded => 'Frais enregistrés en dépense.';

  @override
  String get accAttestationTitle => 'Attestation annuelle';

  @override
  String accAttestationDocumentTitle(int year) {
    return 'Attestation de dons $year';
  }

  @override
  String accAttestationIntro(String name, int year) {
    return 'Nous attestons que $name a fait les dons suivants au cours de l\'année $year.';
  }

  @override
  String get accAttestationMember => 'Membre';

  @override
  String get accAttestationNoMember =>
      'Votre compte n\'est relié à aucune fiche membre.';

  @override
  String get accAttestationNumber => 'Numéro';

  @override
  String accAttestationTotal(String currency) {
    return 'Total des dons ($currency)';
  }

  @override
  String accAttestationTithes(String currency) {
    return 'Dont dîmes ($currency)';
  }

  @override
  String get accDonationType => 'Type';

  @override
  String get accDonationTypeSpecial => 'Don spécial';

  @override
  String get accReceiptNumber => 'N° de reçu';

  @override
  String get accPendingTitle => 'Dons à encaisser';

  @override
  String get accPendingHint =>
      'Dons confirmés qui ne sont encore dans aucune caisse. Les dons Mobile Money y entrent seuls à leur confirmation. Encaissez un don en espèces quand l\'argent est dans la caisse, sauf s\'il est déjà compté dans le bordereau du culte.';

  @override
  String get accPendingEmpty => 'Tous les dons confirmés sont dans une caisse.';

  @override
  String get accPendingCash => 'Encaisser';

  @override
  String get accPendingCashAll => 'Tout encaisser';

  @override
  String get accPendingCashAllWarning =>
      'Chaque don entre dans la caisse de son moyen de paiement et de sa devise. Vérifiez qu\'aucun de ces dons n\'est déjà compté dans un bordereau, sinon il serait compté deux fois.';

  @override
  String get accPendingNoAccount =>
      'Aucune caisse active pour ce moyen de paiement et cette devise.';

  @override
  String accPendingTarget(String account) {
    return 'Caisse : $account';
  }

  @override
  String accPendingCashed(String account) {
    return 'Don encaissé dans « $account ».';
  }

  @override
  String accPendingCashAllDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dons encaissés.',
      one: '1 don encaissé.',
      zero: 'Aucun don encaissé.',
    );
    return '$_temp0';
  }

  @override
  String accPendingBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dons confirmés à encaisser',
      one: '1 don confirmé à encaisser',
    );
    return '$_temp0';
  }

  @override
  String get refreshDone => 'Données actualisées.';

  @override
  String get refreshFailed =>
      'Actualisation impossible : vérifiez la connexion.';

  @override
  String get accSettingsTitle => 'Paramètres de la comptabilité';

  @override
  String get accSettingsHint =>
      'Créez vos caisses et vos rubriques. Une caisse ou une rubrique désactivée n\'est plus proposée dans les formulaires, mais son historique est conservé.';

  @override
  String get accSettingsSaved => 'Paramètre enregistré.';

  @override
  String get accSettingsNewAccount => 'Nouvelle caisse';

  @override
  String get accSettingsNewCategory => 'Nouvelle rubrique';

  @override
  String get accSettingsCategories => 'Rubriques';

  @override
  String get accSettingsIncome => 'Recettes';

  @override
  String get accSettingsExpense => 'Dépenses';

  @override
  String get accSettingsName => 'Nom';

  @override
  String get accSettingsKind => 'Type de caisse';

  @override
  String get accSettingsOpening => 'Solde de départ';

  @override
  String get accKindCash => 'Espèces';

  @override
  String get accKindBank => 'Banque';

  @override
  String get panelOpen => 'Réglages de la page';

  @override
  String get navExpand => 'Déplier le menu';

  @override
  String get navCollapse => 'Replier le menu';

  @override
  String get accPanelTitle => 'Réglages de la comptabilité';

  @override
  String get accPanelSettingsHint =>
      'Créer ou désactiver des caisses et des rubriques';

  @override
  String get accPanelRatesHint => 'Taux du dollar en francs congolais';

  @override
  String get accPanelClosingHint => 'Figer un mois terminé';

  @override
  String get accPanelStatementsHint => 'Comparer avec les relevés Mobile Money';

  @override
  String get accPanelAttestationHint => 'Attestation annuelle d\'un donateur';

  @override
  String get panelFiltersTitle => 'Filtres et actions';

  @override
  String get panelFilterBy => 'Afficher seulement';

  @override
  String get panelNewMemberHint => 'Inscrire une nouvelle personne';

  @override
  String get panelFamiliesHint => 'Regrouper les membres par famille';

  @override
  String get panelNewDepartmentHint =>
      'Créer un département et choisir son responsable';

  @override
  String get panelNewDonationHint => 'Enregistrer un don';

  @override
  String get panelAttestationHint => 'Attestation annuelle d\'un donateur';
}
