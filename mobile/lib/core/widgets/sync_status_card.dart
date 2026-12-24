import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/sync/sync_controller.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// État de la synchronisation, affiché seulement si l'utilisateur est connecté
/// au serveur.
class SyncStatusCard extends ConsumerWidget {
  const SyncStatusCard({super.key, this.onlyWhenNeeded = false});

  /// Cache la carte quand tout est à jour (rien à envoyer, rien de refusé).
  final bool onlyWhenNeeded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isOnline =
        ref.watch(authProvider.select((AuthState s) => s.isOnline));
    if (!isOnline) return const SizedBox.shrink();

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final SyncStatus status = ref.watch(syncControllerProvider);
    final int pending = ref.watch(pendingSyncCountProvider).asData?.value ?? 0;

    final String title;
    if (status.isRunning) {
      // Une synchronisation normale est brève : inutile de l'annoncer à l'accueil.
      if (onlyWhenNeeded && pending == 0) return const SizedBox.shrink();
      title = l10n.syncInProgress;
    } else if (status.rejections.isNotEmpty) {
      title = l10n.syncRejectedTitle(status.rejections.length);
    } else if (status.lastRunFailed) {
      title = l10n.syncServerUnreachable;
    } else if (pending > 0) {
      title = l10n.adminSyncPending(pending);
    } else {
      if (onlyWhenNeeded) return const SizedBox.shrink();
      title = l10n.syncUpToDate;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: ListTile(
          leading: status.rejections.isEmpty
              ? const Icon(Icons.sync)
              : Icon(Icons.error_outline, color: colors.error),
          title: Text(title),
          subtitle: status.rejections.isEmpty
              ? null
              : Text(status.rejections.toSet().join('\n')),
          trailing: TextButton(
            onPressed: status.isRunning
                ? null
                : () => ref.read(syncControllerProvider.notifier).sync(),
            child: Text(l10n.syncNowButton),
          ),
        ),
      ),
    );
  }
}
