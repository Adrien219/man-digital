import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';

/// Une entrée de la barre de navigation.
class GoldNavItem {
  const GoldNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Barre de navigation flottante « verre fumé » : la pastille dorée glisse
/// vers l'onglet choisi, l'icône se remplit et grossit légèrement.
class GoldNavBar extends StatelessWidget {
  const GoldNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<GoldNavItem> items;

  /// -1 si l'écran affiché n'est pas un onglet visible.
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0xF21D1A14), Color(0xF2111114)],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.22),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.06),
                    blurRadius: 30,
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: SizedBox(
                height: 68,
                child: Row(
                  children: <Widget>[
                    for (int i = 0; i < items.length; i++)
                      Expanded(
                        child: _NavButton(
                          item: items[i],
                          selected: i == selectedIndex,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelected(i);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final GoldNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextStyle? label = Theme.of(context).textTheme.labelSmall;
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        highlightColor: Colors.transparent,
        splashColor: AppColors.gold.withValues(alpha: 0.12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedContainer(
              duration: AppMotion.medium,
              curve: AppMotion.emphasized,
              width: selected ? 56 : 40,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: selected ? AppColors.goldGradient : null,
                boxShadow: selected
                    ? <BoxShadow>[
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: AnimatedScale(
                scale: selected ? 1.08 : 1,
                duration: AppMotion.medium,
                curve: AppMotion.emphasized,
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 21,
                  color: selected ? AppColors.onGold : AppColors.muted,
                ),
              ),
            ),
            const SizedBox(height: 5),
            AnimatedDefaultTextStyle(
              duration: AppMotion.fast,
              style: (label ?? const TextStyle()).copyWith(
                color: selected ? AppColors.goldLight : AppColors.muted,
                letterSpacing: 0.2,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
              // Libellé réduit plutôt que coupé sur les petits écrans.
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(item.label, maxLines: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
