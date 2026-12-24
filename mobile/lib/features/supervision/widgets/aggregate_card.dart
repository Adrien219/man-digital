import 'package:flutter/material.dart';
import 'package:man_digital/core/widgets/brand.dart';
import 'package:man_digital/features/supervision/models/global_overview.dart';

class AggregateCard extends StatelessWidget {
  const AggregateCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.isMoney = false,
  });
  final String label;
  final AggregatedValue value;
  final IconData? icon;

  /// Montant (2 décimales) ou effectif (entier). Sur le web, un entier est un double.
  final bool isMoney;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Valeur protégée par le seuil d'anonymat : la carte est masquée, sans espace vide.
    if (value.isSuppressed) return const SizedBox.shrink();
    final display = isMoney
        ? (value.value ?? 0).toStringAsFixed(2)
        : (value.value ?? 0).round().toString();
    return SizedBox(
      width: 170,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) IconBadge(icon: icon!, size: 36),
              const SizedBox(height: 8),
              Text(label, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                display,
                // Chiffres dans la police du texte, comme partout ailleurs.
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 20,
                  color: theme.colorScheme.primary,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
