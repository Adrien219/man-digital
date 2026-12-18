import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/supervision/models/global_overview.dart';
import 'package:man_digital/features/supervision/providers/supervision_provider.dart';

void main() {
  test(
    'Supervision pasteur : agrégats globaux utilisables dès le premier enregistrement, sans données nominatives',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });

      final bool logged = container.read(authProvider.notifier).loginOffline(
            phoneNumber: '+243810000010',
            password: 'secret',
            role: UserRole.pastor,
          );
      expect(logged, isTrue);

      await db.into(db.membersTable).insertOnConflictUpdate(
            MembersTableCompanion(
              id: const Value('member-1'),
              firstName: const Value('Marie'),
              lastName: const Value(' Mukendi'),
              status: Value(MemberStatus.visiteur.value),
            ),
          );

      final finance = container.read(financeRepositoryProvider);
      await finance.createDonation(
        DonationModel(
          id: 'don-1',
          donorId: 'member-1',
          amount: 25,
          currency: CurrencyCode.usd,
          type: DonationType.dime,
          status: DonationStatus.initie,
          createdAt: DateTime(2026, 3, 1),
        ),
      );
      await finance.applyServerConfirmation(donationId: 'don-1');

      final dep = DepartmentModel(
        id: 'dep-1',
        name: 'Jeunesse',
        createdAt: DateTime(2026, 3, 1),
      );
      await db.upsertDepartmentOffline(dep, operation: 'create');
      await db.softDeleteDepartment('dep-1');

      final overview = await container.read(globalOverviewProvider.future);

      // Totaux globaux et montants : visible immédiatement.
      expect(overview.totalMembers.isSuppressed, isFalse);
      expect(overview.totalMembers.value, 1);
      expect(overview.donationsCount.isSuppressed, isFalse);
      expect(overview.donationsCount.value, 1);
      expect(overview.usd.entries.isSuppressed, isFalse);
      expect(overview.usd.entries.value, 25);
      expect(overview.cdf.balance.isSuppressed, isFalse);
      expect(overview.cdf.balance.value, 0);

      // Ventilations par statut : protégées sous le seuil d'anonymat.
      for (final value in overview.membersByStatus.values) {
        expect(value.isSuppressed, isTrue);
      }

      expect(overview.departments.archivedCount, 1);

      final json = overview.toJson().toString().toLowerCase();
      for (final forbidden in <String>[
        'first_name',
        'last_name',
        'fullname',
        'phone',
        'email',
        'address',
        'donor_id',
        'member_id',
        'recorded_by',
      ]) {
        expect(json.contains(forbidden), isFalse, reason: '$forbidden ne doit pas apparaître');
      }
    },
  );

  test('Le seuil d’anonymat protège les petites ventilations', () {
    expect(AggregatedValue.fromCount(kAnonymityThreshold - 1).isSuppressed, isTrue);
    expect(AggregatedValue.fromCount(kAnonymityThreshold).isSuppressed, isFalse);
    expect(AggregatedValue.global(1).isSuppressed, isFalse);
  });
}
