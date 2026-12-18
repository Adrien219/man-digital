import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/sync/sync_controller.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/notifications/models/app_notification.dart';
import 'package:man_digital/features/notifications/providers/notifications_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

AuthState _signedIn(UserRole role) => AuthState(
  user: UserModel(id: 'u1', phoneNumber: '+243900000000', role: role),
  accessToken: 'jeton',
);

List<AppNotificationKind> _kinds(ProviderContainer c) =>
    c.read(notificationsProvider).map((AppNotification n) => n.kind).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer container;
  late NotificationsNotifier notifier;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    container = ProviderContainer();
    notifier = container.read(notificationsProvider.notifier);
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() => container.dispose());

  test(
    'la connexion ajoute une bienvenue avec le rôle, affichée en bandeau',
    () {
      notifier.onAuthChanged(const AuthState(), _signedIn(UserRole.treasurer));
      final AppNotification n = container.read(notificationsProvider).single;
      expect(n.kind, AppNotificationKind.welcome);
      expect(n.argument, 'treasurer');
      expect(container.read(notificationToastProvider), n);
      expect(container.read(unreadNotificationsProvider), 1);
    },
  );

  test(
    '« hors connexion » une seule fois malgré les nouveaux essais, puis « rétablie »',
    () {
      const SyncStatus failed = SyncStatus(lastRunFailed: true);
      notifier.onSyncChanged(failed);
      notifier.onSyncChanged(const SyncStatus(isRunning: true));
      notifier.onSyncChanged(failed);
      notifier.onSyncChanged(failed);
      expect(_kinds(container), <AppNotificationKind>[
        AppNotificationKind.offline,
      ]);

      notifier.onSyncChanged(const SyncStatus());
      expect(_kinds(container), <AppNotificationKind>[
        AppNotificationKind.backOnline,
        AppNotificationKind.offline,
      ]);
    },
  );

  test('une synchronisation réussie sans coupure ne notifie rien', () {
    notifier.onSyncChanged(const SyncStatus());
    expect(container.read(notificationsProvider), isEmpty);
  });

  test('les refus ne sont signalés que lorsqu’ils augmentent', () {
    notifier.onSyncChanged(const SyncStatus(rejections: <String>['a']));
    notifier.onSyncChanged(const SyncStatus(rejections: <String>['a']));
    notifier.onSyncChanged(const SyncStatus(rejections: <String>['a', 'b']));
    final List<AppNotification> items = container.read(notificationsProvider);
    expect(items.map((AppNotification n) => n.argument), <String>['2', '1']);
  });

  test('tout marquer comme lu vide la pastille', () {
    notifier.add(AppNotificationKind.offline);
    notifier.add(AppNotificationKind.backOnline);
    notifier.markAllRead();
    expect(container.read(unreadNotificationsProvider), 0);
  });

  test('la liste est conservée sur l’appareil et relue au démarrage', () async {
    notifier.add(AppNotificationKind.offline);
    await Future<void>.delayed(Duration.zero);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<dynamic> stored =
        jsonDecode(prefs.getString('notifications.items')!) as List<dynamic>;
    expect(stored, hasLength(1));

    final ProviderContainer restarted = ProviderContainer();
    addTearDown(restarted.dispose);
    restarted.read(notificationsProvider);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(_kinds(restarted), <AppNotificationKind>[
      AppNotificationKind.offline,
    ]);
  });

  test('au-delà de la limite, les plus anciennes sont oubliées', () {
    for (int i = 0; i < maxStoredNotifications + 5; i++) {
      notifier.add(AppNotificationKind.offline);
    }
    expect(
      container.read(notificationsProvider),
      hasLength(maxStoredNotifications),
    );
  });

  test('une entrée illisible est ignorée', () {
    expect(
      AppNotification.fromJson(<String, dynamic>{'kind': 'inconnu'}),
      isNull,
    );
  });
}
