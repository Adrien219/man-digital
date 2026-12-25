import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fr')];

  /// Nom complet de l'église et de l'application
  ///
  /// In fr, this message translates to:
  /// **'Centre d\'Évangélisation et de Discipolat Le Chandelier'**
  String get appTitle;

  /// Nom court pour l'en-tête
  ///
  /// In fr, this message translates to:
  /// **'C.E.D.C Le Chandelier'**
  String get appShortName;

  /// Message de bienvenue de l'écran d'accueil
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue au Centre d\'Évangélisation et de Discipolat Le Chandelier'**
  String get homeWelcome;

  /// Titre de la section des raccourcis sur l'écran d'accueil
  ///
  /// In fr, this message translates to:
  /// **'Accès rapide'**
  String get homeQuickAccessSection;

  /// Sous-titre de l'écran de connexion
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour continuer'**
  String get authLoginSubtitle;

  /// Devise de l'église
  ///
  /// In fr, this message translates to:
  /// **'Ramener les nations à genoux'**
  String get homeMotto;

  /// No description provided for @authLoginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get authLoginTitle;

  /// No description provided for @authPhoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone (+243)'**
  String get authPhoneLabel;

  /// No description provided for @authPhoneHint.
  ///
  /// In fr, this message translates to:
  /// **'+243XXXXXXXXX'**
  String get authPhoneHint;

  /// No description provided for @authPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get authPasswordLabel;

  /// No description provided for @authLoginButton.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get authLoginButton;

  /// No description provided for @authInvalidPhoneError.
  ///
  /// In fr, this message translates to:
  /// **'Format attendu : +243 suivi de 9 chiffres'**
  String get authInvalidPhoneError;

  /// No description provided for @authLogoutButton.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get authLogoutButton;

  /// No description provided for @profileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon profil'**
  String get profileTitle;

  /// No description provided for @directoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Annuaire des membres'**
  String get directoryTitle;

  /// No description provided for @memberDetailTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fiche membre'**
  String get memberDetailTitle;

  /// No description provided for @memberEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le membre'**
  String get memberEditTitle;

  /// No description provided for @memberCreateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau membre'**
  String get memberCreateTitle;

  /// No description provided for @memberFirstNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prénom'**
  String get memberFirstNameLabel;

  /// No description provided for @memberLastNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get memberLastNameLabel;

  /// No description provided for @memberEmailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get memberEmailLabel;

  /// No description provided for @memberStatusLabel.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get memberStatusLabel;

  /// No description provided for @memberStatusBaptise.
  ///
  /// In fr, this message translates to:
  /// **'Membre baptisé'**
  String get memberStatusBaptise;

  /// No description provided for @memberStatusConverti.
  ///
  /// In fr, this message translates to:
  /// **'Converti'**
  String get memberStatusConverti;

  /// No description provided for @memberStatusVisiteur.
  ///
  /// In fr, this message translates to:
  /// **'Visiteur'**
  String get memberStatusVisiteur;

  /// No description provided for @memberSaveButton.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get memberSaveButton;

  /// No description provided for @memberSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher par nom ou téléphone'**
  String get memberSearchHint;

  /// No description provided for @memberEmptyList.
  ///
  /// In fr, this message translates to:
  /// **'Aucun membre trouvé'**
  String get memberEmptyList;

  /// No description provided for @memberNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Membre introuvable'**
  String get memberNotFound;

  /// No description provided for @roleAccessDenied.
  ///
  /// In fr, this message translates to:
  /// **'Accès réservé aux responsables autorisés'**
  String get roleAccessDenied;

  /// No description provided for @offlineQueuedNotice.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré hors ligne — synchronisation prévue au retour du réseau'**
  String get offlineQueuedNotice;

  /// No description provided for @pendingSyncBadge.
  ///
  /// In fr, this message translates to:
  /// **'En attente de synchronisation'**
  String get pendingSyncBadge;

  /// Titre de la section finance sur l'écran d'accueil
  ///
  /// In fr, this message translates to:
  /// **'Finances'**
  String get homeFinanceSection;

  /// Bouton d'accès au formulaire de don
  ///
  /// In fr, this message translates to:
  /// **'Faire un don'**
  String get homeFinanceDonate;

  /// Bouton d'accès à l'historique des dons
  ///
  /// In fr, this message translates to:
  /// **'Historique des dons'**
  String get homeFinanceHistory;

  /// Bouton d'accès au tableau de bord trésorier
  ///
  /// In fr, this message translates to:
  /// **'Comptabilité / trésorerie'**
  String get homeFinanceTreasury;

  /// Badge indiquant qu'un enregistrement n'est pas encore synchronisé
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne'**
  String get offlineBadge;

  /// Titre de l'écran de saisie d'un don
  ///
  /// In fr, this message translates to:
  /// **'Nouveau don'**
  String get donationFormTitle;

  /// Titre de l'écran listant les dons
  ///
  /// In fr, this message translates to:
  /// **'Historique des dons'**
  String get donationHistoryTitle;

  /// Titre du tableau de bord trésorier
  ///
  /// In fr, this message translates to:
  /// **'Tableau de bord trésorier'**
  String get treasurerDashboardTitle;

  /// Titre de l'écran d'accès refusé
  ///
  /// In fr, this message translates to:
  /// **'Accès refusé'**
  String get financeAccessDeniedTitle;

  /// Message expliquant le refus d'accès au module trésorerie
  ///
  /// In fr, this message translates to:
  /// **'Le tableau de bord trésorier et les écritures comptables globales sont réservés aux trésoriers, aux pasteurs et aux super administrateurs.'**
  String get financeAccessDeniedMessage;

  /// Bouton de retour à l'accueil depuis un écran protégé
  ///
  /// In fr, this message translates to:
  /// **'Retour à l\'accueil'**
  String get financeBackHome;

  /// Bouton d'annulation générique du module finance
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get financeCancelButton;

  /// Message d'erreur générique du module finance
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue. Veuillez réessayer.'**
  String get financeGenericError;

  /// Libellé du champ montant
  ///
  /// In fr, this message translates to:
  /// **'Montant'**
  String get donationAmountLabel;

  /// Exemple de saisie du montant
  ///
  /// In fr, this message translates to:
  /// **'0,00'**
  String get donationAmountHint;

  /// Erreur de validation du montant
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un montant supérieur à 0'**
  String get donationAmountInvalid;

  /// Libellé du sélecteur de devise
  ///
  /// In fr, this message translates to:
  /// **'Devise'**
  String get donationCurrencyLabel;

  /// Libellé du sélecteur de type de don
  ///
  /// In fr, this message translates to:
  /// **'Type de don'**
  String get donationTypeLabel;

  /// Type de don : dîme
  ///
  /// In fr, this message translates to:
  /// **'Dîme'**
  String get donationTypeDime;

  /// Type de don : offrande
  ///
  /// In fr, this message translates to:
  /// **'Offrande'**
  String get donationTypeOffrande;

  /// Type de don : don affecté à un projet
  ///
  /// In fr, this message translates to:
  /// **'Don projet'**
  String get donationTypeProjet;

  /// Interrupteur d'option don anonyme
  ///
  /// In fr, this message translates to:
  /// **'Don anonyme'**
  String get donationAnonymousLabel;

  /// Aide sous l'interrupteur don anonyme
  ///
  /// In fr, this message translates to:
  /// **'Le don ne sera rattaché à aucun membre'**
  String get donationAnonymousHelper;

  /// Libellé du champ note
  ///
  /// In fr, this message translates to:
  /// **'Note (optionnel)'**
  String get donationNotesLabel;

  /// Exemple de note pour un don
  ///
  /// In fr, this message translates to:
  /// **'Ex. enveloppe n°12, culte du dimanche'**
  String get donationNotesHint;

  /// Bouton de soumission du formulaire de don
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le don'**
  String get donationSubmitButton;

  /// Libellé pendant l'enregistrement d'un don
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement en cours…'**
  String get donationSavingLabel;

  /// Confirmation après enregistrement hors ligne d'un don
  ///
  /// In fr, this message translates to:
  /// **'Don enregistré localement — il sera synchronisé au retour du réseau'**
  String get donationSavedOffline;

  /// Code de la devise dollar américain
  ///
  /// In fr, this message translates to:
  /// **'USD'**
  String get currencyUsd;

  /// Code de la devise franc congolais
  ///
  /// In fr, this message translates to:
  /// **'CDF'**
  String get currencyCdf;

  /// Statut d'un don créé côté mobile
  ///
  /// In fr, this message translates to:
  /// **'Initié'**
  String get donationStatusInitie;

  /// Badge d'un don non encore synchronisé
  ///
  /// In fr, this message translates to:
  /// **'En attente de sync'**
  String get donationStatusEnAttenteSync;

  /// Statut d'un don confirmé par le serveur
  ///
  /// In fr, this message translates to:
  /// **'Confirmé'**
  String get donationStatusConfirme;

  /// Statut d'un don dont le paiement a échoué
  ///
  /// In fr, this message translates to:
  /// **'Échoué'**
  String get donationStatusEchoue;

  /// Statut d'un don annulé
  ///
  /// In fr, this message translates to:
  /// **'Annulé'**
  String get donationStatusAnnule;

  /// Filtre d'historique sans restriction de devise
  ///
  /// In fr, this message translates to:
  /// **'Toutes les devises'**
  String get donationFilterAll;

  /// État vide de l'historique des dons
  ///
  /// In fr, this message translates to:
  /// **'Aucun don enregistré pour le moment'**
  String get donationEmptyList;

  /// Nombre de dons affichés dans l'historique
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun don} =1{1 don} other{{count} dons}}'**
  String donationListCount(int count);

  /// Titre de la feuille d'aperçu du reçu
  ///
  /// In fr, this message translates to:
  /// **'Aperçu du reçu'**
  String get donationReceiptTitle;

  /// Libellé du numéro de reçu
  ///
  /// In fr, this message translates to:
  /// **'N° de reçu'**
  String get donationReceiptNumberLabel;

  /// Libellé de la date du don
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get donationReceiptDateLabel;

  /// Libellé du montant sur le reçu
  ///
  /// In fr, this message translates to:
  /// **'Montant'**
  String get donationReceiptAmountLabel;

  /// Libellé du type de don sur le reçu
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get donationReceiptTypeLabel;

  /// Libellé du statut sur le reçu
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get donationReceiptStatusLabel;

  /// Indique qu'aucun numéro de reçu n'existe encore
  ///
  /// In fr, this message translates to:
  /// **'Reçu non encore émis'**
  String get donationReceiptMissing;

  /// Note affichée tant que le don n'est pas synchronisé
  ///
  /// In fr, this message translates to:
  /// **'Le reçu définitif est émis après confirmation par le serveur.'**
  String get donationReceiptPending;

  /// Libellé du donateur sur le reçu
  ///
  /// In fr, this message translates to:
  /// **'Donateur'**
  String get donationDonorLabel;

  /// Valeur affichée pour un don anonyme
  ///
  /// In fr, this message translates to:
  /// **'Donateur anonyme'**
  String get donationDonorAnonymous;

  /// Bouton de suppression logique d'un don
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get donationDeleteButton;

  /// Titre de la confirmation de suppression
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce don ?'**
  String get donationDeleteConfirmTitle;

  /// Explication de la suppression logique
  ///
  /// In fr, this message translates to:
  /// **'Le don sera retiré des listes mais conservé pour l\'audit (suppression logique, aucune suppression physique).'**
  String get donationDeleteConfirmMessage;

  /// Bouton de fermeture de la feuille de détail
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get donationDetailClose;

  /// Titre des cartes de synthèse du tableau de bord
  ///
  /// In fr, this message translates to:
  /// **'Synthèse par devise'**
  String get treasurySummaryTitle;

  /// Total des entrées de caisse ou de banque
  ///
  /// In fr, this message translates to:
  /// **'Entrées'**
  String get treasuryEntries;

  /// Total des sorties de caisse ou de banque
  ///
  /// In fr, this message translates to:
  /// **'Sorties'**
  String get treasuryExits;

  /// Solde net d'une devise
  ///
  /// In fr, this message translates to:
  /// **'Solde'**
  String get treasuryBalance;

  /// Titre du journal des opérations comptables
  ///
  /// In fr, this message translates to:
  /// **'Journal des opérations'**
  String get treasuryJournalTitle;

  /// État vide du journal des opérations
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération enregistrée'**
  String get treasuryJournalEmpty;

  /// Bouton d'ajout d'une opération comptable
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle opération'**
  String get treasuryAddOperation;

  /// Titre du formulaire d'opération comptable
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle opération'**
  String get treasuryOperationFormTitle;

  /// Libellé du sélecteur de sens comptable
  ///
  /// In fr, this message translates to:
  /// **'Sens de l\'opération'**
  String get treasuryDirectionLabel;

  /// Sens comptable : entrée
  ///
  /// In fr, this message translates to:
  /// **'Entrée'**
  String get treasuryDirectionEntree;

  /// Sens comptable : sortie
  ///
  /// In fr, this message translates to:
  /// **'Sortie'**
  String get treasuryDirectionSortie;

  /// Libellé du champ catégorie
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get treasuryCategoryLabel;

  /// Exemple de catégorie comptable
  ///
  /// In fr, this message translates to:
  /// **'Ex. salaire, loyer, offrande du culte'**
  String get treasuryCategoryHint;

  /// Libellé du champ description
  ///
  /// In fr, this message translates to:
  /// **'Description / motif'**
  String get treasuryDescriptionLabel;

  /// Exemple de description d'opération
  ///
  /// In fr, this message translates to:
  /// **'Ex. achat de chaises'**
  String get treasuryDescriptionHint;

  /// Libellé du champ référence
  ///
  /// In fr, this message translates to:
  /// **'Référence (optionnel)'**
  String get treasuryReferenceLabel;

  /// Exemple de référence de pièce comptable
  ///
  /// In fr, this message translates to:
  /// **'Ex. pièce n°2026-014'**
  String get treasuryReferenceHint;

  /// Bouton de validation d'une opération
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer l\'opération'**
  String get treasurySaveButton;

  /// Libellé pendant l'enregistrement d'une opération
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement en cours…'**
  String get treasurySavingLabel;

  /// Confirmation après enregistrement hors ligne d'une opération
  ///
  /// In fr, this message translates to:
  /// **'Opération enregistrée localement (hors ligne)'**
  String get treasurySavedOffline;

  /// Erreur générique de champ requis
  ///
  /// In fr, this message translates to:
  /// **'Ce champ est obligatoire'**
  String get treasuryFieldRequired;

  /// Titre ecran departements
  ///
  /// In fr, this message translates to:
  /// **'Départements'**
  String get departmentsTitle;

  /// Titre creation departement
  ///
  /// In fr, this message translates to:
  /// **'Nouveau département'**
  String get departmentCreateTitle;

  /// Titre edition departement
  ///
  /// In fr, this message translates to:
  /// **'Modifier le département'**
  String get departmentEditTitle;

  /// Libelle nom departement
  ///
  /// In fr, this message translates to:
  /// **'Nom du département'**
  String get departmentNameLabel;

  /// Libelle description departement
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get departmentDescriptionLabel;

  /// Libelle responsable departement
  ///
  /// In fr, this message translates to:
  /// **'Responsable (fonction)'**
  String get departmentLeaderLabel;

  /// Libelle statut actif
  ///
  /// In fr, this message translates to:
  /// **'Département actif'**
  String get departmentActiveLabel;

  /// Bouton enregistrer departement
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get departmentSaveButton;

  /// Bouton archiver departement
  ///
  /// In fr, this message translates to:
  /// **'Archiver'**
  String get departmentArchiveButton;

  /// Badge archive
  ///
  /// In fr, this message translates to:
  /// **'Département archivé'**
  String get departmentArchivedLabel;

  /// Etat vide departements
  ///
  /// In fr, this message translates to:
  /// **'Aucun département'**
  String get departmentEmpty;

  /// Erreur nom vide
  ///
  /// In fr, this message translates to:
  /// **'Nom obligatoire'**
  String get departmentNameRequired;

  /// Erreur doublon nom
  ///
  /// In fr, this message translates to:
  /// **'Ce département existe déjà'**
  String get departmentNameDuplicate;

  /// Confirmation sauvegarde
  ///
  /// In fr, this message translates to:
  /// **'Département enregistré'**
  String get departmentSaved;

  /// Confirmation archivage
  ///
  /// In fr, this message translates to:
  /// **'Département archivé'**
  String get departmentArchived;

  /// Titre vue globale
  ///
  /// In fr, this message translates to:
  /// **'Supervision'**
  String get supervisionTitle;

  /// KPI effectifs
  ///
  /// In fr, this message translates to:
  /// **'Effectifs'**
  String get supervisionKpiMembers;

  /// KPI departements actifs
  ///
  /// In fr, this message translates to:
  /// **'Départements actifs'**
  String get supervisionKpiDepartments;

  /// KPI departements archives
  ///
  /// In fr, this message translates to:
  /// **'Départements archivés'**
  String get supervisionKpiDepartmentsArchived;

  /// KPI departements sans responsable
  ///
  /// In fr, this message translates to:
  /// **'Sans responsable'**
  String get supervisionKpiDepartmentsNoLeader;

  /// KPI sync
  ///
  /// In fr, this message translates to:
  /// **'En attente de synchronisation'**
  String get supervisionKpiPendingSync;

  /// Section finance supervision
  ///
  /// In fr, this message translates to:
  /// **'Indicateurs financiers (agrégés)'**
  String get supervisionFinancialTitle;

  /// Libelle entrees
  ///
  /// In fr, this message translates to:
  /// **'Entrées'**
  String get supervisionEntries;

  /// Libelle sorties
  ///
  /// In fr, this message translates to:
  /// **'Sorties'**
  String get supervisionExits;

  /// Libelle solde
  ///
  /// In fr, this message translates to:
  /// **'Solde'**
  String get supervisionBalance;

  /// Libelle dons confirmes non encaisses
  ///
  /// In fr, this message translates to:
  /// **'Dons confirmés non encaissés'**
  String get supervisionConfirmedNotCashed;

  /// Nombre dons
  ///
  /// In fr, this message translates to:
  /// **'Nombre de dons'**
  String get supervisionDonationsCount;

  /// Nombre transactions
  ///
  /// In fr, this message translates to:
  /// **'Nombre de transactions'**
  String get supervisionTransactionsCount;

  /// Section departements
  ///
  /// In fr, this message translates to:
  /// **'Activité des départements'**
  String get supervisionByDepartment;

  /// Section statuts
  ///
  /// In fr, this message translates to:
  /// **'Répartition des effectifs'**
  String get supervisionByStatus;

  /// Seuil anonymat
  ///
  /// In fr, this message translates to:
  /// **'Données insuffisantes pour préserver l\'anonymat'**
  String get supervisionInsufficientData;

  /// Refus acces supervision
  ///
  /// In fr, this message translates to:
  /// **'Accès réservé au pasteur et à l\'administrateur'**
  String get supervisionNoAccess;

  /// Titre audit
  ///
  /// In fr, this message translates to:
  /// **'Journal d\'audit'**
  String get auditTitle;

  /// Etat vide audit
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération'**
  String get auditEmpty;

  /// Filtre tous
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get auditFilterAll;

  /// Filtre entite
  ///
  /// In fr, this message translates to:
  /// **'Type d\'entité'**
  String get auditFilterEntity;

  /// Filtre action
  ///
  /// In fr, this message translates to:
  /// **'Action'**
  String get auditFilterAction;

  /// Action creation
  ///
  /// In fr, this message translates to:
  /// **'Créé'**
  String get auditActionCreate;

  /// Action modification
  ///
  /// In fr, this message translates to:
  /// **'Modifié'**
  String get auditActionUpdate;

  /// Action suppression logique
  ///
  /// In fr, this message translates to:
  /// **'Archivé'**
  String get auditActionSoftDelete;

  /// Entite membre
  ///
  /// In fr, this message translates to:
  /// **'Membre'**
  String get auditEntityMember;

  /// Entite don
  ///
  /// In fr, this message translates to:
  /// **'Don'**
  String get auditEntityDonation;

  /// Entite transaction
  ///
  /// In fr, this message translates to:
  /// **'Transaction'**
  String get auditEntityTransaction;

  /// Entite departement
  ///
  /// In fr, this message translates to:
  /// **'Département'**
  String get auditEntityDepartment;

  /// Entite famille
  ///
  /// In fr, this message translates to:
  /// **'Famille'**
  String get auditEntityFamily;

  /// Libelle role acteur
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get auditActorRole;

  /// Titre acces refuse
  ///
  /// In fr, this message translates to:
  /// **'Accès refusé'**
  String get accessDeniedTitle;

  /// Message acces refuse
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'avez pas les droits nécessaires pour accéder à cette section.'**
  String get accessDeniedBody;

  /// Part dons confirmes non encaisses
  ///
  /// In fr, this message translates to:
  /// **'Dons confirmés non encaissés'**
  String get treasuryConfirmedNotCashed;

  /// Part entrees manuelles
  ///
  /// In fr, this message translates to:
  /// **'Encaissements / entrées manuelles'**
  String get treasuryManualEntries;

  /// Champ rattachement don
  ///
  /// In fr, this message translates to:
  /// **'Rattacher à un don confirmé (optionnel)'**
  String get treasuryLinkDonationLabel;

  /// Erreur rattachement don
  ///
  /// In fr, this message translates to:
  /// **'Seul un don confirmé peut être encaissé'**
  String get treasurySourceDonationInvalid;

  /// Libelle role responsable
  ///
  /// In fr, this message translates to:
  /// **'Responsable de département'**
  String get departmentLeaderRoleLabel;

  /// Compteur membres
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun membre} =1{1 membre} other{{count} membres}}'**
  String supervisionMembersCount(int count);

  /// Compteur departements
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun département} =1{1 département} other{{count} départements}}'**
  String supervisionDepartmentsCount(int count);

  /// No description provided for @treasuryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tableau de bord trésorier'**
  String get treasuryTitle;

  /// No description provided for @treasurySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Suivi des entrées, sorties et soldes par devise.'**
  String get treasurySubtitle;

  /// Compteur sync tresorerie
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune opération en attente de synchronisation} =1{1 opération en attente de synchronisation} other{{count} opérations en attente de synchronisation}}'**
  String treasuryPendingSync(int count);

  /// No description provided for @treasuryTransactionsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Opérations récentes'**
  String get treasuryTransactionsTitle;

  /// No description provided for @treasuryNoTransactions.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération enregistrée.'**
  String get treasuryNoTransactions;

  /// No description provided for @treasuryFormTitle.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer une opération'**
  String get treasuryFormTitle;

  /// No description provided for @treasuryDirectionIn.
  ///
  /// In fr, this message translates to:
  /// **'Entrée'**
  String get treasuryDirectionIn;

  /// No description provided for @treasuryDirectionOut.
  ///
  /// In fr, this message translates to:
  /// **'Sortie'**
  String get treasuryDirectionOut;

  /// No description provided for @treasuryCategoryRequired.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie obligatoire'**
  String get treasuryCategoryRequired;

  /// No description provided for @treasuryDescriptionRequired.
  ///
  /// In fr, this message translates to:
  /// **'Description obligatoire'**
  String get treasuryDescriptionRequired;

  /// No description provided for @syncPendingLabel.
  ///
  /// In fr, this message translates to:
  /// **'En attente de synchronisation'**
  String get syncPendingLabel;

  /// No description provided for @adminDashboardTitle.
  ///
  /// In fr, this message translates to:
  /// **'Espace administration'**
  String get adminDashboardTitle;

  /// Titre écran administration
  ///
  /// In fr, this message translates to:
  /// **'Administration'**
  String get adminTitle;

  /// En-tête cartouche administrateur
  ///
  /// In fr, this message translates to:
  /// **'Espace administrateur'**
  String get adminSpaceLabel;

  /// Section compteurs administration
  ///
  /// In fr, this message translates to:
  /// **'Vue d\'ensemble'**
  String get adminOverviewTitle;

  /// Compteur membres actifs
  ///
  /// In fr, this message translates to:
  /// **'Membres (total)'**
  String get adminStatMembersTotal;

  /// Compteur membres baptisés
  ///
  /// In fr, this message translates to:
  /// **'Baptisés'**
  String get adminStatBaptised;

  /// Compteur convertis
  ///
  /// In fr, this message translates to:
  /// **'Convertis'**
  String get adminStatConverts;

  /// Compteur visiteurs
  ///
  /// In fr, this message translates to:
  /// **'Visiteurs'**
  String get adminStatVisitors;

  /// Section entrées administration
  ///
  /// In fr, this message translates to:
  /// **'Gestion administrative'**
  String get adminManagementTitle;

  /// Entrée comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Comptabilité / trésorerie'**
  String get adminEntryFinanceTitle;

  /// Description entrée comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Entrées/sorties USD et CDF, dons, soldes'**
  String get adminEntryFinanceSubtitle;

  /// Entrée départements
  ///
  /// In fr, this message translates to:
  /// **'Départements'**
  String get adminEntryDepartmentsTitle;

  /// Description entrée départements
  ///
  /// In fr, this message translates to:
  /// **'Création, modification, archivage (sans données nominatives)'**
  String get adminEntryDepartmentsSubtitle;

  /// Entrée supervision
  ///
  /// In fr, this message translates to:
  /// **'Supervision globale (Pasteur / Admin)'**
  String get adminEntrySupervisionTitle;

  /// Description entrée supervision
  ///
  /// In fr, this message translates to:
  /// **'Indicateurs globaux de l\'église, sans données personnelles'**
  String get adminEntrySupervisionSubtitle;

  /// Entrée annuaire
  ///
  /// In fr, this message translates to:
  /// **'Membres'**
  String get adminEntryMembersTitle;

  /// Description entrée annuaire
  ///
  /// In fr, this message translates to:
  /// **'Consulter, rechercher, modifier les fiches'**
  String get adminEntryMembersSubtitle;

  /// Entrée création membre
  ///
  /// In fr, this message translates to:
  /// **'Nouveau membre'**
  String get adminEntryNewMemberTitle;

  /// Description création membre
  ///
  /// In fr, this message translates to:
  /// **'Créer une fiche membre'**
  String get adminEntryNewMemberSubtitle;

  /// Entrée familles
  ///
  /// In fr, this message translates to:
  /// **'Familles'**
  String get adminEntryFamiliesTitle;

  /// Description entrée familles
  ///
  /// In fr, this message translates to:
  /// **'Créer et consulter les foyers (local, hors ligne)'**
  String get adminEntryFamiliesSubtitle;

  /// Entrée utilisateurs
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs & rôles'**
  String get adminEntryUsersTitle;

  /// Description entrée utilisateurs
  ///
  /// In fr, this message translates to:
  /// **'Gestion des comptes (nécessite API backend)'**
  String get adminEntryUsersSubtitle;

  /// Entrée audit local
  ///
  /// In fr, this message translates to:
  /// **'Journal d\'audit (local)'**
  String get adminEntryLocalAuditTitle;

  /// Description audit local
  ///
  /// In fr, this message translates to:
  /// **'Actions enregistrées sur cet appareil (hors ligne)'**
  String get adminEntryLocalAuditSubtitle;

  /// Entrée audit serveur
  ///
  /// In fr, this message translates to:
  /// **'Journal d\'audit (serveur)'**
  String get adminEntryServerAuditTitle;

  /// Description audit serveur
  ///
  /// In fr, this message translates to:
  /// **'Nécessite la connexion API backend'**
  String get adminEntryServerAuditSubtitle;

  /// Carte synchronisation
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation locale'**
  String get adminSyncTitle;

  /// Compteur file de synchronisation
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune donnée en attente} =1{1 élément en attente de synchronisation} other{{count} éléments en attente de synchronisation}}'**
  String adminSyncPending(int count);

  /// Note explicative console admin
  ///
  /// In fr, this message translates to:
  /// **'Cette console admin couvre la comptabilité, les départements, la supervision globale, les membres, familles, utilisateurs/rôles et l\'audit. Les compteurs et écritures utilisent la base locale (hors ligne) et se synchronisent quand l\'API est disponible.'**
  String get adminDescription;

  /// Sélecteur de rôle pour la connexion hors ligne de démonstration
  ///
  /// In fr, this message translates to:
  /// **'Rôle (démo hors ligne)'**
  String get offlineLoginRoleLabel;

  /// Rôle super administrateur
  ///
  /// In fr, this message translates to:
  /// **'Super administrateur'**
  String get offlineLoginRoleSuperAdmin;

  /// Rôle pasteur
  ///
  /// In fr, this message translates to:
  /// **'Pasteur'**
  String get offlineLoginRolePastor;

  /// Rôle trésorier
  ///
  /// In fr, this message translates to:
  /// **'Trésorier'**
  String get offlineLoginRoleTreasurer;

  /// Rôle secrétaire
  ///
  /// In fr, this message translates to:
  /// **'Secrétaire'**
  String get offlineLoginRoleSecretary;

  /// Rôle responsable de département
  ///
  /// In fr, this message translates to:
  /// **'Responsable de département'**
  String get offlineLoginRoleDepartmentLeader;

  /// Rôle membre
  ///
  /// In fr, this message translates to:
  /// **'Membre'**
  String get offlineLoginRoleMember;

  /// Rôle visiteur
  ///
  /// In fr, this message translates to:
  /// **'Visiteur'**
  String get offlineLoginRoleVisitor;

  /// Bouton connexion hors ligne de démonstration
  ///
  /// In fr, this message translates to:
  /// **'Connexion hors ligne (démo)'**
  String get offlineLoginDemoButton;

  /// Bandeau accueil non connecte
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'êtes pas connecté. Connectez-vous pour voir les modules autorisés.'**
  String get homeNotConnected;

  /// Bandeau accueil connecte
  ///
  /// In fr, this message translates to:
  /// **'Connecté en tant que : {role}'**
  String homeConnectedAs(String role);

  /// Bouton deconnexion
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get homeLogoutButton;

  /// Bouton annuler
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get actionCancel;

  /// Bouton créer
  ///
  /// In fr, this message translates to:
  /// **'Créer'**
  String get actionCreate;

  /// Bouton enregistrer
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get actionSave;

  /// Titre écran familles admin
  ///
  /// In fr, this message translates to:
  /// **'Familles'**
  String get adminFamiliesTitle;

  /// Bouton actualiser familles
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get adminFamiliesRefresh;

  /// État vide familles
  ///
  /// In fr, this message translates to:
  /// **'Aucune famille enregistrée localement.\nAjoutez une famille : elle sera sauvegardée hors ligne.'**
  String get adminFamiliesEmpty;

  /// Famille sans nom
  ///
  /// In fr, this message translates to:
  /// **'(Sans nom)'**
  String get adminFamilyUnnamed;

  /// Adresse absente
  ///
  /// In fr, this message translates to:
  /// **'Adresse non renseignée'**
  String get adminFamilyNoAddress;

  /// Erreur chargement familles
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les familles locales.\n{error}'**
  String adminFamilyLoadError(String error);

  /// Titre création famille
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle famille'**
  String get adminFamilyNewTitle;

  /// Champ nom famille
  ///
  /// In fr, this message translates to:
  /// **'Nom de la famille'**
  String get adminFamilyNameLabel;

  /// Champ adresse famille
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get adminFamilyAddressLabel;

  /// Confirmation famille
  ///
  /// In fr, this message translates to:
  /// **'Famille enregistrée localement.'**
  String get adminFamilySaved;

  /// Message échec générique
  ///
  /// In fr, this message translates to:
  /// **'Échec : {error}'**
  String adminFailure(String error);

  /// Titre gestion utilisateurs
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs & rôles'**
  String get adminUsersTitle;

  /// Titre court utilisateurs
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs'**
  String get adminUsersShortTitle;

  /// État hors ligne utilisateurs
  ///
  /// In fr, this message translates to:
  /// **'Gestion des utilisateurs/rôles indisponible hors ligne.\nConnectez-vous au backend pour gérer les comptes.'**
  String get adminUsersOfflineEmpty;

  /// État vide utilisateurs
  ///
  /// In fr, this message translates to:
  /// **'Aucun utilisateur chargé depuis l\'API.'**
  String get adminUsersApiEmpty;

  /// Erreur utilisateurs
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs/rôles indisponibles (hors ligne ou API inaccessible).\nCette gestion nécessite le backend.\n\nDétail : {error}'**
  String adminUsersUnavailable(String error);

  /// Rôle et statut utilisateur
  ///
  /// In fr, this message translates to:
  /// **'Rôle : {role} · {status}'**
  String adminUserRoleStatus(String role, String status);

  /// Statut actif
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get adminUserActive;

  /// Statut inactif
  ///
  /// In fr, this message translates to:
  /// **'Inactif'**
  String get adminUserInactive;

  /// Titre création utilisateur
  ///
  /// In fr, this message translates to:
  /// **'Nouvel utilisateur'**
  String get adminUserNewTitle;

  /// Champ téléphone
  ///
  /// In fr, this message translates to:
  /// **'Téléphone (+243...)'**
  String get adminUserPhoneLabel;

  /// Champ mot de passe
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe (min 8)'**
  String get adminUserPasswordLabel;

  /// Champ rôle
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get adminUserRoleLabel;

  /// Titre modification utilisateur
  ///
  /// In fr, this message translates to:
  /// **'Modifier {phone}'**
  String adminUserEditTitle(String phone);

  /// Interrupteur actif
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get adminUserActiveLabel;

  /// Confirmation création utilisateur
  ///
  /// In fr, this message translates to:
  /// **'Utilisateur créé.'**
  String get adminUserCreated;

  /// Confirmation mise à jour utilisateur
  ///
  /// In fr, this message translates to:
  /// **'Utilisateur mis à jour.'**
  String get adminUserUpdated;

  /// Titre journal audit serveur
  ///
  /// In fr, this message translates to:
  /// **'Journal d\'audit'**
  String get adminAuditTitle;

  /// État hors ligne audit serveur
  ///
  /// In fr, this message translates to:
  /// **'Aucune connexion API active. Le journal d\'audit serveur n\'est pas disponible hors ligne.\nUtilisez le Journal d\'audit local pour les actions enregistrées sur cet appareil.'**
  String get adminAuditOfflineEmpty;

  /// État vide audit serveur
  ///
  /// In fr, this message translates to:
  /// **'Aucune entrée d\'audit chargée depuis l\'API.'**
  String get adminAuditApiEmpty;

  /// Erreur audit serveur
  ///
  /// In fr, this message translates to:
  /// **'Journal d\'audit serveur indisponible (hors ligne ou API inaccessible).\nUtilisez le Journal d\'audit local.\n\nDétail : {error}'**
  String adminAuditUnavailable(String error);

  /// Détail ligne audit
  ///
  /// In fr, this message translates to:
  /// **'Entité : {id}\n{created}'**
  String adminAuditEntity(String id, String created);

  /// Affectation optionnelle responsable par identifiant
  ///
  /// In fr, this message translates to:
  /// **'Responsable (ID membre, optionnel)'**
  String get departmentLeaderIdLabel;

  /// Aide affectation responsable
  ///
  /// In fr, this message translates to:
  /// **'Laisser vide pour ne pas affecter de responsable'**
  String get departmentLeaderIdHint;

  /// Filtre départements archivés
  ///
  /// In fr, this message translates to:
  /// **'Archivés'**
  String get departmentShowArchived;

  /// Filtre départements actifs
  ///
  /// In fr, this message translates to:
  /// **'Actifs'**
  String get departmentShowActive;

  /// Explication règle anonymat
  ///
  /// In fr, this message translates to:
  /// **'Les totaux globaux sont visibles dès le premier enregistrement. Les ventilations détaillées restent masquées en dessous de {threshold} personnes pour protéger l\'anonymat.'**
  String supervisionAnonymityNotice(int threshold);

  /// Section volumes dons et transactions
  ///
  /// In fr, this message translates to:
  /// **'Volumes enregistrés'**
  String get supervisionCountsTitle;

  /// Aucun don à rattacher
  ///
  /// In fr, this message translates to:
  /// **'Aucun don confirmé disponible'**
  String get treasuryNoConfirmedDonations;

  /// Don lié à l'opération
  ///
  /// In fr, this message translates to:
  /// **'Rattachement : {donationId}'**
  String treasuryLinkedDonationInfo(String donationId);

  /// Lance la synchronisation avec le serveur
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser'**
  String get syncNowButton;

  /// Aucune écriture en attente
  ///
  /// In fr, this message translates to:
  /// **'Données synchronisées'**
  String get syncUpToDate;

  /// Envoi ou réception en cours
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation en cours…'**
  String get syncInProgress;

  /// Dernière synchronisation échouée
  ///
  /// In fr, this message translates to:
  /// **'Serveur injoignable. Vos données restent enregistrées sur l\'appareil.'**
  String get syncServerUnreachable;

  /// Écritures refusées à corriger
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 enregistrement refusé par le serveur} other{{count} enregistrements refusés par le serveur}}'**
  String syncRejectedTitle(int count);

  /// No description provided for @actionCall.
  ///
  /// In fr, this message translates to:
  /// **'Appeler'**
  String get actionCall;

  /// No description provided for @actionSms.
  ///
  /// In fr, this message translates to:
  /// **'SMS'**
  String get actionSms;

  /// No description provided for @actionWhatsapp.
  ///
  /// In fr, this message translates to:
  /// **'WhatsApp'**
  String get actionWhatsapp;

  /// No description provided for @actionEmail.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get actionEmail;

  /// No description provided for @actionClear.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get actionClear;

  /// No description provided for @actionClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get actionClose;

  /// No description provided for @actionCopy.
  ///
  /// In fr, this message translates to:
  /// **'Copier'**
  String get actionCopy;

  /// No description provided for @actionDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get actionDelete;

  /// No description provided for @actionDuplicate.
  ///
  /// In fr, this message translates to:
  /// **'Dupliquer'**
  String get actionDuplicate;

  /// No description provided for @actionEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get actionEdit;

  /// No description provided for @actionExportCsv.
  ///
  /// In fr, this message translates to:
  /// **'Exporter en CSV'**
  String get actionExportCsv;

  /// No description provided for @actionPrint.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer'**
  String get actionPrint;

  /// No description provided for @actionPrintAndShare.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer, partager, exporter'**
  String get actionPrintAndShare;

  /// No description provided for @actionRefresh.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get actionRefresh;

  /// No description provided for @actionRemove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get actionRemove;

  /// No description provided for @actionRestore.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get actionRestore;

  /// No description provided for @actionSendPdf.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer en PDF'**
  String get actionSendPdf;

  /// No description provided for @actionShare.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get actionShare;

  /// No description provided for @actionUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Action indisponible sur cet appareil.'**
  String get actionUnavailable;

  /// No description provided for @copiedNotice.
  ///
  /// In fr, this message translates to:
  /// **'Copié dans le presse-papiers.'**
  String get copiedNotice;

  /// Sur ordinateur, Appeler et SMS copient le numéro.
  ///
  /// In fr, this message translates to:
  /// **'Numéro {phone} copié : composez-le depuis votre téléphone.'**
  String phoneCopiedNotice(String phone);

  /// No description provided for @deletedNotice.
  ///
  /// In fr, this message translates to:
  /// **'Supprimé (restaurable depuis la corbeille).'**
  String get deletedNotice;

  /// No description provided for @restoredNotice.
  ///
  /// In fr, this message translates to:
  /// **'Restauré.'**
  String get restoredNotice;

  /// No description provided for @savedNotice.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré.'**
  String get savedNotice;

  /// No description provided for @notProvided.
  ///
  /// In fr, this message translates to:
  /// **'Non renseigné'**
  String get notProvided;

  /// No description provided for @optionNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun'**
  String get optionNone;

  /// No description provided for @phoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get phoneLabel;

  /// No description provided for @createdAtLabel.
  ///
  /// In fr, this message translates to:
  /// **'Créé le'**
  String get createdAtLabel;

  /// No description provided for @recordNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Élément introuvable.'**
  String get recordNotFound;

  /// No description provided for @serverUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Serveur injoignable. Réessayez lorsque la connexion est rétablie.'**
  String get serverUnavailable;

  /// No description provided for @churchName.
  ///
  /// In fr, this message translates to:
  /// **'Centre d\'Évangélisation et de Discipolat Le Chandelier'**
  String get churchName;

  /// No description provided for @reportGeneratedAt.
  ///
  /// In fr, this message translates to:
  /// **'Généré le {date}'**
  String reportGeneratedAt(String date);

  /// No description provided for @demoModeNotice.
  ///
  /// In fr, this message translates to:
  /// **'Mode démo : les données restent sur cet appareil. Connectez-vous au serveur pour synchroniser et gérer les comptes.'**
  String get demoModeNotice;

  /// No description provided for @filterDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Corbeille'**
  String get filterDeleted;

  /// No description provided for @filterPeriod.
  ///
  /// In fr, this message translates to:
  /// **'Période'**
  String get filterPeriod;

  /// No description provided for @showAmounts.
  ///
  /// In fr, this message translates to:
  /// **'Afficher les montants'**
  String get showAmounts;

  /// No description provided for @hideAmounts.
  ///
  /// In fr, this message translates to:
  /// **'Masquer les montants'**
  String get hideAmounts;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer « {name} » ?'**
  String deleteConfirmTitle(String name);

  /// No description provided for @deleteConfirmMessage.
  ///
  /// In fr, this message translates to:
  /// **'La fiche sera retirée des listes. Elle reste dans la corbeille et peut être restaurée.'**
  String get deleteConfirmMessage;

  /// No description provided for @operationSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher par catégorie, description, référence…'**
  String get operationSearchHint;

  /// No description provided for @operationDateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date de l\'opération'**
  String get operationDateLabel;

  /// No description provided for @operationDepartmentLabel.
  ///
  /// In fr, this message translates to:
  /// **'Département (optionnel)'**
  String get operationDepartmentLabel;

  /// No description provided for @operationProjectLabel.
  ///
  /// In fr, this message translates to:
  /// **'Projet (optionnel)'**
  String get operationProjectLabel;

  /// No description provided for @operationProjectShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'Projet'**
  String get operationProjectShortLabel;

  /// No description provided for @operationReferenceLabel.
  ///
  /// In fr, this message translates to:
  /// **'Référence'**
  String get operationReferenceLabel;

  /// No description provided for @operationLinkedDonationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Don rattaché'**
  String get operationLinkedDonationLabel;

  /// No description provided for @operationDetailTitle.
  ///
  /// In fr, this message translates to:
  /// **'Détail de l\'opération'**
  String get operationDetailTitle;

  /// No description provided for @operationVoucherTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bon d\'opération'**
  String get operationVoucherTitle;

  /// No description provided for @treasuryEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Corriger l\'opération'**
  String get treasuryEditTitle;

  /// No description provided for @syncStateLabel.
  ///
  /// In fr, this message translates to:
  /// **'État de synchronisation'**
  String get syncStateLabel;

  /// No description provided for @syncDoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisé'**
  String get syncDoneLabel;

  /// No description provided for @restoreLinkedDonationError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de restaurer : le don associé est déjà rattaché à une autre opération.'**
  String get restoreLinkedDonationError;

  /// No description provided for @donationLocked.
  ///
  /// In fr, this message translates to:
  /// **'Ce don est confirmé ou échoué : il ne peut plus être modifié.'**
  String get donationLocked;

  /// No description provided for @donationEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le don'**
  String get donationEditTitle;

  /// No description provided for @donationDateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date du don'**
  String get donationDateLabel;

  /// No description provided for @donationDonorHelper.
  ///
  /// In fr, this message translates to:
  /// **'Nom du donateur, ou choisissez un membre'**
  String get donationDonorHelper;

  /// No description provided for @donationDonorLinked.
  ///
  /// In fr, this message translates to:
  /// **'Lié à la fiche membre'**
  String get donationDonorLinked;

  /// No description provided for @donationDonorRequired.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez le donateur ou cochez « Don anonyme »'**
  String get donationDonorRequired;

  /// No description provided for @donationNotesShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'Note'**
  String get donationNotesShortLabel;

  /// No description provided for @donationSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher par donateur, note ou reçu'**
  String get donationSearchHint;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In fr, this message translates to:
  /// **'Moyen de paiement'**
  String get paymentMethodLabel;

  /// No description provided for @paymentMethodCash.
  ///
  /// In fr, this message translates to:
  /// **'Espèces'**
  String get paymentMethodCash;

  /// No description provided for @receiptTitle.
  ///
  /// In fr, this message translates to:
  /// **'Reçu'**
  String get receiptTitle;

  /// No description provided for @receiptProvisionalTitle.
  ///
  /// In fr, this message translates to:
  /// **'Reçu provisoire'**
  String get receiptProvisionalTitle;

  /// No description provided for @emailInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail invalide'**
  String get emailInvalid;

  /// No description provided for @memberAddButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un membre'**
  String get memberAddButton;

  /// No description provided for @memberPickTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un membre'**
  String get memberPickTooltip;

  /// No description provided for @memberBirthDateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance'**
  String get memberBirthDateLabel;

  /// No description provided for @memberMarriageDateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date de mariage'**
  String get memberMarriageDateLabel;

  /// No description provided for @memberStatusStaffOnly.
  ///
  /// In fr, this message translates to:
  /// **'Seul le personnel modifie le statut.'**
  String get memberStatusStaffOnly;

  /// No description provided for @memberNoFamilyYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune famille enregistrée.'**
  String get memberNoFamilyYet;

  /// No description provided for @profileOpenMember.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir ma fiche'**
  String get profileOpenMember;

  /// No description provided for @profileNoMember.
  ///
  /// In fr, this message translates to:
  /// **'Aucune fiche membre liée à ce compte'**
  String get profileNoMember;

  /// No description provided for @changePasswordTitle.
  ///
  /// In fr, this message translates to:
  /// **'Changer le mot de passe'**
  String get changePasswordTitle;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe actuel'**
  String get currentPasswordLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le nouveau mot de passe'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordTooShort.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 8 caractères'**
  String get passwordTooShort;

  /// No description provided for @passwordMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Les mots de passe ne correspondent pas'**
  String get passwordMismatch;

  /// No description provided for @changePasswordDone.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe modifié.'**
  String get changePasswordDone;

  /// No description provided for @familyEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la famille'**
  String get familyEditTitle;

  /// No description provided for @familyEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune famille. Ajoutez-en une avec le bouton +.'**
  String get familyEmpty;

  /// No description provided for @familyHeadLabel.
  ///
  /// In fr, this message translates to:
  /// **'Chef de famille'**
  String get familyHeadLabel;

  /// No description provided for @familyReportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Famille {name}'**
  String familyReportTitle(String name);

  /// No description provided for @familySearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une famille ou une adresse'**
  String get familySearchHint;

  /// No description provided for @adminUserMemberLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fiche membre liée'**
  String get adminUserMemberLabel;

  /// No description provided for @adminUserResetPassword.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser le mot de passe'**
  String get adminUserResetPassword;

  /// No description provided for @adminUserSelfNotice.
  ///
  /// In fr, this message translates to:
  /// **'Vous ne pouvez pas changer votre propre rôle ni vous désactiver.'**
  String get adminUserSelfNotice;

  /// No description provided for @departmentSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un département'**
  String get departmentSearchHint;

  /// No description provided for @departmentInactiveLabel.
  ///
  /// In fr, this message translates to:
  /// **'Inactif'**
  String get departmentInactiveLabel;

  /// No description provided for @departmentLeaderAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Responsable désigné'**
  String get departmentLeaderAssigned;

  /// No description provided for @departmentLeaderPastorOnly.
  ///
  /// In fr, this message translates to:
  /// **'Seul le pasteur désigne le responsable.'**
  String get departmentLeaderPastorOnly;

  /// No description provided for @departmentAsLeader.
  ///
  /// In fr, this message translates to:
  /// **'{name} (responsable)'**
  String departmentAsLeader(String name);

  /// No description provided for @departmentMemberAdded.
  ///
  /// In fr, this message translates to:
  /// **'{name} ajouté au département.'**
  String departmentMemberAdded(String name);

  /// No description provided for @departmentMemberRemoveTitle.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {name} ?'**
  String departmentMemberRemoveTitle(String name);

  /// No description provided for @departmentMemberRemoveMessage.
  ///
  /// In fr, this message translates to:
  /// **'Le membre reste dans l\'annuaire ; seule son appartenance à ce département est retirée.'**
  String get departmentMemberRemoveMessage;

  /// No description provided for @departmentArchiveTitle.
  ///
  /// In fr, this message translates to:
  /// **'Archiver « {name} » ?'**
  String departmentArchiveTitle(String name);

  /// No description provided for @departmentArchiveMessage.
  ///
  /// In fr, this message translates to:
  /// **'Le département sera archivé. Il reste consultable et peut être restauré.'**
  String get departmentArchiveMessage;

  /// No description provided for @treasuryDirectionLabelShort.
  ///
  /// In fr, this message translates to:
  /// **'Sens'**
  String get treasuryDirectionLabelShort;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get auditEntityUser;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Affectation'**
  String get auditEntityMembership;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe changé'**
  String get auditActionPasswordChange;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get adminAuditFilterAll;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Par {author} · {date}'**
  String adminAuditBy(String author, String date);

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get adminAuditSystemAuthor;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Afficher plus'**
  String get adminAuditLoadMore;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'{shown} sur {total} entrées'**
  String adminAuditCount(int shown, int total);

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Aucun champ modifié à afficher.'**
  String get adminAuditNoDetail;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'Champs modifiés'**
  String get adminAuditFieldsTitle;

  /// Journal d'audit serveur.
  ///
  /// In fr, this message translates to:
  /// **'(vide)'**
  String get adminAuditEmptyValue;

  /// Valeur booléenne du journal d'audit.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get adminAuditYes;

  /// Valeur booléenne du journal d'audit.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get adminAuditNo;

  /// Onglet de la barre de navigation.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// Onglet de la barre de navigation.
  ///
  /// In fr, this message translates to:
  /// **'Annuaire'**
  String get navDirectory;

  /// Onglet de la barre de navigation.
  ///
  /// In fr, this message translates to:
  /// **'Départements'**
  String get navDepartments;

  /// Onglet de la barre de navigation.
  ///
  /// In fr, this message translates to:
  /// **'Dons'**
  String get navGiving;

  /// Onglet de la barre de navigation.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// Salutation affichée le matin et l'après-midi.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour'**
  String get homeGreetingMorning;

  /// Salutation affichée le soir.
  ///
  /// In fr, this message translates to:
  /// **'Bonsoir'**
  String get homeGreetingEvening;

  /// Titre du carrousel de l'accueil.
  ///
  /// In fr, this message translates to:
  /// **'À la une'**
  String get homeHighlightsSection;

  /// Titre des raccourcis de l'accueil.
  ///
  /// In fr, this message translates to:
  /// **'Mes espaces'**
  String get homeSpacesSection;

  /// Diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Culte dominical'**
  String get carouselSundayTitle;

  /// Diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Chaque dimanche, toute la famille du Chandelier se rassemble pour adorer.'**
  String get carouselSundayBody;

  /// Diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Dévotions de l\'aube'**
  String get carouselDevotionTitle;

  /// Diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Du mardi au vendredi, de 6 h à 8 h : commencez la journée dans la prière.'**
  String get carouselDevotionBody;

  /// Diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Semer avec joie'**
  String get carouselGiveTitle;

  /// Diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Dîmes et offrandes en quelques gestes, même sans connexion.'**
  String get carouselGiveBody;

  /// Bouton d'une diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Donner maintenant'**
  String get carouselGiveAction;

  /// Diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Servir ensemble'**
  String get carouselServeTitle;

  /// Diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Découvrez les départements et trouvez votre place dans le service.'**
  String get carouselServeBody;

  /// Bouton d'une diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Voir les départements'**
  String get carouselServeAction;

  /// Diapositive du carrousel (visiteur non connecté).
  ///
  /// In fr, this message translates to:
  /// **'Votre espace membre'**
  String get carouselJoinTitle;

  /// Diapositive du carrousel (visiteur non connecté).
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour retrouver vos dons, vos départements et les annonces.'**
  String get carouselJoinBody;

  /// Bouton d'une diapositive du carrousel.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get carouselJoinAction;

  /// Titre du centre de notifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// Centre de notifications vide.
  ///
  /// In fr, this message translates to:
  /// **'Aucune notification pour le moment.'**
  String get notificationsEmpty;

  /// Action du centre de notifications.
  ///
  /// In fr, this message translates to:
  /// **'Tout marquer comme lu'**
  String get notificationsMarkAllRead;

  /// Action du centre de notifications.
  ///
  /// In fr, this message translates to:
  /// **'Tout effacer'**
  String get notificationsClear;

  /// Notification après connexion.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue !'**
  String get notificationsWelcomeTitle;

  /// Notification après connexion.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes connecté en tant que {role}.'**
  String notificationsWelcomeBody(String role);

  /// Notification quand le serveur est injoignable.
  ///
  /// In fr, this message translates to:
  /// **'Hors connexion'**
  String get notificationsOfflineTitle;

  /// Notification quand le serveur est injoignable.
  ///
  /// In fr, this message translates to:
  /// **'Vos modifications restent sur l\'appareil et partiront dès le retour du réseau.'**
  String get notificationsOfflineBody;

  /// Notification au retour du réseau.
  ///
  /// In fr, this message translates to:
  /// **'Connexion rétablie'**
  String get notificationsBackOnlineTitle;

  /// Notification au retour du réseau.
  ///
  /// In fr, this message translates to:
  /// **'Vos données sont de nouveau synchronisées.'**
  String get notificationsBackOnlineBody;

  /// Notification quand le serveur refuse des écritures.
  ///
  /// In fr, this message translates to:
  /// **'Modifications refusées'**
  String get notificationsRejectedTitle;

  /// Notification quand le serveur refuse des écritures.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 modification a été refusée par le serveur.} other{{count} modifications ont été refusées par le serveur.}} Consultez l\'accueil pour la corriger.'**
  String notificationsRejectedBody(int count);

  /// Titre d'une notification « à faire » envoyée par le serveur.
  ///
  /// In fr, this message translates to:
  /// **'Dépense à approuver'**
  String get notificationsExpenseToApproveTitle;

  /// Titre d'une notification « à faire » envoyée par le serveur.
  ///
  /// In fr, this message translates to:
  /// **'Dépense à payer'**
  String get notificationsExpenseToPayTitle;

  /// Titre d'une notification « à faire » envoyée par le serveur.
  ///
  /// In fr, this message translates to:
  /// **'Bordereau à recompter'**
  String get notificationsCountToRecheckTitle;

  /// Titre d'une notification « à faire » envoyée par le serveur.
  ///
  /// In fr, this message translates to:
  /// **'Votre dépense est approuvée'**
  String get notificationsExpenseApprovedTitle;

  /// Titre d'une notification « à faire » envoyée par le serveur.
  ///
  /// In fr, this message translates to:
  /// **'Votre dépense est refusée'**
  String get notificationsExpenseRejectedTitle;

  /// Titre d'une notification « à faire » envoyée par le serveur.
  ///
  /// In fr, this message translates to:
  /// **'Votre dépense est payée'**
  String get notificationsExpensePaidTitle;

  /// Détail d'une notification « à faire » : objet et montant.
  ///
  /// In fr, this message translates to:
  /// **'{label} · {amount}'**
  String notificationsTodoBody(String label, String amount);

  /// Date relative d'une notification.
  ///
  /// In fr, this message translates to:
  /// **'À l\'instant'**
  String get notificationsJustNow;

  /// Date relative d'une notification.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} min'**
  String notificationsMinutesAgo(int count);

  /// Date relative d'une notification.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} h'**
  String notificationsHoursAgo(int count);

  /// Date relative d'une notification.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} j'**
  String notificationsDaysAgo(int count);

  /// Infobulle de la cloche.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir les notifications'**
  String get notificationsOpen;

  /// Fermer le bandeau de notification.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get notificationsDismiss;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Comptabilité'**
  String get accTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Caisses et comptes'**
  String get accAccountsTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Caisse'**
  String get accAccountLabel;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Rubrique'**
  String get accCategoryLabel;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Champ obligatoire'**
  String get accRequiredField;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Montant invalide'**
  String get accInvalidAmount;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Date de l\'opération'**
  String get accOperationDate;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Remarques'**
  String get accNotesLabel;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get accStatusLabel;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Aucun élément pour le moment.'**
  String get accEmptyList;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Enregistré.'**
  String get accSavedNotice;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Pas de réseau : enregistré sur l\'appareil, envoi automatique au retour du réseau.'**
  String get accQueuedNotice;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Cette action demande une connexion au serveur.'**
  String get accOfflineActionError;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne : données du {date}'**
  String accCachedNotice(String date);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 envoi en attente} other{{count} envois en attente}}'**
  String accOutboxTitle(int count);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Envoyer maintenant'**
  String get accOutboxSend;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Rien n\'a pu être envoyé.} =1{1 élément envoyé.} other{{count} éléments envoyés.}}'**
  String accOutboxSent(int count);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Écarter'**
  String get accOutboxDiscard;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Opération : {description}'**
  String accOutboxOperationLabel(String description);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Demande de dépense : {description}'**
  String accOutboxExpenseLabel(String description);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Bordereau {label} du {date}'**
  String accOutboxSheetLabel(String date, String label);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle opération'**
  String get accNewOperation;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Journal des opérations'**
  String get accJournalTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Contre-écriture d\'une opération antérieure.'**
  String get accIsReversal;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Contre-écriture'**
  String get accReverseTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Une opération inverse annule celle-ci dans le mois en cours. L\'originale reste visible.'**
  String get accReverseHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Motif de la correction'**
  String get accReverseReason;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Contre-écriture'**
  String get accReverseAction;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Transfert ou change'**
  String get accTransferTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Entre deux caisses de même devise : transfert. Entre USD et CDF : change au taux indiqué ou au taux du jour enregistré.'**
  String get accTransferHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Caisse de départ'**
  String get accTransferFrom;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Caisse d\'arrivée'**
  String get accTransferTo;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Taux de change'**
  String get accRatesTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Nombre de francs congolais pour 1 dollar. Le dernier taux enregistré s\'applique jusqu\'au suivant.'**
  String get accRatesHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Taux du jour'**
  String get accNewRate;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Taux (CDF pour 1 USD)'**
  String get accRateLabel;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Laisser vide pour utiliser le taux du jour enregistré'**
  String get accRateOptionalHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Source (marché, banque…)'**
  String get accRateSource;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'1 USD = {value} CDF'**
  String accRateValue(String value);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Aucun taux enregistré pour ce mois'**
  String get accNoRate;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Bordereaux de comptage'**
  String get accSheetsTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Les offrandes d\'un culte sont comptées par deux personnes. Un écart entre les deux comptages est signalé et doit être expliqué.'**
  String get accSheetsHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Nouveau bordereau'**
  String get accNewSheet;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Culte'**
  String get accServiceLabel;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Ex. Culte dominical LUMIÈRE 42'**
  String get accServiceLabelHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Date du culte'**
  String get accServiceDate;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Billetage'**
  String get accBilletageTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Masqué jusqu\'au second comptage'**
  String get accCountHidden;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Billets de {face}'**
  String accBillLabel(String face);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Total compté : {total}'**
  String accCountTotal(String total);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Ventilation par rubrique'**
  String get accAllocationTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une rubrique'**
  String get accAddLine;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'La ventilation correspond au billetage.'**
  String get accAllocationOk;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Reste à ventiler : {amount}'**
  String accAllocationGap(String amount);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'La ventilation doit être égale au total du billetage.'**
  String get accAllocationMismatch;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le premier comptage'**
  String get accSaveFirstCount;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Premier comptage'**
  String get accFirstCount;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Second comptage'**
  String get accSecondCount;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Recomptez sans regarder le premier comptage, puis saisissez votre billetage.'**
  String get accSecondCountHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le second comptage'**
  String get accSaveSecondCount;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Écart'**
  String get accGapLabel;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Écart {amount}'**
  String accGapShort(String amount);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Explication de l\'écart'**
  String get accGapComment;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Comptabiliser'**
  String get accPostSheet;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'En attente du second comptage'**
  String get accSheetStatusWaiting;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Comptages concordants'**
  String get accSheetStatusMatching;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Écart entre les comptages'**
  String get accSheetStatusGap;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Comptabilisé'**
  String get accSheetStatusPosted;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Demandes de dépense'**
  String get accExpensesTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Le demandeur soumet, le pasteur approuve, le trésorier paie depuis une caisse.'**
  String get accExpensesHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle demande'**
  String get accNewExpense;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Objet de la dépense'**
  String get accExpenseReason;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Soumettre la demande'**
  String get accSubmitExpense;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Demandée le'**
  String get accRequestedOn;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Commentaire'**
  String get accDecisionComment;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Approuver'**
  String get accApprove;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get accReject;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Payer depuis cette caisse'**
  String get accPay;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Annuler la demande'**
  String get accCancelExpense;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'En attente d\'approbation'**
  String get accExpenseStatusSubmitted;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Approuvée, à payer'**
  String get accExpenseStatusApproved;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Refusée'**
  String get accExpenseStatusRejected;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Payée'**
  String get accExpenseStatusPaid;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get accExpenseStatusCancelled;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Justificatifs'**
  String get accAttachmentsTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get accAttachmentAdd;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Justificatif ajouté.'**
  String get accAttachmentAdded;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Aucun justificatif (photo ou PDF).'**
  String get accAttachmentsEmpty;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Clôtures mensuelles'**
  String get accClosingTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Un mois clôturé ne se modifie plus : toute correction passe par une contre-écriture dans un mois ouvert.'**
  String get accClosingHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Clôturer le mois'**
  String get accCloseAction;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Clôturer {month} ?'**
  String accCloseTitle(String month);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Les opérations de ce mois ne pourront plus être modifiées ni supprimées.'**
  String get accCloseWarning;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Clôturé le {date}'**
  String accClosedOn(String date);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Aucun mois clôturé.'**
  String get accNoClosedMonth;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Mois précédent'**
  String get accPreviousMonth;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Mois suivant'**
  String get accNextMonth;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Année précédente'**
  String get accPreviousYear;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Année suivante'**
  String get accNextYear;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Rapport mensuel'**
  String get accReportTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Rapport financier de {month}'**
  String accReportDocumentTitle(String month);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Mois clôturé'**
  String get accMonthClosed;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Mois ouvert (provisoire)'**
  String get accMonthOpen;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Ce mois'**
  String get accThisMonth;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Variation'**
  String get accVariation;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Total des recettes'**
  String get accTotalIncome;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Total des dépenses'**
  String get accTotalExpenses;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Résultat du mois'**
  String get accResult;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Résultat du mois précédent'**
  String get accPreviousResult;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Recettes {currency}'**
  String accIncomeOf(String currency);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Dépenses {currency}'**
  String accExpensesOf(String currency);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Solde initial'**
  String get accOpening;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Solde final'**
  String get accClosing;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Total consolidé en USD'**
  String get accConsolidatedTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Trésorerie totale'**
  String get accCashTotal;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Bordereaux du mois'**
  String get accSheetsCount;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Demandes de dépense en cours'**
  String get accPendingExpenses;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Opérations anciennes sans caisse'**
  String get accUnassignedOperations;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Écarts de comptage'**
  String get accGapsTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Relevés Mobile Money'**
  String get accStatementsTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Comparez le relevé de l\'opérateur avec les dons de l\'application. Le rapprochement ne confirme jamais un don : seule la confirmation de l\'opérateur le fait.'**
  String get accStatementsHint;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Nouveau relevé'**
  String get accNewStatement;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Début de période'**
  String get accPeriodStart;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Fin de période'**
  String get accPeriodEnd;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Lignes du relevé'**
  String get accStatementPaste;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Une ligne par paiement : référence;date;montant;frais (copiez depuis le relevé ou un tableur).'**
  String get accStatementFormat;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'{count} lignes lues · total {total} · frais {fees}'**
  String accStatementPreview(int count, String fees, String total);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Lignes illisibles : {lines}'**
  String accStatementRejected(String lines);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une caisse Mobile Money et collez au moins une ligne.'**
  String get accStatementIncomplete;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 ligne} other{{count} lignes}}'**
  String accLinesCount(int count);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Rapprochement'**
  String get accReconciliationTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Relevé et application concordent.'**
  String get accReconciled;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Des différences sont à vérifier.'**
  String get accNotReconciled;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Aucun don n\'est confirmé par cet écran.'**
  String get accReconcileNoConfirm;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Total du relevé'**
  String get accStatementTotal;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Dons confirmés dans l\'application'**
  String get accAppTotal;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Frais de l\'opérateur'**
  String get accFeesTotal;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Concordants'**
  String get accMatched;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Montants différents'**
  String get accAmountMismatch;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Montant dans l\'application : {amount}'**
  String accAppAmount(String amount);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Sur le relevé seulement'**
  String get accStatementOnly;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Dans l\'application seulement'**
  String get accAppOnly;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer les frais en dépense'**
  String get accRecordFees;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Frais enregistrés en dépense.'**
  String get accFeesRecorded;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Attestation annuelle'**
  String get accAttestationTitle;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Attestation de dons {year}'**
  String accAttestationDocumentTitle(int year);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Nous attestons que {name} a fait les dons suivants au cours de l\'année {year}.'**
  String accAttestationIntro(String name, int year);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Membre'**
  String get accAttestationMember;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Votre compte n\'est relié à aucune fiche membre.'**
  String get accAttestationNoMember;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Numéro'**
  String get accAttestationNumber;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Total des dons ({currency})'**
  String accAttestationTotal(String currency);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Dont dîmes ({currency})'**
  String accAttestationTithes(String currency);

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get accDonationType;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'Don spécial'**
  String get accDonationTypeSpecial;

  /// Comptabilité
  ///
  /// In fr, this message translates to:
  /// **'N° de reçu'**
  String get accReceiptNumber;

  /// Écran des dons à encaisser.
  ///
  /// In fr, this message translates to:
  /// **'Dons à encaisser'**
  String get accPendingTitle;

  /// Écran des dons à encaisser.
  ///
  /// In fr, this message translates to:
  /// **'Dons confirmés qui ne sont encore dans aucune caisse. Les dons Mobile Money y entrent seuls à leur confirmation. Encaissez un don en espèces quand l\'argent est dans la caisse, sauf s\'il est déjà compté dans le bordereau du culte.'**
  String get accPendingHint;

  /// Écran des dons à encaisser.
  ///
  /// In fr, this message translates to:
  /// **'Tous les dons confirmés sont dans une caisse.'**
  String get accPendingEmpty;

  /// Écran des dons à encaisser.
  ///
  /// In fr, this message translates to:
  /// **'Encaisser'**
  String get accPendingCash;

  /// Écran des dons à encaisser.
  ///
  /// In fr, this message translates to:
  /// **'Tout encaisser'**
  String get accPendingCashAll;

  /// Écran des dons à encaisser.
  ///
  /// In fr, this message translates to:
  /// **'Chaque don entre dans la caisse de son moyen de paiement et de sa devise. Vérifiez qu\'aucun de ces dons n\'est déjà compté dans un bordereau, sinon il serait compté deux fois.'**
  String get accPendingCashAllWarning;

  /// Écran des dons à encaisser.
  ///
  /// In fr, this message translates to:
  /// **'Aucune caisse active pour ce moyen de paiement et cette devise.'**
  String get accPendingNoAccount;

  /// Caisse proposée pour un don à encaisser.
  ///
  /// In fr, this message translates to:
  /// **'Caisse : {account}'**
  String accPendingTarget(String account);

  /// Confirmation d'encaissement.
  ///
  /// In fr, this message translates to:
  /// **'Don encaissé dans « {account} ».'**
  String accPendingCashed(String account);

  /// Résultat de « Tout encaisser ».
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun don encaissé.} =1{1 don encaissé.} other{{count} dons encaissés.}}'**
  String accPendingCashAllDone(int count);

  /// Carte de l'accueil Comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 don confirmé à encaisser} other{{count} dons confirmés à encaisser}}'**
  String accPendingBanner(int count);

  /// Après le bouton Actualiser.
  ///
  /// In fr, this message translates to:
  /// **'Données actualisées.'**
  String get refreshDone;

  /// Échec du bouton Actualiser.
  ///
  /// In fr, this message translates to:
  /// **'Actualisation impossible : vérifiez la connexion.'**
  String get refreshFailed;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres de la comptabilité'**
  String get accSettingsTitle;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Créez vos caisses et vos rubriques. Une caisse ou une rubrique désactivée n\'est plus proposée dans les formulaires, mais son historique est conservé.'**
  String get accSettingsHint;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Paramètre enregistré.'**
  String get accSettingsSaved;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle caisse'**
  String get accSettingsNewAccount;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle rubrique'**
  String get accSettingsNewCategory;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Rubriques'**
  String get accSettingsCategories;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Recettes'**
  String get accSettingsIncome;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get accSettingsExpense;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get accSettingsName;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Type de caisse'**
  String get accSettingsKind;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Solde de départ'**
  String get accSettingsOpening;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Espèces'**
  String get accKindCash;

  /// Paramètres de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Banque'**
  String get accKindBank;

  /// Format bureau : navigation et panneau de réglages.
  ///
  /// In fr, this message translates to:
  /// **'Réglages de la page'**
  String get panelOpen;

  /// Format bureau : navigation et panneau de réglages.
  ///
  /// In fr, this message translates to:
  /// **'Déplier le menu'**
  String get navExpand;

  /// Format bureau : navigation et panneau de réglages.
  ///
  /// In fr, this message translates to:
  /// **'Replier le menu'**
  String get navCollapse;

  /// Format bureau : navigation et panneau de réglages.
  ///
  /// In fr, this message translates to:
  /// **'Réglages de la comptabilité'**
  String get accPanelTitle;

  /// Panneau des réglages de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Créer ou désactiver des caisses et des rubriques'**
  String get accPanelSettingsHint;

  /// Panneau des réglages de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Taux du dollar en francs congolais'**
  String get accPanelRatesHint;

  /// Panneau des réglages de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Figer un mois terminé'**
  String get accPanelClosingHint;

  /// Panneau des réglages de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Comparer avec les relevés Mobile Money'**
  String get accPanelStatementsHint;

  /// Panneau des réglages de la comptabilité.
  ///
  /// In fr, this message translates to:
  /// **'Attestation annuelle d\'un donateur'**
  String get accPanelAttestationHint;

  /// Panneau des réglages de la page (format bureau).
  ///
  /// In fr, this message translates to:
  /// **'Filtres et actions'**
  String get panelFiltersTitle;

  /// Panneau des réglages de la page (format bureau).
  ///
  /// In fr, this message translates to:
  /// **'Afficher seulement'**
  String get panelFilterBy;

  /// Panneau des réglages de la page (format bureau).
  ///
  /// In fr, this message translates to:
  /// **'Inscrire une nouvelle personne'**
  String get panelNewMemberHint;

  /// Panneau des réglages de la page (format bureau).
  ///
  /// In fr, this message translates to:
  /// **'Regrouper les membres par famille'**
  String get panelFamiliesHint;

  /// Panneau des réglages de la page (format bureau).
  ///
  /// In fr, this message translates to:
  /// **'Créer un département et choisir son responsable'**
  String get panelNewDepartmentHint;

  /// Panneau des réglages de la page (format bureau).
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer un don'**
  String get panelNewDonationHint;

  /// Panneau des réglages de la page (format bureau).
  ///
  /// In fr, this message translates to:
  /// **'Attestation annuelle d\'un donateur'**
  String get panelAttestationHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
