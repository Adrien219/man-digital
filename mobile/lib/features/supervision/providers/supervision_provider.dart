import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/treasury_calculator.dart';
import 'package:man_digital/features/supervision/models/global_overview.dart';

final globalOverviewProvider = FutureProvider<GlobalOverview>((ref) async {
  final user = ref.watch(authProvider).user;
  if (!canViewSupervision(user?.role)) {
    throw StateError('access_denied');
  }
  ref.watch(databaseChangesProvider);
  final db = ref.watch(appDatabaseProvider);
  final members = await db.getActiveMembers();
  final donations = await db.getActiveDonations();
  final transactions = await db.getActiveTransactions();
  final departments = await db.getActiveDepartments();
  final archivedDepartments = await db.getArchivedDepartments();
  final pending = await db.pendingSyncCount();

  final byStatus = <String, int>{};
  for (final m in members) {
    byStatus[m.status] = (byStatus[m.status] ?? 0) + 1;
  }
  final statusAgg = <String, AggregatedValue>{
    for (final e in byStatus.entries) e.key: AggregatedValue.fromCount(e.value),
  };

  final depActive = departments.where((d) => d.isActive && d.deletedAt == null).length;
  final depArchived = archivedDepartments.length;
  final depNoLeader = departments
      .where((d) => d.deletedAt == null && d.leaderUserId == null && d.leaderMemberId == null)
      .length;

  final s = TreasuryCalculator.compute(donations: donations, transactions: transactions);

  // Montants globaux : aucun identifiant de fidèle, affichés dès la première
  // écriture. Le seuil d'anonymat ne s'applique qu'aux ventilations détaillées.
  AggregatedValue moneyAgg(double amount) => AggregatedValue.global(amount);

  return GlobalOverview(
    totalMembers: AggregatedValue.global(members.length),
    membersByStatus: statusAgg,
    departments: DepartmentAggregate(
      activeCount: depActive,
      archivedCount: depArchived,
      withoutLeaderCount: depNoLeader,
    ),
    usd: CurrencyAggregates(
      entries: moneyAgg(s.usd.entries),
      exits: moneyAgg(s.usd.exits),
      balance: moneyAgg(s.usd.balance),
      confirmedNotCashed: moneyAgg(s.usd.confirmedNotCashed),
    ),
    cdf: CurrencyAggregates(
      entries: moneyAgg(s.cdf.entries),
      exits: moneyAgg(s.cdf.exits),
      balance: moneyAgg(s.cdf.balance),
      confirmedNotCashed: moneyAgg(s.cdf.confirmedNotCashed),
    ),
    donationsCount: AggregatedValue.global(donations.length),
    transactionsCount: AggregatedValue.global(transactions.length),
    pendingSyncCount: pending,
  );
});
