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

/// Relevés des opérateurs Mobile Money et leur rapprochement avec l'app.
class StatementsScreen extends ConsumerWidget {
  const StatementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canViewAccounting(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accStatementsTitle)),
        body: const AccessDeniedView(),
      );
    }
    final List<CashAccount> accounts =
        ref.watch(cashAccountsProvider).value ?? const <CashAccount>[];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accStatementsTitle)),
      floatingActionButton: canWriteAccounting(role)
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const _StatementForm()),
              ),
              icon: const Icon(Icons.add),
              label: Text(l10n.accNewStatement),
            )
          : null,
      body: ref
          .watch(statementsProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object error, _) =>
                Center(child: Text(accountingErrorText(l10n, error))),
            data: (List<Map<String, dynamic>> items) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                Text(l10n.accStatementsHint),
                if (items.isEmpty) Text(l10n.accEmptyList),
                for (final Map<String, dynamic> item in items)
                  Card(
                    child: ListTile(
                      title: Text(
                        accounts
                                .where(
                                  (CashAccount a) =>
                                      a.id == item['cash_account_id'],
                                )
                                .firstOrNull
                                ?.name ??
                            l10n.accStatementsTitle,
                      ),
                      subtitle: Text(
                        '${formatDate(parseDate(item['period_start']) ?? DateTime.now())}'
                        ' → ${formatDate(parseDate(item['period_end']) ?? DateTime.now())}'
                        ' · ${l10n.accLinesCount((item['lines'] as List<Object?>).length)}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              _ReconciliationScreen(id: item['id'] as String),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
    );
  }
}

class _StatementForm extends ConsumerStatefulWidget {
  const _StatementForm();

  @override
  ConsumerState<_StatementForm> createState() => _StatementFormState();
}

class _StatementFormState extends ConsumerState<_StatementForm> {
  final TextEditingController _text = TextEditingController();
  CashAccount? _account;
  DateTime _start = DateTime(DateTime.now().year, DateTime.now().month - 1);
  DateTime _end = DateTime(DateTime.now().year, DateTime.now().month, 0);
  ParsedStatement _parsed = const ParsedStatement(<StatementLine>[], <int>[]);
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (_account == null || _parsed.lines.isEmpty) {
      showMessage(context, l10n.accStatementIncomplete);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(accountingRepositoryProvider).post(
        '/releves',
        <String, dynamic>{
          'cash_account_id': _account!.id,
          'period_start': isoDay(_start),
          'period_end': isoDay(_end),
          'lines': _parsed.lines.map((StatementLine l) => l.toJson()).toList(),
        },
      );
      ref.invalidate(statementsProvider);
      if (!mounted) return;
      showSubmitOutcome(context, SubmitOutcome.sent);
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) showAccountingError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double total = _parsed.lines.fold(
      0,
      (double sum, StatementLine l) => sum + l.amount,
    );
    final double fees = _parsed.lines.fold(
      0,
      (double sum, StatementLine l) => sum + l.fee,
    );
    final CurrencyCode currency = _account?.currency ?? CurrencyCode.usd;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accNewStatement)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          AccountDropdown(
            mobileMoneyOnly: true,
            value: _account?.id,
            onChanged: (CashAccount? a) => setState(() => _account = a),
          ),
          DateField(
            label: l10n.accPeriodStart,
            value: _start,
            clearable: false,
            onChanged: (DateTime? d) => setState(() => _start = d ?? _start),
          ),
          DateField(
            label: l10n.accPeriodEnd,
            value: _end,
            clearable: false,
            onChanged: (DateTime? d) => setState(() => _end = d ?? _end),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            minLines: 6,
            maxLines: 14,
            decoration: InputDecoration(
              labelText: l10n.accStatementPaste,
              helperText: l10n.accStatementFormat,
              helperMaxLines: 3,
            ),
            onChanged: (String v) =>
                setState(() => _parsed = parseStatementText(v)),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.accStatementPreview(
              _parsed.lines.length,
              formatMoney(fees, currency),
              formatMoney(total, currency),
            ),
          ),
          if (_parsed.rejectedLineNumbers.isNotEmpty)
            Text(
              l10n.accStatementRejected(_parsed.rejectedLineNumbers.join(', ')),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.actionSave),
          ),
        ],
      ),
    );
  }
}

