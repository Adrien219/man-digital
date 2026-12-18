import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/supervision/models/global_overview.dart';
import 'package:man_digital/features/supervision/providers/supervision_provider.dart';
import 'package:man_digital/features/supervision/widgets/aggregate_card.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

class SupervisionScreen extends ConsumerWidget {
  const SupervisionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    if (!canViewSupervision(user?.role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.supervisionTitle)),
        body: const AccessDeniedView(),
      );
    }
    final async = ref.watch(globalOverviewProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.supervisionTitle)),
      body: async.when(
        loading: () => const SkeletonList(withHeader: true),
        error: (e, _) => Center(child: Text(l10n.financeGenericError)),
        data: (o) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    l10n.supervisionAnonymityNotice(kAnonymityThreshold),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.supervisionKpiMembers,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              AggregateCard(
                label: l10n.supervisionKpiMembers,
                value: o.totalMembers,
                icon: Icons.groups_outlined,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AggregateCard(
                    label: l10n.memberStatusBaptise,
                    value:
                        o.membersByStatus['membre_baptise'] ??
                        const AggregatedValue.global(0),
                  ),
                  AggregateCard(
                    label: l10n.memberStatusConverti,
                    value:
                        o.membersByStatus['converti'] ??
                        const AggregatedValue.global(0),
                  ),
                  AggregateCard(
                    label: l10n.memberStatusVisiteur,
                    value:
                        o.membersByStatus['visiteur'] ??
                        const AggregatedValue.global(0),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l10n.supervisionFinancialTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text('USD', style: Theme.of(context).textTheme.labelLarge),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AggregateCard(
                    label: l10n.supervisionEntries,
                    value: o.usd.entries,
                    isMoney: true,
                  ),
                  AggregateCard(
                    label: l10n.supervisionExits,
                    value: o.usd.exits,
                    isMoney: true,
                  ),
                  AggregateCard(
                    label: l10n.supervisionBalance,
                    value: o.usd.balance,
                    isMoney: true,
                  ),
                  AggregateCard(
                    label: l10n.supervisionConfirmedNotCashed,
                    value: o.usd.confirmedNotCashed,
                    isMoney: true,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('CDF', style: Theme.of(context).textTheme.labelLarge),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AggregateCard(
                    label: l10n.supervisionEntries,
                    value: o.cdf.entries,
                    isMoney: true,
                  ),
                  AggregateCard(
                    label: l10n.supervisionExits,
                    value: o.cdf.exits,
                    isMoney: true,
                  ),
                  AggregateCard(
                    label: l10n.supervisionBalance,
                    value: o.cdf.balance,
                    isMoney: true,
                  ),
                  AggregateCard(
                    label: l10n.supervisionConfirmedNotCashed,
                    value: o.cdf.confirmedNotCashed,
                    isMoney: true,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l10n.supervisionCountsTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AggregateCard(
                    label: l10n.supervisionDonationsCount,
                    value: o.donationsCount,
                  ),
                  AggregateCard(
                    label: l10n.supervisionTransactionsCount,
                    value: o.transactionsCount,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l10n.supervisionByDepartment,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.supervisionKpiDepartments}: ${o.departments.activeCount}',
                      ),
                      Text(
                        '${l10n.supervisionKpiDepartmentsArchived}: ${o.departments.archivedCount}',
                      ),
                      Text(
                        '${l10n.supervisionKpiDepartmentsNoLeader}: ${o.departments.withoutLeaderCount}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  title: Text(l10n.supervisionKpiPendingSync),
                  trailing: Text('${o.pendingSyncCount}'),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.go('/departments'),
                    icon: const Icon(Icons.apartment_outlined),
                    label: Text(l10n.departmentsTitle),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/audit'),
                    icon: const Icon(Icons.history),
                    label: Text(l10n.auditTitle),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
