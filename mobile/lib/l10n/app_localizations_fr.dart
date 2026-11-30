// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'MAN Digital';

  @override
  String get homeWelcome =>
      'Bienvenue à la Maison d\'Adoration pour les Nations';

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
  String get homeFinanceTreasury => 'Trésorerie';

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
  String get treasuryAddOperation => 'Ajouter une opération';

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
  String get treasuryDescriptionLabel => 'Description';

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
      'Opération enregistrée localement — synchronisation prévue';

  @override
  String get treasuryFieldRequired => 'Ce champ est obligatoire';
}
