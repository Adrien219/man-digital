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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fr')];

  /// Nom de l'application
  ///
  /// In fr, this message translates to:
  /// **'MAN Digital'**
  String get appTitle;

  /// Message de bienvenue de l'écran d'accueil
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue à la Maison d\'Adoration pour les Nations'**
  String get homeWelcome;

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
