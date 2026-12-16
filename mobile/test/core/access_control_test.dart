import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/supervision/models/global_overview.dart';

void main() {
  group('RBAC pasteur / supervision', () {
    test('le pasteur accède à la supervision, la trésorerie et les départements', () {
      expect(canViewSupervision(UserRole.pastor), isTrue);
      expect(canViewTreasury(UserRole.pastor), isTrue);
      expect(canViewAllDonations(UserRole.pastor), isTrue);
      expect(canManageDepartments(UserRole.pastor), isTrue);
      expect(canConsultDepartments(UserRole.pastor), isTrue);
      expect(canViewAuditLog(UserRole.pastor), isTrue);
    });

    test('la supervision n’expose aucun champ nominatif', () {
      final overview = GlobalOverview(
        totalMembers: AggregatedValue.fromCount(10),
        membersByStatus: const <String, AggregatedValue>{},
        departments: const DepartmentAggregate(
          activeCount: 2,
          archivedCount: 0,
          withoutLeaderCount: 1,
        ),
        usd: CurrencyAggregates(
          entries: AggregatedValue.fromAmount(100, sampleSize: 10),
          exits: AggregatedValue.fromAmount(20, sampleSize: 10),
          balance: AggregatedValue.fromAmount(80, sampleSize: 10),
          confirmedNotCashed: AggregatedValue.fromAmount(30, sampleSize: 10),
        ),
        cdf: CurrencyAggregates(
          entries: AggregatedValue.fromAmount(1000, sampleSize: 10),
          exits: AggregatedValue.fromAmount(200, sampleSize: 10),
          balance: AggregatedValue.fromAmount(800, sampleSize: 10),
          confirmedNotCashed: AggregatedValue.fromAmount(300, sampleSize: 10),
        ),
        donationsCount: AggregatedValue.fromCount(10),
        transactionsCount: AggregatedValue.fromCount(10),
        pendingSyncCount: 0,
      );

      final json = overview.toJson().toString().toLowerCase();
      for (final forbidden in <String>[
        'first_name',
        'lastname',
        'phone',
        'email',
        'date_of_birth',
        'member_id',
        'donor_id',
      ]) {
        expect(json.contains(forbidden), isFalse, reason: '$forbidden ne doit pas apparaître');
      }
    });
  });
}
