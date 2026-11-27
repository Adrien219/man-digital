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
}
