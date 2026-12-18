import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/sync/sync_controller.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/notifications/models/app_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _storageKey = 'notifications.items';

/// Au-delà, les plus anciennes notifications sont oubliées.
const int maxStoredNotifications = 50;

/// Centre de notifications in-app, conservé sur l'appareil pour rester
/// consultable hors ligne. Les notifications push (FCM) viendront en T2.6.
class NotificationsNotifier extends Notifier<List<AppNotification>> {
  bool _offline = false;
  int _rejections = 0;

  @override
  List<AppNotification> build() {
    Future<void>.microtask(_load);
    return const <AppNotification>[];
  }

  int get unreadCount => state.where((AppNotification n) => !n.read).length;

  Future<void> _load() async {
    final List<AppNotification> stored = <AppNotification>[];
    try {
      final String? raw = (await SharedPreferences.getInstance()).getString(
        _storageKey,
      );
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
    DateTime? at,
  }) {
    final AppNotification notification = AppNotification(
      id: newUuid(),
      kind: kind,
      createdAt: at ?? DateTime.now(),
      argument: argument,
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

  /// Connexion réussie : message de bienvenue avec le rôle.
  void onAuthChanged(AuthState? previous, AuthState next) {
    if (previous?.user == null && next.user != null) {
      add(AppNotificationKind.welcome, argument: next.user!.role.value);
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
    final int rejections = next.rejections.length;
    if (rejections > _rejections) {
      add(AppNotificationKind.rejected, argument: '$rejections');
    }
    _rejections = rejections;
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
