import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/widgets/sync_status_card.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/auth/widgets/role_label.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Compteurs locaux (Drift) de la vue d'ensemble, lignes actives uniquement.
final adminLocalStatsProvider = FutureProvider.autoDispose<
    ({int total, int baptises, int convertis, int visiteurs, int pendingSync})>(
  (ref) async {
    ref.watch(databaseChangesProvider);
    final List<MemberModel> members =
        await ref.watch(allMembersProvider.future);
    final int pending = await ref.watch(pendingSyncCountProvider.future);
    int count(MemberStatus status) =>
        members.where((MemberModel m) => m.status == status).length;
    return (
      total: members.length,
      baptises: count(MemberStatus.membreBaptise),
      convertis: count(MemberStatus.converti),
      visiteurs: count(MemberStatus.visiteur),
      pendingSync: pending,
    );
  },
);

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserModel? user = ref.watch(authProvider).user;
    final stats = ref.watch(adminLocalStatsProvider).asData?.value;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.adminTitle)),
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/login'),
            child: Text(l10n.authLoginButton),
          ),
        ),
      );
    }
    if (!canViewDirectory(user.role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.adminTitle)),
        body: Center(child: Text(l10n.roleAccessDenied)),
      );
    }

    void stat(String members) => context.push('/members?status=$members');

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.profileTitle,
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _HeaderCard(
            name: user.phoneNumber,
            role: roleLabel(l10n, user.role),
          ),
          const SizedBox(height: 8),
          const SyncStatusCard(),
          if (!ref.watch(authProvider).isOnline) ...<Widget>[
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(l10n.demoModeNotice),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(l10n.adminOverviewTitle,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _StatCard(
                label: l10n.adminStatMembersTotal,
                value: '${stats?.total ?? 0}',
                icon: Icons.groups_outlined,
                color: scheme.primary,
                onTap: () => context.push('/members'),
              ),
              _StatCard(
                label: l10n.adminStatBaptised,
                value: '${stats?.baptises ?? 0}',
                icon: Icons.verified_outlined,
                color: Colors.teal,
                onTap: () => stat(MemberStatus.membreBaptise.value),
              ),
              _StatCard(
                label: l10n.adminStatConverts,
                value: '${stats?.convertis ?? 0}',
                icon: Icons.volunteer_activism_outlined,
                color: Colors.orange,
                onTap: () => stat(MemberStatus.converti.value),
              ),
              _StatCard(
                label: l10n.adminStatVisitors,
                value: '${stats?.visiteurs ?? 0}',
                icon: Icons.person_outline,
                color: Colors.indigo,
                onTap: () => stat(MemberStatus.visiteur.value),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(l10n.adminManagementTitle,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: <Widget>[
                if (canViewTreasury(user.role))
                  _EntryTile(
                    icon: Icons.account_balance_wallet_outlined,
                    title: l10n.adminEntryFinanceTitle,
                    subtitle: l10n.adminEntryFinanceSubtitle,
                    route: '/finance/treasury',
                  ),
                _EntryTile(
                  icon: Icons.apartment_outlined,
                  title: l10n.adminEntryDepartmentsTitle,
                  subtitle: l10n.adminEntryDepartmentsSubtitle,
                  route: '/departments',
                ),
                if (canViewSupervision(user.role))
                  _EntryTile(
                    icon: Icons.insights_outlined,
                    title: l10n.adminEntrySupervisionTitle,
                    subtitle: l10n.adminEntrySupervisionSubtitle,
                    route: '/supervision',
                  ),
                _EntryTile(
                  icon: Icons.people_alt_outlined,
                  title: l10n.adminEntryMembersTitle,
                  subtitle: l10n.adminEntryMembersSubtitle,
                  route: '/members',
                ),
                _EntryTile(
                  icon: Icons.family_restroom_outlined,
                  title: l10n.adminEntryFamiliesTitle,
                  subtitle: l10n.adminEntryFamiliesSubtitle,
                  route: '/admin/families',
                ),
                if (canManageUsersRoles(user.role))
                  _EntryTile(
                    icon: Icons.manage_accounts_outlined,
                    title: l10n.adminEntryUsersTitle,
                    subtitle: l10n.adminEntryUsersSubtitle,
                    route: '/admin/users',
                  ),
                if (canViewAuditLog(user.role) ||
                    canViewFinancialAuditOnly(user.role))
                  _EntryTile(
                    icon: Icons.history_outlined,
                    title: l10n.adminEntryLocalAuditTitle,
                    subtitle: l10n.adminEntryLocalAuditSubtitle,
                    route: '/audit',
                  ),
                if (canViewAuditLog(user.role))
                  _EntryTile(
                    icon: Icons.cloud_sync_outlined,
                    title: l10n.adminEntryServerAuditTitle,
                    subtitle: l10n.adminEntryServerAuditSubtitle,
                    route: '/admin/audit',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(route),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.name, required this.role});

  final String name;
  final String role;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 24,
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            child: const Icon(Icons.admin_panel_settings_outlined),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.adminSpaceLabel,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('$name · $role',
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(icon, color: color),
                const SizedBox(height: 10),
                Text(
                  value,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