class _ReconciliationScreen extends ConsumerWidget {
  const _ReconciliationScreen({required this.id});

  final String id;

  Widget _group(
    BuildContext context,
    String title,
    List<Object?> rows,
    String Function(Object?) money,
    String Function(Map<String, dynamic>) describe,
  ) {
    return ExpansionTile(
      title: Text('$title (${rows.length})'),
      initiallyExpanded: rows.isNotEmpty,
      children: <Widget>[
        for (final Object? row in rows)
          if (row is Map<String, dynamic>)
            ListTile(
              dense: true,
              title: Text(
                '${row['external_ref'] ?? '—'} · ${money(row['amount'])}',
              ),
              subtitle: Text(describe(row)),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accReconciliationTitle)),
      body: ref
          .watch(reconciliationProvider(id))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object error, _) =>
                Center(child: Text(accountingErrorText(l10n, error))),
            data: (Map<String, dynamic> data) {
              final Map<String, dynamic> totals =
                  data['totals'] as Map<String, dynamic>;
              final Map<String, dynamic> account =
                  data['account'] as Map<String, dynamic>;
              final Map<String, dynamic> statement =
                  data['statement'] as Map<String, dynamic>;
              final CurrencyCode currency = CurrencyCode.fromCode(
                account['currency'] as String?,
              );
              final bool feesRecorded =
                  statement['fees_transaction_id'] != null;
              String money(Object? v) => formatMoney(parseMoney(v), currency);
              String day(Object? v) {
                final DateTime? date = parseDate(v);
                return date == null ? '—' : formatDate(date);
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Text(
                    account['name'] as String,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    data['is_balanced'] == true
                        ? l10n.accReconciled
                        : l10n.accNotReconciled,
                  ),
                  Text(l10n.accReconcileNoConfirm),
                  InfoRow(
                    label: l10n.accStatementTotal,
                    value: money(totals['statement']),
                  ),
                  InfoRow(
                    label: l10n.accAppTotal,
                    value: money(totals['app_confirmed']),
                  ),
                  InfoRow(
                    label: l10n.accGapLabel,
                    value: money(totals['difference']),
                  ),
                  InfoRow(
                    label: l10n.accFeesTotal,
                    value: money(totals['fees']),
                  ),
                  _group(
                    context,
                    l10n.accMatched,
                    data['matched'] as List<Object?>,
                    money,
                    (Map<String, dynamic> r) => day(r['date']),
                  ),
                  _group(
                    context,
                    l10n.accAmountMismatch,
                    data['amount_mismatch'] as List<Object?>,
                    money,
                    (Map<String, dynamic> r) =>
                        l10n.accAppAmount(money(r['app_amount'])),
                  ),
                  _group(
                    context,
                    l10n.accStatementOnly,
                    data['statement_only'] as List<Object?>,
                    money,
                    (Map<String, dynamic> r) =>
                        '${day(r['date'])} · ${r['reason']}',
                  ),
                  _group(
                    context,
                    l10n.accAppOnly,
                    data['app_only'] as List<Object?>,
                    money,
                    (Map<String, dynamic> r) => day(r['date']),
                  ),
                  if (canWriteAccounting(role) &&
                      !feesRecorded &&
                      parseMoney(totals['fees']) > 0)
                    FilledButton.icon(
                      onPressed: () async {
                        try {
                          await ref
                              .read(accountingRepositoryProvider)
                              .post('/releves/$id/frais', <String, dynamic>{});
                          refreshAccounting(ref);
                          if (context.mounted) {
                            showSubmitOutcome(context, SubmitOutcome.sent);
                          }
                        } catch (error) {
                          if (context.mounted)
                            showAccountingError(context, error);
                        }
                      },
                      icon: const Icon(Icons.receipt_outlined),
                      label: Text(l10n.accRecordFees),
                    ),
                  if (feesRecorded) Text(l10n.accFeesRecorded),
                  const Divider(height: 32),
                  AttachmentsSection(
                    targetType: 'releve',
                    targetId: id,
                    canAdd: canWriteAccounting(role),
                  ),
                ],
              );
            },
          ),
    );
  }
}
