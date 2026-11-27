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
