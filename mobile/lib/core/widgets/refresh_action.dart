import 'package:flutter/material.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Bouton « Actualiser » de la barre d'en-tête : tourne pendant le chargement,
/// puis confirme que les données sont à jour.
class RefreshAction extends StatefulWidget {
  const RefreshAction({super.key, required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  State<RefreshAction> createState() => _RefreshActionState();
}

class _RefreshActionState extends State<RefreshAction> {
  bool _running = false;

  Future<void> _run() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    setState(() => _running = true);
    try {
      await widget.onRefresh();
      if (mounted) showMessage(context, l10n.refreshDone);
    } catch (_) {
      if (mounted) showMessage(context, l10n.refreshFailed);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return IconButton(
      tooltip: l10n.actionRefresh,
      onPressed: _running ? null : _run,
      icon: _running
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh),
    );
  }
}
