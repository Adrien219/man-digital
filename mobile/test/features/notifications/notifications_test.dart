import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/network/api_client.dart';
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

/// Serveur factice de `/notifications/a-faire` : renvoie la liste du moment.
class _TodoServer implements HttpClientAdapter {
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      jsonEncode(items),
      200,
      headers: <String, List<String>>{
        'content-type': <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _SignedInAuth extends AuthNotifier {
  @override
  AuthState build() => _signedIn(UserRole.pastor);
}

Map<String, dynamic> _todo(String key, String kind, String target) =>
    <String, dynamic>{
      'key': key,
      'kind': kind,
      'target': target,
      'target_id': 'x',
      'label': 'Câbles pour la sono',
      'amount': '60.00',
      'currency': 'USD',
      'at': '2026-12-20T10:00:00Z',
    };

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

  test('la bienvenue ne revient pas à chaque connexion du même compte', () {
    final AuthState signedIn = _signedIn(UserRole.treasurer);
    notifier.onAuthChanged(const AuthState(), signedIn);
    notifier.onAuthChanged(signedIn, const AuthState());
    notifier.onAuthChanged(const AuthState(), signedIn);
    expect(_kinds(container), <AppNotificationKind>[
      AppNotificationKind.welcome,
    ]);
  });

  test(
    'le travail à faire est annoncé une fois par état, avec son écran',
    () async {
      final _TodoServer server = _TodoServer();
      final ProviderContainer online = ProviderContainer(
        overrides: [
          authProvider.overrideWith(_SignedInAuth.new),
          dioProvider.overrideWithValue(Dio()..httpClientAdapter = server),
        ],
      );
      addTearDown(online.dispose);
      final NotificationsNotifier n = online.read(
        notificationsProvider.notifier,
      );
      await Future<void>.delayed(Duration.zero);

      server.items = <Map<String, dynamic>>[
        _todo('depense:1:soumise', 'depense_a_approuver', 'depense'),
        _todo('bordereau:2:en_attente', 'bordereau_a_recompter', 'bordereau'),
      ];
      await n.refreshTodo();
      List<AppNotification> items = online.read(notificationsProvider);
      expect(items.map((AppNotification i) => i.kind), <AppNotificationKind>[
        AppNotificationKind.expenseToApprove,
        AppNotificationKind.countToRecheck,
      ]);
      expect(items.first.route, '/comptabilite/depenses');
      expect(items.first.amount, '60.00 USD');
      expect(items.first.argument, 'Câbles pour la sono');

      await n.refreshTodo();
      expect(online.read(notificationsProvider), hasLength(2));

      server.items = <Map<String, dynamic>>[
        _todo('depense:1:payee', 'depense_payee', 'depense'),
      ];
      await n.refreshTodo();
      items = online.read(notificationsProvider);
      expect(items, hasLength(3));
      expect(items.first.kind, AppNotificationKind.expensePaid);
      expect(server.calls, 3);
    },
  );

  test("sans session serveur, rien n'est demandé", () async {
    await notifier.refreshTodo();
    expect(container.read(notificationsProvider), isEmpty);
  });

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
