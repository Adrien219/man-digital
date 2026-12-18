import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/network/api_client.dart';
import 'package:man_digital/core/sync/sync_controller.dart';
import 'package:man_digital/core/sync/sync_store.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Responder = (int, Map<String, dynamic>) Function(
  String path,
  Map<String, dynamic> body,
);

class FakeServer implements HttpClientAdapter {
  FakeServer(this.respond);

  Responder respond;
  final List<(String, Map<String, dynamic>)> requests =
      <(String, Map<String, dynamic>)>[];

  List<Map<String, dynamic>> get syncBodies => <Map<String, dynamic>>[
        for (final (String path, Map<String, dynamic> body) in requests)
          if (path.endsWith('/sync')) body,
      ];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final Map<String, dynamic> body =
        jsonDecode(jsonEncode(options.data)) as Map<String, dynamic>;
    requests.add((options.path, body));
    final (int status, Map<String, dynamic> response) =
        respond(options.path, body);
    return ResponseBody.fromString(
      jsonEncode(response),
      status,
      headers: <String, List<String>>{
        'content-type': <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class OnlineAuth extends AuthNotifier {
  @override
  AuthState build() => const AuthState(
        user: UserModel(
          id: 'user-1',
          phoneNumber: '+243810000001',
          role: UserRole.pastor,
        ),
        accessToken: 'access',
        refreshToken: 'refresh',
      );
}

Map<String, dynamic> syncResponse(
  Map<String, dynamic> body, {
  String status = 'applied',
  String? detail,
  Map<String, dynamic> changes = const <String, dynamic>{},
  String serverTime = '2026-12-16T10:00:00.123456Z',
}) {
  return <String, dynamic>{
    'server_time': serverTime,
    'results': <Map<String, dynamic>>[
      for (final dynamic op in body['operations'] as List<dynamic>)
        <String, dynamic>{
          'op_id': (op as Map<String, dynamic>)['op_id'],
          'status': status,
          'detail': detail,
        },
    ],
    'changes': changes,
  };
}

Map<String, dynamic> serverMember(String id, {String lastName = 'Serveur'}) {
  return <String, dynamic>{
    'id': id,
    'first_name': 'Jean',
    'last_name': lastName,
    'status': 'converti',
    'date_of_birth': '1990-05-01',
    'created_at': '2026-12-01T10:00:00Z',
    'updated_at': '2026-12-01T10:00:00Z',
    'deleted_at': null,
  };
}

void main() {
  // Le renouvellement du jeton enregistre la session sur l'appareil.
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(<String, Object>{});

  late AppDatabase db;
  late FakeServer server;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeServer((_, body) => (200, syncResponse(body)));
    final Dio dio = Dio(BaseOptions(baseUrl: 'http://serveur.test/api/v1'))
      ..httpClientAdapter = server;
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        dioProvider.overrideWithValue(dio),
        authProvider.overrideWith(OnlineAuth.new),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> sync() =>
      container.read(syncControllerProvider.notifier).sync();

  Future<void> saveMember(String id, {String lastName = 'Local'}) {
    return container.read(memberRepositoryProvider).saveMember(
          member: MemberModel(
            id: id,
            firstName: 'Jean',
            lastName: lastName,
            status: MemberStatus.converti,
            dateOfBirth: DateTime(1990, 5, 1),
          ),
          isCreate: true,
        );
  }

  test('Une écriture locale est envoyée puis quitte la file', () async {
    final String id = newUuid();
    await saveMember(id);
    await sync();

    final List<dynamic> operations =
        server.syncBodies.first['operations'] as List<dynamic>;
    final Map<String, dynamic> operation =
        operations.single as Map<String, dynamic>;
    expect(operation['entity_type'], 'member');
    expect(operation['entity_id'], id);
    expect(operation['operation'], 'create');
    expect(
      (operation['payload'] as Map<String, dynamic>)['date_of_birth'],
      '1990-05-01',
    );
    expect(await db.pendingSyncCount(), 0);
  });

  test('Une nouvelle écriture déclenche seule la synchronisation', () async {
    container.listen(syncControllerProvider, (_, _) {});
    await saveMember(newUuid());
    for (int i = 0; i < 100 && await db.pendingSyncCount() > 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(await db.pendingSyncCount(), 0);
    // Laisse le tour en cours se terminer avant de fermer la base.
    await sync();
  });

  test('Serveur injoignable : rien n’est perdu', () async {
    server.respond = (_, _) => (503, <String, dynamic>{});
    await saveMember(newUuid());
    await sync();
    expect(await db.pendingSyncCount(), 1);
    expect(container.read(syncControllerProvider).lastRunFailed, isTrue);
  });

  test('Un refus garde l’écriture en file avec son motif', () async {
    server.respond = (_, body) =>
        (200, syncResponse(body, status: 'rejected', detail: 'Motif'));
    await saveMember(newUuid());
    await sync();
    expect(await db.pendingSyncCount(), 1);
    expect(
      container.read(syncControllerProvider).rejections,
      <String>['Motif'],
    );
  });

  test('Conflit : la version du serveur remplace la version locale', () async {
    final String id = newUuid();
    await saveMember(id);
    server.respond = (_, body) => (
          200,
          syncResponse(
            body,
            status: 'conflict',
            changes: <String, dynamic>{
              'member': <dynamic>[serverMember(id)],
            },
          ),
        );
    await sync();
    expect((await db.getMemberById(id))!.lastName, 'Serveur');
    expect(await db.pendingSyncCount(), 0);
  });

  test('La date du serveur est réutilisée sans perte de précision', () async {
    final String id = newUuid();
    server.respond = (_, body) => (
          200,
          syncResponse(
            body,
            changes: <String, dynamic>{
              'member': <dynamic>[serverMember(id)],
            },
          ),
        );
    await sync();
    expect(server.syncBodies.first['last_sync_at'], isNull);
    expect((await db.getMemberById(id))!.dateOfBirth, DateTime(1990, 5, 1));
    // Une fiche reçue ne doit pas être renvoyée au serveur.
    expect(await db.pendingSyncCount(), 0);

    await sync();
    expect(
      server.syncBodies.last['last_sync_at'],
      '2026-12-16T10:00:00.123456Z',
    );
  });

  test('Jeton expiré : renouvelé puis nouvel essai', () async {
    bool renewed = false;
    server.respond = (String path, Map<String, dynamic> body) {
      if (path.endsWith('/auth/refresh')) {
        renewed = true;
        return (
          200,
          <String, dynamic>{'access_token': 'a2', 'refresh_token': 'r2'},
        );
      }
      return renewed
          ? (200, syncResponse(body))
          : (401, <String, dynamic>{'detail': 'Jeton expiré'});
    };
    await saveMember(newUuid());
    await sync();
    expect(container.read(authProvider).accessToken, 'a2');
    expect(await db.pendingSyncCount(), 0);
  });

  test('Don de projet : type traduit dans les deux sens', () async {
    final String id = newUuid();
    await db.saveDonationOffline(
      DonationModel(
        id: id,
        amount: 10.1,
        currency: CurrencyCode.usd,
        type: DonationType.donProjet,
        status: DonationStatus.initie,
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    );
    final PendingEntity pending = (await db.pendingEntities()).single;
    expect(pending.payload['type'], 'projet');
    expect(pending.payload['amount'], '10.10');
    expect(DonationType.fromCode('projet'), DonationType.donProjet);
  });

  test('Migration : anciens identifiants remplacés, liens conservés', () async {
    final Directory directory =
        await Directory.systemTemp.createTemp('man_digital_test');
    addTearDown(() => directory.delete(recursive: true));
    final File file = File('${directory.path}/local.sqlite');

    final AppDatabase old = AppDatabase(NativeDatabase(file));
    await old.upsertDepartmentOffline(
      DepartmentModel(
        id: 'dep_1',
        name: 'Chorale',
        createdAt: DateTime.utc(2026, 12, 1),
      ),
      operation: 'create',
    );
    await old.saveTransactionOffline(
      FinancialTransactionModel(
        id: 'tx_1',
        direction: TransactionDirection.sortie,
        category: 'Matériel',
        amount: 5,
        currency: CurrencyCode.usd,
        description: 'Micro',
        recordedByUserId: 'local',
        departmentId: 'dep_1',
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    );
    // Revient au schéma de la version 3.
    await old.customStatement('DROP TABLE memberships_table');
    await old.customStatement(
      'ALTER TABLE donations_table DROP COLUMN payment_method',
    );
    await old.customStatement('DROP TABLE sync_state_table');
    await old.customStatement(
      'ALTER TABLE sync_queue_table DROP COLUMN last_error',
    );
    await old.customStatement('PRAGMA user_version = 3');
    await old.close();

    final AppDatabase migrated = AppDatabase(NativeDatabase(file));
    final DepartmentModel department =
        (await migrated.getActiveDepartments()).single;
    final FinancialTransactionModel entry =
        (await migrated.getActiveTransactions()).single;
    final List<PendingEntity> pending = await migrated.pendingEntities();
    await migrated.close();

    expect(isUuid(department.id), isTrue);
    expect(isUuid(entry.id), isTrue);
    expect(entry.departmentId, department.id);
    expect(
      pending.map((PendingEntity p) => p.entityId),
      <String>[department.id, entry.id],
    );
  });
}
