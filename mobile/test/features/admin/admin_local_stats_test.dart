import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/admin/screens/admin_dashboard_screen.dart';
import 'package:man_digital/features/members/models/member_model.dart';

void main() {
  test(
    'Les compteurs admin lisent les membres Drift actifs, y compris les statuts historiques',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });

      Future<void> insert(
        String id,
        String status, {
        DateTime? deletedAt,
      }) async {
        await db.into(db.membersTable).insertOnConflictUpdate(
              MembersTableCompanion(
                id: Value(id),
                firstName: const Value('Jean'),
                lastName: const Value('Kabila'),
                status: Value(status),
                deletedAt: Value<DateTime?>(deletedAt),
              ),
            );
      }

      await insert('m-1', MemberStatus.membreBaptise.value);
      await insert('m-2', MemberStatus.converti.value);
      await insert('m-3', MemberStatus.visiteur.value);
      // Ancien nom d'enum conservé dans une base historique.
      await insert('m-4', 'membreBaptise');
      // Suppression logique : exclue des compteurs mais conservée en base.
      await insert('m-5', MemberStatus.visiteur.value, deletedAt: DateTime(2026));

      final stats = await container.read(adminLocalStatsProvider.future);

      expect(stats.total, 4);
      expect(stats.baptises, 2);
      expect(stats.convertis, 1);
      expect(stats.visiteurs, 1);
      expect((await db.select(db.membersTable).get()).length, 5);
    },
  );
}
