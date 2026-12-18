import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/widgets/brand.dart';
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

    final AppPalette palette = AppPalette.of(context);
    final List<Widget> shortcuts = <Widget>[
      if (showAdmin)
        ActionTile(
          icon: Icons.admin_panel_settings_outlined,
          label: l10n.adminDashboardTitle,
          onTap: () => context.push('/admin'),
        ),
      ActionTile(
        icon: Icons.people_outline,
        label: l10n.directoryTitle,
        onTap: () => context.push('/members'),
      ),
      if (showDepartments)
        ActionTile(
          icon: Icons.apartment_outlined,
          label: l10n.departmentsTitle,
          color: palette.info,
          onTap: () => context.push('/departments'),
        ),
      if (showSupervision)
        ActionTile(
          icon: Icons.insights_outlined,
          label: l10n.supervisionTitle,
          color: palette.success,
          onTap: () => context.push('/supervision'),
        ),
      if (showAudit)
        ActionTile(
          icon: Icons.history,
          label: l10n.auditTitle,
          color: palette.warning,
          onTap: () => context.push('/audit'),
        ),
    ];
    final List<Widget> financeTiles = <Widget>[
      ActionTile(
        icon: Icons.receipt_long_outlined,
        label: l10n.homeFinanceHistory,
        color: palette.info,
        onTap: () => context.push('/finance/history'),
      ),
      if (showTreasury)
        ActionTile(
          icon: Icons.account_balance_outlined,
          label: l10n.homeFinanceTreasury,
          color: palette.success,
          onTap: () => context.push('/finance/treasury'),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.appShortName),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.profileTitle,
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: GoldHaloBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Image.asset(
                        'assets/images/logo_horizontal.png',
                        height: 72,
                        alignment: Alignment.centerLeft,
                      ),
                      const SizedBox(height: 16),
                      Text(l10n.homeWelcome, style: textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text(
                        l10n.homeMotto,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.goldLight,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      if (user == null) ...<Widget>[
                        Text(
                          l10n.homeNotConnected,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () => context.push('/login'),
                          icon: const Icon(Icons.login),
                          label: Text(l10n.authLoginTitle),
                        ),
                      ] else
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.verified_user_outlined,
                              size: 18,
                              color: AppColors.gold,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.homeConnectedAs(
                                  _roleLabel(l10n, user.role),
                                ),
                                style: textTheme.bodyMedium,
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  ref.read(authProvider.notifier).logout(),
                              child: Text(l10n.homeLogoutButton),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SyncStatusCard(),
                const SizedBox(height: 28),
                SectionTitle(l10n.homeQuickAccessSection),
                _TileGrid(children: shortcuts),
                const SizedBox(height: 28),
                SectionTitle(l10n.homeFinanceSection),
                GoldGradientButton(
                  label: l10n.homeFinanceDonate,
                  icon: Icons.volunteer_activism_outlined,
                  onPressed: () => context.push('/finance/donate'),
                ),
                const SizedBox(height: 14),
                _TileGrid(children: financeTiles),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grille à deux colonnes de tuiles d'accès rapide.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Tuiles de largeur fixe : une seule tuile ne doit pas occuper tout l'écran.
    return GridView.extent(
      maxCrossAxisExtent: 240,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.0,
      children: children,
    );
  }
}
