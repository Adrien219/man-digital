import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/providers/accounting_repository.dart';
import 'package:man_digital/features/accounting/widgets/accounting_widgets.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

Widget _denied(String title) => Builder(
  builder: (BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: const AccessDeniedView(),
  ),
);

/// Journal des opérations (par caisse), avec contre-écriture et justificatifs.
class OperationsScreen extends ConsumerStatefulWidget {
  const OperationsScreen({super.key, this.accountId});

  final String? accountId;

  @override
  ConsumerState<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends ConsumerState<OperationsScreen> {
  late Future<Cached<Object?>> _page = _load();

  Future<Cached<Object?>> _load() => ref
      .read(accountingRepositoryProvider)
      .fetch(
        '/operations',
        query: <String, dynamic>{
          'size': 200,
          if (widget.accountId != null) 'caisse': widget.accountId,
        },
      );

  Future<void> _reverse(Map<String, dynamic> item) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextEditingController reason = TextEditingController();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialog) => AlertDialog(
        title: Text(l10n.accReverseTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(l10n.accReverseHint),
            TextField(
              controller: reason,
              decoration: InputDecoration(labelText: l10n.accReverseReason),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.accReverseAction),
          ),
        ],
      ),
    );
    final String text = reason.text.trim();
    reason.dispose();
    if (ok != true || !mounted) return;
    try {
      await ref.read(accountingRepositoryProvider).post(
        '/operations/${item['id']}/contre-ecriture',
        <String, dynamic>{
          'reason': text,
          'operation_date': isoDay(DateTime.now()),
        },
      );
      refreshAccounting(ref);
      if (!mounted) return;
      showSubmitOutcome(context, SubmitOutcome.sent);
      setState(() => _page = _load());
    } catch (error) {
      if (mounted) showAccountingError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canViewAccounting(role)) return _denied(l10n.accJournalTitle);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accJournalTitle)),
      body: RefreshIndicator(
        onRefresh: () async => setState(() => _page = _load()),
        child: FutureBuilder<Cached<Object?>>(
          future: _page,
          builder: (BuildContext context, AsyncSnapshot<Cached<Object?>> snap) {
            if (snap.hasError) {
              return ListView(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(accountingErrorText(l10n, snap.error!)),
                  ),
                ],
              );
            }
            final Cached<Object?>? page = snap.data;
            if (page == null)
              return const Center(child: CircularProgressIndicator());
            final List<Map<String, dynamic>> items =
                ((page.data as Map<String, dynamic>)['items'] as List<Object?>)
                    .whereType<Map<String, dynamic>>()
                    .toList(growable: false);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                if (page.fromCache) CachedNotice(fetchedAt: page.fetchedAt),
                if (items.isEmpty) Text(l10n.accEmptyList),
                for (final Map<String, dynamic> item in items)
                  Card(
                    child: ExpansionTile(
                      leading: Icon(
                        item['direction'] == 'entree'
                            ? Icons.south_west
                            : Icons.north_east,
                      ),
                      title: Text(
                        '${item['category']} · ${item['description']}',
                      ),
                      subtitle: Text(
                        formatDate(
                          parseDate(item['operation_date']) ?? DateTime.now(),
                        ),
                      ),
                      trailing: Text(
                        formatMoney(
                          parseMoney(item['amount']),
                          CurrencyCode.fromCode(item['currency'] as String?),
                        ),
                      ),
                      childrenPadding: const EdgeInsets.all(16),
                      children: <Widget>[
                        if (item['reverses_transaction_id'] != null)
                          Text(l10n.accIsReversal),
                        AttachmentsSection(
                          targetType: 'operation',
                          targetId: item['id'] as String,
                          canAdd: canWriteAccounting(role),
                        ),
                        if (canWriteAccounting(role) &&
                            item['reverses_transaction_id'] == null &&
                            item['transfer_group_id'] == null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _reverse(item),
                              icon: const Icon(Icons.undo),
                              label: Text(l10n.accReverseAction),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Taux de change USD/CDF : historique et saisie du taux du jour.
class ExchangeRatesScreen extends ConsumerWidget {
  const ExchangeRatesScreen({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextEditingController rate = TextEditingController();
    final TextEditingController source = TextEditingController();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialog) => AlertDialog(
        title: Text(l10n.accNewRate),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: rate,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.accRateLabel),
            ),
            TextField(
              controller: source,
              decoration: InputDecoration(labelText: l10n.accRateSource),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.actionSave),
          ),
        ],
      ),
    );
    final double? value = parseAmount(rate.text);
    final String? origin = emptyToNull(source.text);
    rate.dispose();
    source.dispose();
    if (ok != true || !context.mounted) return;
    if (value == null) {
      showMessage(context, l10n.accInvalidAmount);
      return;
    }
    try {
      await ref
          .read(accountingRepositoryProvider)
          .post('/taux', <String, dynamic>{
            'rate_date': isoDay(DateTime.now()),
            'cdf_per_usd': value.toStringAsFixed(4),
            'source': origin,
          });
      ref.invalidate(exchangeRatesProvider);
      if (context.mounted) showSubmitOutcome(context, SubmitOutcome.sent);
    } catch (error) {
      if (context.mounted) showAccountingError(context, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canViewAccounting(role)) return _denied(l10n.accRatesTitle);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accRatesTitle)),
      floatingActionButton: canWriteAccounting(role)
          ? FloatingActionButton.extended(
              onPressed: () => _add(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l10n.accNewRate),
            )
          : null,
      body: ref
          .watch(exchangeRatesProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object error, _) =>
                Center(child: Text(accountingErrorText(l10n, error))),
            data: (List<Map<String, dynamic>> rates) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                Text(l10n.accRatesHint),
                if (rates.isEmpty) Text(l10n.accEmptyList),
                for (final Map<String, dynamic> rate in rates)
                  ListTile(
                    leading: const Icon(Icons.currency_exchange),
                    title: Text(
                      l10n.accRateValue(
                        parseMoney(rate['cdf_per_usd']).toStringAsFixed(2),
                      ),
                    ),
                    subtitle: Text(
                      <String>[
                        formatDate(
                          parseDate(rate['rate_date']) ?? DateTime.now(),
                        ),
                        if (rate['source'] != null) rate['source'] as String,
                      ].join(' · '),
                    ),
                  ),
              ],
            ),
          ),
    );
  }
}

