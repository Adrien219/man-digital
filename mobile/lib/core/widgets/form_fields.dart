import 'package:flutter/material.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Champ de date avec calendrier et bouton d'effacement.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.clearable = true,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool clearable;

  Future<void> _pick(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime initial = value?.toLocal() ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final DateTime? date = value;
    return InkWell(
      onTap: () => _pick(context),
      child: InputDecorator(
        isEmpty: date == null,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: date != null && clearable
              ? IconButton(
                  tooltip: l10n.actionClear,
                  icon: const Icon(Icons.clear),
                  onPressed: () => onChanged(null),
                )
              : const Icon(Icons.calendar_today_outlined),
        ),
        child: date == null ? null : Text(formatDate(date)),
      ),
    );
  }
}

/// Ligne « libellé / valeur » d'une fiche, avec la mention « Non renseigné ».
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.value, this.onTap});

  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label, style: theme.textTheme.bodySmall),
      subtitle: Text(
        value ?? l10n.notProvided,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: value == null ? theme.colorScheme.outline : null,
        ),
      ),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
