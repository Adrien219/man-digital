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
  final db = ref.watch(appDatabaseProvider);
  final members = await db.getActiveMembers();
  final donations = await db.getActiveDonations();
  final transactions = await db.getActiveTransactions();
  final departments = await db.getActiveDepartments();
  final pending = await db.pendingSyncCount();

  final byStatus = <String, int>{};
  for (final m in members) {
    byStatus[m.status] = (byStatus[m.status] ?? 0) + 1;
  }
  final statusAgg = <String, AggregatedValue>{
    for (final e in byStatus.entries) e.key: AggregatedValue.fromCount(e.value),
  };

  final depActive = departments.where((d) => d.isActive && d.deletedAt == null).length;
  final depArchived = departments.where((d) => d.deletedAt != null).length;
  final depNoLeader = departments
      .where((d) => d.deletedAt == null && d.leaderUserId == null && d.leaderMemberId == null)
      .length;

  final s = TreasuryCalculator.compute(donations: donations, transactions: transactions);

  AggregatedValue moneyAgg(double amount, int sample) =>
      AggregatedValue.fromAmount(amount, sampleSize: sample);

  final usdSample = donations.where((d) => d.currency.name == 'usd' || d.currency.code == 'USD').length +
      transactions.where((t) => t.currency.code == 'USD').length;
  final cdfSample = donations.where((d) => d.currency.code == 'CDF').length +
      transactions.where((t) => t.currency.code == 'CDF').length;

  return GlobalOverview(
    totalMembers: AggregatedValue.fromCount(members.length),
    membersByStatus: statusAgg,
    departments: DepartmentAggregate(
      activeCount: depActive,
      archivedCount: depArchived,
      withoutLeaderCount: depNoLeader,
    ),
    usd: CurrencyAggregates(
      entries: moneyAgg(s.usd.entries, usdSample),
      exits: moneyAgg(s.usd.exits, usdSample),
      balance: moneyAgg(s.usd.balance, usdSample),
      confirmedNotCashed: moneyAgg(s.usd.confirmedNotCashed, usdSample),
    ),
    cdf: CurrencyAggregates(
      entries: moneyAgg(s.cdf.entries, cdfSample),
      exits: moneyAgg(s.cdf.exits, cdfSample),
      balance: moneyAgg(s.cdf.balance, cdfSample),
      confirmedNotCashed: moneyAgg(s.cdf.confirmedNotCashed, cdfSample),
    ),
    donationsCount: AggregatedValue.fromCount(donations.length),
    transactionsCount: AggregatedValue.fromCount(transactions.length),
    pendingSyncCount: pending,
  );
});
