import 'package:flutter/material.dart';
import 'package:man_digital/l10n/app_localizations.dart';

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Demande confirmation avant une action sensible.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final AppLocalizations l10n = AppLocalizations.of(context)!;
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Suppression logique : la fiche pourra être restaurée.
Future<bool> confirmDelete(BuildContext context, String name) {
  final AppLocalizations l10n = AppLocalizations.of(context)!;
  return confirmAction(
    context,
    title: l10n.deleteConfirmTitle(name),
    message: l10n.deleteConfirmMessage,
    confirmLabel: l10n.actionDelete,
  );
}
