import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/network/authed_dio_provider.dart';
import 'package:man_digital/core/sync/sync_controller.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/notifications/models/app_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _storageKey = 'notifications.items';

/// Comptes déjà accueillis sur cet appareil : la bienvenue ne se répète pas.
const String _welcomedKey = 'notifications.welcomed';

/// Clés des éléments « à faire » déjà annoncés (objet + état).
const String _seenKey = 'notifications.seen';

/// Au-delà, les clés les plus anciennes sont oubliées.
const int _maxSeenKeys = 300;

/// Écran ouvert par une notification « à faire », selon l'objet concerné.
const Map<String, String> _todoRoutes = <String, String>{
  'depense': '/comptabilite/depenses',
  'bordereau': '/comptabilite/bordereaux',
};

/// Au-delà, les plus anciennes notifications sont oubliées.
const int maxStoredNotifications = 50;

/// Centre de notifications in-app, conservé sur l'appareil pour rester
/// consultable hors ligne. Les notifications push (FCM) viendront en T2.6.
class NotificationsNotifier extends Notifier<List<AppNotification>> {
  bool _offline = false;
  int _rejections = 0;
  bool _fetchingTodo = false;
  final Set<String> _welcomed = <String>{};
  List<String> _seen = <String>[];

  @override
  List<AppNotification> build() {
    Future<void>.microtask(_load);
    return const <AppNotification>[];
  }

  int get unreadCount => state.where((AppNotification n) => !n.read).length;

  Future<void> _load() async {
    final List<AppNotification> stored = <AppNotification>[];
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _welcomed.addAll(prefs.getStringList(_welcomedKey) ?? const <String>[]);
      _seen = prefs.getStringList(_seenKey) ?? <String>[];
      final String? raw = prefs.getString(_storageKey);
      if (raw != null) {
        for (final dynamic item in jsonDecode(raw) as List<dynamic>) {
          final AppNotification? n = AppNotification.fromJson(
            item as Map<String, dynamic>,
          );
          if (n != null) stored.add(n);
        }
      }
    } catch (_) {
      // Stockage indisponible ou illisible : on repart d'une liste vide.
      return;
    }
    if (!ref.mounted || stored.isEmpty) return;
    // Les notifications reçues pendant le chargement restent en tête.
    final Set<String> known = state.map((AppNotification n) => n.id).toSet();
    state = <AppNotification>[
      ...state,
      ...stored.where((AppNotification n) => !known.contains(n.id)),
    ].take(maxStoredNotifications).toList();
  }

  Future<void> _save() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(state.map((AppNotification n) => n.toJson()).toList()),
      );
    } catch (_) {
      // Stockage indisponible : la liste reste en mémoire pour cette session.
    }
  }

  /// Ajoute une notification en tête et l'affiche en bandeau.
  AppNotification add(
    AppNotificationKind kind, {
    String? argument,
    String? amount,
    String? route,
    DateTime? at,
  }) {
    final AppNotification notification = AppNotification(
      id: newUuid(),
      kind: kind,
      createdAt: at ?? DateTime.now(),
      argument: argument,
      amount: amount,
      route: route,
    );
    state = <AppNotification>[
      notification,
      ...state,
    ].take(maxStoredNotifications).toList();
    ref.read(notificationToastProvider.notifier).show(notification);
    _save();
    return notification;
  }

  void markAllRead() {
    if (unreadCount == 0) return;
    state = state
        .map((AppNotification n) => n.read ? n : n.markRead())
        .toList();
    _save();
  }

  void remove(String id) {
    state = state.where((AppNotification n) => n.id != id).toList();
    _save();
  }

  void clear() {
    state = const <AppNotification>[];
    _save();
  }

  /// Première connexion d'un compte sur l'appareil : bienvenue avec le rôle.
  /// Les connexions suivantes (et les sessions rouvertes) n'en ajoutent pas.
  void onAuthChanged(AuthState? previous, AuthState next) {
    final String? userId = next.user?.id;
    if (previous?.user == null && userId != null && _welcomed.add(userId)) {
      add(AppNotificationKind.welcome, argument: next.user!.role.value);
      _saveList(_welcomedKey, _welcomed.toList());
    }
    if (next.user == null) {
      _offline = false;
      _rejections = 0;
    }
  }

  /// Ne réagit qu'aux résultats d'une synchronisation terminée, pour ne pas
  /// répéter « hors connexion » à chaque nouvel essai.
  void onSyncChanged(SyncStatus next) {
    if (next.isRunning) return;
    if (next.lastRunFailed && !_offline) {
      _offline = true;
      add(AppNotificationKind.offline);
    } else if (!next.lastRunFailed && _offline) {
      _offline = false;
      add(AppNotificationKind.backOnline);
    }
    if (!next.lastRunFailed) refreshTodo();
    final int rejections = next.rejections.length;
    if (rejections > _rejections) {
      add(AppNotificationKind.rejected, argument: '$rejections');
    }
    _rejections = rejections;
  }

  /// Annonce le travail qui attend l'utilisateur (dépense à approuver ou à payer,
  /// bordereau à recompter, décision sur ses demandes), une fois par état.
  Future<void> refreshTodo() async {
    if (_fetchingTodo || !ref.read(authProvider).isOnline) return;
    _fetchingTodo = true;
    try {
      final Response<List<dynamic>> response = await ref
          .read(authedDioProvider)
          .get<List<dynamic>>('/notifications/a-faire');
      if (!ref.mounted) return;
      final List<String> fresh = <String>[];
      for (final dynamic raw in (response.data ?? const <dynamic>[]).reversed) {
        if (raw is! Map<String, dynamic>) continue;
        final String key = '${raw['key']}';
        final AppNotificationKind? kind = AppNotificationKind.fromValue(
          '${raw['kind']}',
        );
        if (kind == null || _seen.contains(key) || fresh.contains(key)) {
          continue;
        }
        fresh.add(key);
        add(
          kind,
          argument: raw['label'] as String?,
          amount: '${raw['amount']} ${raw['currency']}',
          route: _todoRoutes[raw['target']],
          at: DateTime.tryParse('${raw['at']}')?.toLocal(),
        );
      }
      if (fresh.isEmpty) return;
      _seen = <String>[..._seen, ...fresh];
      if (_seen.length > _maxSeenKeys) {
        _seen = _seen.sublist(_seen.length - _maxSeenKeys);
      }
      _saveList(_seenKey, _seen);
    } on DioException {
      // Serveur injoignable : on réessaiera à la prochaine synchronisation.
    } finally {
      _fetchingTodo = false;
    }
  }

  Future<void> _saveList(String key, List<String> values) async {
    try {
      await (await SharedPreferences.getInstance()).setStringList(key, values);
    } catch (_) {
      // Stockage indisponible : l'annonce pourra se répéter au prochain lancement.
    }
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, List<AppNotification>>(
      NotificationsNotifier.new,
    );

/// Nombre de notifications non lues (pastille de la cloche).
final unreadNotificationsProvider = Provider<int>(
  (Ref ref) => ref
      .watch(notificationsProvider)
      .where((AppNotification n) => !n.read)
      .length,
);

/// Dernière notification à montrer en bandeau, `null` une fois fermée.
class NotificationToastNotifier extends Notifier<AppNotification?> {
  @override
  AppNotification? build() => null;

  void show(AppNotification notification) => state = notification;

  void dismiss() => state = null;
}

final notificationToastProvider =
    NotifierProvider<NotificationToastNotifier, AppNotification?>(
      NotificationToastNotifier.new,
    );
