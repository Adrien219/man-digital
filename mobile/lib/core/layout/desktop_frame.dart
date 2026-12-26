import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/layout/breakpoints.dart';
import 'package:man_digital/core/router/app_router.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/auth/widgets/role_label.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Une entrée de la navigation de gauche.
class SideNavEntry {
  const SideNavEntry(this.path, this.icon, this.label);

  final String path;
  final IconData icon;
  final String label;
}

/// Entrées visibles selon le rôle : chacun ne voit que ce qu'il peut ouvrir.
List<SideNavEntry> sideNavEntries(
  AppLocalizations l10n,
  UserRole? role,
) => <SideNavEntry>[
  SideNavEntry('/', Icons.home_rounded, l10n.navHome),
  if (canViewMemberDirectory(role))
    SideNavEntry('/members', Icons.people_rounded, l10n.navDirectory),
  if (canConsultDepartments(role))
    SideNavEntry('/departments', Icons.apartment_rounded, l10n.navDepartments),
  if (canOpenAccounting(role))
    SideNavEntry(
      '/comptabilite',
      Icons.account_balance_wallet_rounded,
      l10n.accTitle,
    ),
  if (canViewOwnDonations(role))
    SideNavEntry('/finance/history', Icons.volunteer_activism, l10n.navGiving),
  if (canViewSupervision(role))
    SideNavEntry('/supervision', Icons.insights_rounded, l10n.supervisionTitle),
  if (canViewMemberDirectory(role))
    SideNavEntry('/admin', Icons.admin_panel_settings_rounded, l10n.adminTitle),
  SideNavEntry(
    '/notifications',
    Icons.notifications_rounded,
    l10n.notificationsTitle,
  ),
  SideNavEntry('/profile', Icons.person_rounded, l10n.navProfile),
];

/// Entrée active : celle dont le chemin couvre le plus long début de l'adresse.
String? activeSideNavPath(List<SideNavEntry> entries, String location) {
  String? best;
  for (final SideNavEntry e in entries) {
    final bool match = e.path == '/'
        ? location == '/'
        : location == e.path || location.startsWith('${e.path}/');
    if (match && (best == null || e.path.length > best.length)) best = e.path;
  }
  return best;
}

/// Ce cadre est au-dessus du Navigator : pas d'Overlay, donc pas d'infobulle.
/// Cadre du format bureau : navigation verticale à gauche, page à droite.
/// Sur téléphone ou sur l'écran de connexion, la page s'affiche seule.
class DesktopFrame extends ConsumerStatefulWidget {
  const DesktopFrame({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<DesktopFrame> createState() => _DesktopFrameState();
}

class _DesktopFrameState extends ConsumerState<DesktopFrame> {
  bool _collapsed = false;
  GoRouter? _router;

  void _onRoute() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _router?.routeInformationProvider.removeListener(_onRoute);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final GoRouter router = ref.watch(appRouterProvider);
    if (!identical(router, _router)) {
      _router?.routeInformationProvider.removeListener(_onRoute);
      _router = router..routeInformationProvider.addListener(_onRoute);
    }
    final UserModel? user = ref.watch(authProvider).user;
    final String location = router.routeInformationProvider.value.uri.path;
    if (!isDesktop(context) || user == null || location == '/login') {
      return widget.child;
    }
    final AppLocalizations? l10n = AppLocalizations.of(context);
    if (l10n == null) return widget.child;
    final List<SideNavEntry> entries = sideNavEntries(l10n, user.role);
    final String? active = activeSideNavPath(entries, location);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: _collapsed ? 80 : 248,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(right: BorderSide(color: AppColors.outlineSoft)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: _SideNav(
              collapsed: _collapsed,
              entries: entries,
              active: active,
              user: user,
              onToggle: () => setState(() => _collapsed = !_collapsed),
              onOpen: router.go,
              onLogout: () {
                ref.read(authProvider.notifier).logout();
                router.go('/login');
              },
            ),
          ),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}

class _SideNav extends StatelessWidget {
  const _SideNav({
    required this.collapsed,
    required this.entries,
    required this.active,
    required this.user,
    required this.onToggle,
    required this.onOpen,
    required this.onLogout,
  });

  final bool collapsed;
  final List<SideNavEntry> entries;
  final String? active;
  final UserModel user;
  final VoidCallback onToggle;
  final void Function(String path) onOpen;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme text = Theme.of(context).textTheme;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 8, 12),
            child: Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/logo_app_icon.png',
                    width: 40,
                    height: 40,
                  ),
                ),
                if (!collapsed) ...<Widget>[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.churchName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelLarge?.copyWith(color: AppColors.gold),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              children: <Widget>[
                for (final SideNavEntry e in entries)
                  _NavTile(
                    entry: e,
                    selected: e.path == active,
                    collapsed: collapsed,
                    onTap: () => onOpen(e.path),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (!collapsed)
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.goldContainer,
                child: Icon(Icons.person, color: AppColors.gold),
              ),
              title: Text(user.label, overflow: TextOverflow.ellipsis),
              subtitle: Text(roleLabel(l10n, user.role)),
            ),
          Row(
            mainAxisAlignment: collapsed
                ? MainAxisAlignment.center
                : MainAxisAlignment.spaceBetween,
            children: <Widget>[
              if (!collapsed)
                TextButton.icon(
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.authLogoutButton),
                ),
              IconButton(
                onPressed: onToggle,
                icon: Icon(
                  semanticLabel: collapsed ? l10n.navExpand : l10n.navCollapse,
                  collapsed
                      ? Icons.keyboard_double_arrow_right
                      : Icons.keyboard_double_arrow_left,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.entry,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final SideNavEntry entry;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg = selected ? AppColors.onGold : AppColors.ivory;
    final Widget tile = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.gold : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            child: Row(
              mainAxisAlignment: collapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: <Widget>[
                Icon(entry.icon, color: selected ? fg : AppColors.gold),
                if (!collapsed) ...<Widget>[
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      entry.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      label: entry.label,
      child: tile,
    );
  }
}
