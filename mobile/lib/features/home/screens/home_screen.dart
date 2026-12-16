import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/widgets/sync_status_card.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

String _roleLabel(AppLocalizations l10n, UserRole role) {
  switch (role) {
    case UserRole.superAdmin:
      return l10n.offlineLoginRoleSuperAdmin;
    case UserRole.pastor:
      return l10n.offlineLoginRolePastor;
    case UserRole.treasurer:
      return l10n.offlineLoginRoleTreasurer;
    case UserRole.secretary:
      return l10n.offlineLoginRoleSecretary;
    case UserRole.departmentLeader:
      return l10n.offlineLoginRoleDepartmentLeader;
    case UserRole.member:
      return l10n.offlineLoginRoleMember;
    case UserRole.visitor:
      return l10n.offlineLoginRoleVisitor;
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final UserModel? user = ref.watch(authProvider).user;
    final bool showTreasury = canViewTreasurerDashboard(user?.role);
    final bool showAdmin = canViewDirectory(user?.role);
    final bool showSupervision = canViewSupervision(user?.role);
    final bool showDepartments = canConsultDepartments(user?.role);
    final bool showAudit =
        canViewAuditLog(user?.role) || canViewFinancialAuditOnly(user?.role);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.profileTitle,
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (user == null)
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.homeNotConnected,
                          style: textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => context.push('/login'),
                          icon: const Icon(Icons.login),
                          label: Text(l10n.authLoginTitle),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.homeConnectedAs(_roleLabel(l10n, user.role)),
                            style: textTheme.bodyMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () => ref.read(authProvider.notifier).logout(),
                          child: Text(l10n.homeLogoutButton),
                        ),
                      ],
                    ),
                  ),
                ),
              const SyncStatusCard(),
              const SizedBox(height: 24),
              Text(
                l10n.homeWelcome,
                style: textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.homeMotto,
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              if (showAdmin)
                FilledButton.icon(
                  onPressed: () => context.push('/admin'),
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: Text(l10n.adminDashboardTitle),
                ),
              if (showAdmin) const SizedBox(height: 12),
              if (showDepartments)
                OutlinedButton.icon(
                  onPressed: () => context.push('/departments'),
                  icon: const Icon(Icons.apartment_outlined),
                  label: Text(l10n.departmentsTitle),
                ),
              if (showDepartments) const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => context.push('/members'),
                icon: const Icon(Icons.people_outline),
                label: Text(l10n.directoryTitle),
              ),
              if (showSupervision) ...<Widget>[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.push('/supervision'),
                  icon: const Icon(Icons.insights_outlined),
                  label: Text(l10n.supervisionTitle),
                ),
              ],
              if (showAudit) ...<Widget>[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.push('/audit'),
                  icon: const Icon(Icons.history),
                  label: Text(l10n.auditTitle),
                ),
              ],
              const SizedBox(height: 28),
              Text(l10n.homeFinanceSection, style: textTheme.titleMedium),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () => context.push('/finance/donate'),
                icon: const Icon(Icons.volunteer_activism_outlined),
                label: Text(l10n.homeFinanceDonate),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.push('/finance/history'),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(l10n.homeFinanceHistory),
              ),
              if (showTreasury) ...<Widget>[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.push('/finance/treasury'),
                  icon: const Icon(Icons.account_balance_outlined),
                  label: Text(l10n.homeFinanceTreasury),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