/// Clôtures mensuelles : liste des mois figés et clôture du mois passé.
class ClosingScreen extends ConsumerStatefulWidget {
  const ClosingScreen({super.key});

  @override
  ConsumerState<ClosingScreen> createState() => _ClosingScreenState();
}

class _ClosingScreenState extends ConsumerState<ClosingScreen> {
  late DateTime _month = DateTime(
    DateTime.now().year,
    DateTime.now().month - 1,
  );

  Future<void> _close() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String label = monthLabel(context, _month);
    final bool ok = await confirmAction(
      context,
      title: l10n.accCloseTitle(label),
      message: l10n.accCloseWarning,
      confirmLabel: l10n.accCloseAction,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(accountingRepositoryProvider).post(
        '/clotures',
        <String, dynamic>{'year': _month.year, 'month': _month.month},
      );
      refreshAccounting(ref);
      if (mounted) showSubmitOutcome(context, SubmitOutcome.sent);
    } catch (error) {
      if (mounted) showAccountingError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canViewAccounting(role)) return _denied(l10n.accClosingTitle);
    final bool alreadyClosed =
        (ref.watch(closedPeriodsProvider).value ??
                const <Map<String, dynamic>>[])
            .any(
              (Map<String, dynamic> p) =>
                  p['year'] == _month.year && p['month'] == _month.month,
            );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accClosingTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(l10n.accClosingHint),
          if (canWriteAccounting(role)) ...<Widget>[
            const SizedBox(height: 16),
            MonthPicker(
              value: _month,
              onChanged: (DateTime m) => setState(() => _month = m),
            ),
            FilledButton.icon(
              // Mois déjà clôturé : rien à refaire.
              onPressed: alreadyClosed ? null : _close,
              icon: const Icon(Icons.lock_outline),
              label: Text(l10n.accCloseAction),
            ),
          ],
          const SizedBox(height: 16),
          ref
              .watch(closedPeriodsProvider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (Object error, _) =>
                    Text(accountingErrorText(l10n, error)),
                data: (List<Map<String, dynamic>> periods) => Column(
                  children: <Widget>[
                    if (periods.isEmpty) Text(l10n.accNoClosedMonth),
                    for (final Map<String, dynamic> period in periods)
                      ExpansionTile(
                        leading: const Icon(Icons.lock),
                        title: Text(
                          monthLabel(
                            context,
                            DateTime(
                              period['year'] as int,
                              period['month'] as int,
                            ),
                          ),
                        ),
                        subtitle: Text(
                          l10n.accClosedOn(
                            formatDateTime(
                              parseDate(period['closed_at']) ?? DateTime.now(),
                            ),
                          ),
                        ),
                        children: <Widget>[
                          for (final Object? b
                              in period['closing_balances'] as List<Object?>)
                            if (b is Map<String, dynamic>)
                              InfoRow(
                                label: b['name'] as String,
                                value: formatMoney(
                                  parseMoney(b['balance']),
                                  CurrencyCode.fromCode(
                                    b['currency'] as String?,
                                  ),
                                ),
                              ),
                        ],
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// « octobre 2026 », dans la langue de l'application.
String monthLabel(BuildContext context, DateTime month) =>
    MaterialLocalizations.of(context).formatMonthYear(month);

/// Sélecteur de mois : précédent, libellé, suivant (jamais au-delà du mois courant).
class MonthPicker extends StatelessWidget {
  const MonthPicker({super.key, required this.value, required this.onChanged});

  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final DateTime now = DateTime.now();
    final bool isCurrent = value.year == now.year && value.month == now.month;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        IconButton(
          tooltip: l10n.accPreviousMonth,
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(DateTime(value.year, value.month - 1)),
        ),
        Text(
          monthLabel(context, value),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          tooltip: l10n.accNextMonth,
          icon: const Icon(Icons.chevron_right),
          onPressed: isCurrent
              ? null
              : () => onChanged(DateTime(value.year, value.month + 1)),
        ),
      ],
    );
  }
}
