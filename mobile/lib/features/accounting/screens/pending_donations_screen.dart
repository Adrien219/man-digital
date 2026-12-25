import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/widgets/accounting_widgets.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/widgets/finance_labels.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Dons confirmés qui ne sont encore dans aucune caisse (surtout les espèces) :
/// le trésorier les encaisse un par un, ou tous d'un coup.
class PendingDonationsScreen extends ConsumerStatefulWidget {
  const PendingDonationsScreen({super.key});

  @override
  ConsumerState<PendingDonationsScreen> createState() =>
      _PendingDonationsScreenState();
}

class _PendingDonationsScreenState
    extends ConsumerState<PendingDonationsScreen> {
  /// Don en cours d'encaissement (`*` pour « tout encaisser »).
  String? _busy;

  Future<void> _run(String key, Future<String> Function() action) async {
    setState(() => _busy = key);
    try {
      final String message = await action();
      refreshAccounting(ref);
      if (mounted) showMessage(context, message);
    } catch (error) {
      if (mounted) showAccountingError(context, error);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _cashOne(PendingDonation donation) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return _run(donation.id, () async {
      await ref
          .read(accountingRepositoryProvider)
          .post('/dons-a-encaisser/${donation.id}', <String, dynamic>{});
      return l10n.accPendingCashed(donation.accountName ?? '');
    });
  }

  Future<void> _cashAll() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.accPendingCashAll),
        content: Text(l10n.accPendingCashAllWarning),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.accPendingCashAll),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run('*', () async {
      final Map<String, dynamic> result = await ref
          .read(accountingRepositoryProvider)
          .post('/dons-a-encaisser', <String, dynamic>{});
      return l10n.accPendingCashAllDone(
        (result['cashed'] as num?)?.toInt() ?? 0,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canViewAccounting(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accPendingTitle)),
        body: const AccessDeniedView(),
      );
    }
    final bool canCash = canWriteAccounting(role);
    final AsyncValue<List<PendingDonation>> pending = ref.watch(
      pendingDonationsProvider,
    );
    final int count = pending.value?.length ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accPendingTitle)),
      floatingActionButton: canCash && count > 1
          ? FloatingActionButton.extended(
              onPressed: _busy == null ? _cashAll : null,
              icon: _busy == '*'
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.done_all),
              label: Text(l10n.accPendingCashAll),
            )
          : null,
      body: pending.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, _) =>
            Center(child: Text(accountingErrorText(l10n, error))),
        data: (List<PendingDonation> items) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(pendingDonationsProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: <Widget>[
              Text(l10n.accPendingHint),
              const SizedBox(height: 12),
              if (items.isEmpty) Text(l10n.accPendingEmpty),
              for (final PendingDonation donation in items)
                Card(
                  child: ListTile(
                    title: Text(
                      '${donation.donor} · '
                      '${formatMoney(donation.amount, donation.currency)}',
                    ),
                    subtitle: Text(
                      <String>[
                        '${donationTypeLabel(l10n, donation.type)} · '
                            '${paymentMethodLabel(l10n, donation.method)} · '
                            '${formatDate(donation.date)}',
                        donation.accountName == null
                            ? l10n.accPendingNoAccount
                            : l10n.accPendingTarget(donation.accountName!),
                      ].join('\n'),
                    ),
                    isThreeLine: true,
                    trailing: canCash && donation.accountName != null
                        ? _busy == donation.id
                              ? const SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : FilledButton.tonal(
                                  onPressed: _busy == null
                                      ? () => _cashOne(donation)
                                      : null,
                                  child: Text(l10n.accPendingCash),
                                )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
