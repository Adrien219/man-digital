import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  void login(UserRole role) {
    final ok = container.read(authProvider.notifier).loginOffline(
          phoneNumber: '+243810000010',
          password: 'secret',
          role: role,
        );
    expect(ok, isTrue);
  }

  test('Le pasteur crée, modifie, affecte un responsable puis archive un département', () async {
    login(UserRole.pastor);
    final notifier = container.read(departmentsProvider.notifier);

    await notifier.save(
      name: ' Jeunesse ',
      description: 'Groupe des jeunes',
      leaderMemberId: 'member-7',
      isActive: true,
    );
    var items = await container.read(departmentsProvider.future);
    expect(items.length, 1);
    expect(items.single.name, 'Jeunesse');
    expect(items.single.leaderMemberId, 'member-7');

    await notifier.save(
      id: items.single.id,
      name: 'Jeunesse et études',
      description: '',
      leaderMemberId: 'member-8',
      isActive: false,
    );
    items = await container.read(departmentsProvider.future);
    expect(items.single.name, 'Jeunesse et études');
    expect(items.single.leaderMemberId, 'member-8');
    expect(items.single.isActive, isFalse);

    await notifier.archive(items.single.id);
    expect(await container.read(departmentsProvider.future), isEmpty);
    final archived = await container.read(archivedDepartmentsProvider.future);
    expect(archived.length, 1);
    expect(archived.single.deletedAt, isNotNull);

    final queue = await db.select(db.syncQueueTable).get();
    final operations = queue
        .where((q) => q.entityType == 'department')
        .map((q) => q.operation)
        .toList();
    expect(operations, contains('create'));
    expect(operations, contains('update'));
    expect(operations, contains('soft_delete'));

    final audit = await db.getAuditLogs(entityType: 'department');
    expect(audit.map((a) => a.action).toList(), contains('create'));
    expect(audit.map((a) => a.action).toList(), contains('update'));
    expect(audit.map((a) => a.action).toList(), contains('soft_delete'));
  });

  test('Une secrétaire peut gérer les départements mais pas changer le responsable', () async {
    login(UserRole.secretary);
    final notifier = container.read(departmentsProvider.notifier);

    await notifier.save(
      name: 'Accueil',
      leaderMemberId: 'member-7',
      isActive: true,
    );
    var items = await container.read(departmentsProvider.future);
    expect(items.single.leaderMemberId, isNull);

    // Affectation autorisée uniquement au pasteur / super admin.
    expect(canAssignDepartmentLeader(UserRole.secretary), isFalse);
    expect(canAssignDepartmentLeader(UserRole.pastor), isTrue);

    await notifier.save(
      id: items.single.id,
      name: 'Accueil et visiteurs',
      leaderMemberId: 'member-9',
      isActive: true,
    );
    items = await container.read(departmentsProvider.future);
    expect(items.single.name, 'Accueil et visiteurs');
    expect(items.single.leaderMemberId, isNull);
  });
}
