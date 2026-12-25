import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/layout/breakpoints.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/core/widgets/gold_nav_bar.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Onglets principaux. L'ordre est celui des branches du routeur.
enum ShellTab {
  home('/'),
  directory('/members'),
  departments('/departments'),
  giving('/finance/history'),
  profile('/profile');

  const ShellTab(this.path);
  final String path;
}

/// Onglets visibles selon le rôle : chacun ne voit que ce qu'il peut ouvrir.
List<ShellTab> visibleTabs(UserRole? role) => <ShellTab>[
  ShellTab.home,
  if (canViewMemberDirectory(role)) ShellTab.directory,
  if (canConsultDepartments(role)) ShellTab.departments,
  if (canViewOwnDonations(role)) ShellTab.giving,
  ShellTab.profile,
];

GoldNavItem _item(AppLocalizations l10n, ShellTab tab) {
  switch (tab) {
    case ShellTab.home:
      return GoldNavItem(
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: l10n.navHome,
      );
    case ShellTab.directory:
      return GoldNavItem(
        icon: Icons.people_outline,
        selectedIcon: Icons.people_rounded,
        label: l10n.navDirectory,
      );
    case ShellTab.departments:
      return GoldNavItem(
        icon: Icons.apartment_outlined,
        selectedIcon: Icons.apartment_rounded,
        label: l10n.navDepartments,
      );
    case ShellTab.giving:
      return GoldNavItem(
        icon: Icons.volunteer_activism_outlined,
        selectedIcon: Icons.volunteer_activism,
        label: l10n.navGiving,
      );
    case ShellTab.profile:
      return GoldNavItem(
        icon: Icons.person_outline,
        selectedIcon: Icons.person_rounded,
        label: l10n.navProfile,
      );
  }
}

/// Cadre commun des onglets : contenu + barre de navigation dorée.
/// Le bouton « retour » d'Android ramène d'abord à l'accueil avant de quitter.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<ShellTab> tabs = visibleTabs(ref.watch(authProvider).user?.role);
    final ShellTab current = ShellTab.values[navigationShell.currentIndex];
    return PopScope(
      canPop: current == ShellTab.home,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) navigationShell.goBranch(ShellTab.home.index);
      },
      child: Scaffold(
        body: navigationShell,
        // Sur grand écran, la navigation est à gauche (DesktopFrame).
        bottomNavigationBar: isDesktop(context)
            ? null
            : GoldNavBar(
                items: <GoldNavItem>[
                  for (final ShellTab tab in tabs) _item(l10n, tab),
                ],
                selectedIndex: tabs.indexOf(current),
                onSelected: (int index) {
                  final ShellTab tab = tabs[index];
                  // Toucher l'onglet actif remonte à sa racine.
                  navigationShell.goBranch(
                    tab.index,
                    initialLocation: tab == current,
                  );
                },
              ),
      ),
    );
  }
}

/// Conteneur des onglets : chaque onglet garde son état (défilement, saisie)
/// et l'onglet choisi apparaît en fondu avec un léger zoom.
class FadingBranchContainer extends StatefulWidget {
  const FadingBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<FadingBranchContainer> createState() => _FadingBranchContainerState();
}

class _FadingBranchContainerState extends State<FadingBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    value: 1,
  );
  late final Animation<double> _curved = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.emphasized,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.985,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(FadingBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      if (AppMotion.reduced(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        for (int i = 0; i < widget.children.length; i++)
          _branch(i, i == widget.currentIndex),
      ],
    );
  }

  /// Même structure pour tous les onglets : leur état n'est jamais perdu.
  Widget _branch(int index, bool active) {
    return Offstage(
      offstage: !active,
      child: TickerMode(
        enabled: active,
        child: IgnorePointer(
          ignoring: !active,
          child: FadeTransition(
            opacity: active ? _curved : kAlwaysCompleteAnimation,
            child: ScaleTransition(
              scale: active ? _scale : kAlwaysCompleteAnimation,
              child: widget.children[index],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ouvre un écran : un onglet est sélectionné dans la barre (`go`), tout autre
/// écran est empilé par-dessus avec un retour possible (`push`).
void openRoute(BuildContext context, String location) {
  final String path = Uri.parse(location).path;
  if (ShellTab.values.any((ShellTab tab) => tab.path == path)) {
    context.go(location);
  } else {
    context.push(location);
  }
}
