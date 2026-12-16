import 'package:flutter/material.dart';
import 'package:man_digital/core/widgets/brand.dart';
import 'package:man_digital/features/supervision/models/global_overview.dart';
import 'package:man_digital/l10n/app_localizations.dart';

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
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final display = value.isSuppressed
        ? l10n.supervisionInsufficientData
        : (isMoney ? (value.value ?? 0).toStringAsFixed(2) : (value.value ?? 0).round().toString());
    return Card(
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
              style: value.isSuppressed
                  ? theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)
                  : theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}
