import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/core/widgets/brand.dart';
import 'package:man_digital/core/widgets/hero_carousel.dart';
import 'package:man_digital/core/widgets/sync_status_card.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/auth/widgets/role_label.dart';
import 'package:man_digital/features/notifications/widgets/notification_bell.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AppPalette palette = AppPalette.of(context);
    final UserModel? user = ref.watch(authProvider).user;
    final UserRole? role = user?.role;

    // Les onglets (annuaire, départements, dons, profil) sont dans la barre :
    // l'accueil ne propose que les espaces de gestion propres au rôle.
    final List<Widget> spaces = <Widget>[
      if (canViewMemberDirectory(role))
        ActionTile(
          icon: Icons.admin_panel_settings_outlined,
          label: l10n.adminDashboardTitle,
          onTap: () => context.push('/admin'),
        ),
      if (canViewTreasury(role))
        ActionTile(
          icon: Icons.account_balance_outlined,
          label: l10n.homeFinanceTreasury,
          color: palette.success,
          onTap: () => context.push('/finance/treasury'),
        ),
      if (canOpenAccounting(role))
        ActionTile(
          icon: Icons.calculate_outlined,
          label: l10n.accTitle,
          color: palette.success,
          onTap: () => context.push('/comptabilite'),
        ),
      if (canViewSupervision(role))
        ActionTile(
          icon: Icons.insights_outlined,
          label: l10n.supervisionTitle,
          color: palette.info,
          onTap: () => context.push('/supervision'),
        ),
      if (canViewAuditLog(role) || canViewFinancialAuditOnly(role))
        ActionTile(
          icon: Icons.history,
          label: l10n.auditTitle,
          color: palette.warning,
          onTap: () => context.push('/audit'),
        ),
    ];

    final List<HeroSlide> slides = <HeroSlide>[
      if (user == null)
        HeroSlide(
          icon: Icons.lock_open_rounded,
          title: l10n.carouselJoinTitle,
          body: l10n.carouselJoinBody,
          accent: AppColors.gold,
          actionLabel: l10n.carouselJoinAction,
          onAction: () => context.push('/login'),
        ),
      HeroSlide(
        icon: Icons.church_outlined,
        title: l10n.carouselSundayTitle,
        body: l10n.carouselSundayBody,
        accent: AppColors.gold,
      ),
      HeroSlide(
        icon: Icons.wb_twilight_rounded,
        title: l10n.carouselDevotionTitle,
        body: l10n.carouselDevotionBody,
        accent: palette.warning,
      ),
      if (canCreateDonation(role))
        HeroSlide(
          icon: Icons.volunteer_activism_outlined,
          title: l10n.carouselGiveTitle,
          body: l10n.carouselGiveBody,
          accent: palette.success,
          actionLabel: l10n.carouselGiveAction,
          onAction: () => context.push('/finance/donate'),
        ),
      if (canConsultDepartments(role))
        HeroSlide(
          icon: Icons.diversity_3_outlined,
          title: l10n.carouselServeTitle,
          body: l10n.carouselServeBody,
          accent: palette.info,
          actionLabel: l10n.carouselServeAction,
          onAction: () => context.go('/departments'),
        ),
    ];

    int block = 0;
    Widget reveal(Widget child) =>
        FadeSlideIn(delay: FadeSlideIn.stagger(block++), child: child);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        titleSpacing: 20,
        title: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/logo_app_icon.png',
                width: 34,
                height: 34,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(l10n.appShortName, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: const <Widget>[NotificationBell(), SizedBox(width: 8)],
      ),
      extendBodyBehindAppBar: true,
      body: GoldHaloBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: <Widget>[
              reveal(_Greeting(user: user)),
              const SizedBox(height: 16),
              reveal(
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Image.asset(
                        'assets/images/logo_horizontal.png',
                        height: 60,
                        alignment: Alignment.centerLeft,
                      ),
                      const SizedBox(height: 14),
                      Text(l10n.homeWelcome, style: textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text(
                        l10n.homeMotto,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.goldLight,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      if (user == null) ...<Widget>[
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 14),
                        Text(
                          l10n.homeNotConnected,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 14),
                        GoldGradientButton(
                          label: l10n.authLoginTitle,
                          icon: Icons.login,
                          onPressed: () => context.push('/login'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SyncStatusCard(),
              const SizedBox(height: 26),
              reveal(SectionTitle(l10n.homeHighlightsSection)),
              reveal(HeroCarousel(slides: slides)),
              if (canCreateDonation(role)) ...<Widget>[
                const SizedBox(height: 24),
                reveal(
                  GoldGradientButton(
                    label: l10n.homeFinanceDonate,
                    icon: Icons.volunteer_activism_outlined,
                    onPressed: () => context.push('/finance/donate'),
                  ),
                ),
              ],
              if (spaces.isNotEmpty) ...<Widget>[
                const SizedBox(height: 28),
                reveal(SectionTitle(l10n.homeSpacesSection)),
                reveal(_TileGrid(children: spaces)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// « Bonjour / Bonsoir » et rôle de la personne connectée
/// (la déconnexion est dans l'onglet Profil).
class _Greeting extends StatelessWidget {
  const _Greeting({required this.user});

  final UserModel? user;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme text = Theme.of(context).textTheme;
    final int hour = DateTime.now().hour;
    final String greeting = hour >= 18 || hour < 4
        ? l10n.homeGreetingEvening
        : l10n.homeGreetingMorning;
    final UserModel? current = user;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(greeting, style: text.headlineMedium),
              if (current != null) ...<Widget>[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.goldContainer,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.homeConnectedAs(roleLabel(l10n, current.role)),
                          overflow: TextOverflow.ellipsis,
                          style: text.labelMedium?.copyWith(
                            color: AppColors.goldLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Grille de tuiles d'accès rapide (deux colonnes sur téléphone).
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GridView.extent(
      maxCrossAxisExtent: 240,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.15,
      children: children,
    );
  }
}
