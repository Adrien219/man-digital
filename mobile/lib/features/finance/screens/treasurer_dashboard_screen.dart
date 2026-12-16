import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

String _formatDate(DateTime value) =>
    DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());

String _currencyLabel(AppLocalizations l10n, CurrencyCode currency) =>
    currency == CurrencyCode.usd ? l10n.currencyUsd : l10n.currencyCdf;

String _money(double value, CurrencyCode currency) =>
    '${value.toStringAsFixed(2)} ${currency.code}';

/// Tableau de bord tresorier - protege par RBAC.
class TreasurerDashboardScreen extends ConsumerWidget {
  const TreasurerDashboardScreen({super.key});

  Future<void> _openOperationForm(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => const _OperationFormSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final l10n = AppLocalizations.of(context)!;
    if (!canViewTreasurerDashboard(user?.role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.treasuryTitle)),
        body: const AccessDeniedView(),
      );
    }

    final summaryAsync = ref.watch(treasurySummaryProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.treasuryTitle)),
      floatingActionButton: canRecordAccountingEntry(user?.role)
          ? FloatingActionButton.extended(
              onPressed: () => _openOperationForm(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.treasuryAddOperation),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(transactionsProvider.notifier).refresh();
          ref.invalidate(linkableDonationsProvider);
          ref.invalidate(treasurySummaryProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Text(
              l10n.treasurySubtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            summaryAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (Object error, StackTrace stackTrace) => Text(l10n.financeGenericError),
              data: (TreasurySummary summary) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _CurrencyCard(summary: summary.usd, currency: CurrencyCode.usd),
                  _CurrencyCard(summary: summary.cdf, currency: CurrencyCode.cdf),
                  const SizedBox(height: 8),
                  Text(l10n.treasuryPendingSync(summary.pendingSyncCount),
                      style: textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.treasuryTransactionsTitle, style: textTheme.titleMedium),
            const SizedBox(height: 8),
            transactionsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (Object error, StackTrace stackTrace) => Text(l10n.financeGenericError),
              data: (List<FinancialTransactionModel> items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(l10n.treasuryNoTransactions, textAlign: TextAlign.center),
                  );
                }
                return Column(
                  children: items
                      .map((FinancialTransactionModel item) => _OperationTile(entry: item))
                      .toList(growable: false),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyCard extends StatelessWidget {
  const _CurrencyCard({required this.summary, required this.currency});
  final CurrencySummary summary;
  final CurrencyCode currency;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.account_balance_wallet_outlined, size: 20, color: colors.primary),
                const SizedBox(width: 8),
                Text(_currencyLabel(l10n, currency), style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            _SummaryLine(label: l10n.treasuryConfirmedNotCashed, value: _money(summary.confirmedNotCashed, currency), color: Colors.teal),
            _SummaryLine(label: l10n.treasuryManualEntries, value: _money(summary.manualEntries, currency), color: Colors.green.shade700),
            _SummaryLine(label: l10n.treasuryEntries, value: _money(summary.entries, currency), color: Colors.green.shade800),
            _SummaryLine(label: l10n.treasuryExits, value: _money(summary.exits, currency), color: colors.error),
            const Divider(height: 20),
            _SummaryLine(label: l10n.treasuryBalance, value: _money(summary.balance, currency), color: colors.onSurface, bold: true),
          ],
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value, required this.color, this.bold = false});
  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          Text(
            value,
            style: (bold ? textTheme.titleMedium : textTheme.bodyMedium)?.copyWith(
              color: color,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _OperationTile extends StatelessWidget {
  const _OperationTile({required this.entry});
  final FinancialTransactionModel entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isEntry = entry.isEntry;
    final color = isEntry ? Colors.green.shade700 : theme.colorScheme.error;
    final sign = isEntry ? '+' : '-';
    final subtitle = <String>[
      _formatDate(entry.createdAt),
      if (entry.sourceDonationId != null && entry.sourceDonationId!.isNotEmpty)
        l10n.treasuryLinkedDonationInfo(entry.sourceDonationId!),
      if (entry.isPendingSync) l10n.syncPendingLabel,
    ].join(' • ');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          foregroundColor: color,
          child: Icon(isEntry ? Icons.south_west : Icons.north_east),
        ),
        title: Text(entry.category.isEmpty ? entry.description : entry.category),
        subtitle: Text(subtitle),
        trailing: Text(
          '$sign${_money(entry.amount, entry.currency)}',
          style: theme.textTheme.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _OperationFormSheet extends ConsumerStatefulWidget {
  const _OperationFormSheet();

  @override
  ConsumerState<_OperationFormSheet> createState() => _OperationFormSheetState();
}

class _OperationFormSheetState extends ConsumerState<_OperationFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();

  TransactionDirection _direction = TransactionDirection.entree;
  CurrencyCode _currency = CurrencyCode.usd;
  String? _sourceDonationId;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = double.parse(_amountController.text.replaceAll(',', '.').trim());
    setState(() => _isSaving = true);
    try {
      await ref.read(transactionsProvider.notifier).recordEntry(
            direction: _direction,
            category: _categoryController.text.trim(),
            amount: amount,
            currency: _currency,
            description: _descriptionController.text.trim(),
            reference: _referenceController.text,
            sourceDonationId: _sourceDonationId,
          );
      ref.invalidate(linkableDonationsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.treasurySavedOffline)));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.financeGenericError)));
    }
  }

  String? _validateAmount(String? raw, AppLocalizations l10n) {
    final parsed = double.tryParse((raw ?? '').replaceAll(',', '.').trim());
    if (parsed == null || parsed <= 0) return l10n.donationAmountInvalid;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final linkableAsync = ref.watch(linkableDonationsProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.treasuryFormTitle, style: textTheme.titleLarge),
              const SizedBox(height: 16),
              SegmentedButton<TransactionDirection>(
                segments: <ButtonSegment<TransactionDirection>>[
                  ButtonSegment<TransactionDirection>(value: TransactionDirection.entree, label: Text(l10n.treasuryDirectionIn), icon: const Icon(Icons.south_west)),
                  ButtonSegment<TransactionDirection>(value: TransactionDirection.sortie, label: Text(l10n.treasuryDirectionOut), icon: const Icon(Icons.north_east)),
                ],
                selected: <TransactionDirection>{_direction},
                onSelectionChanged: (Set<TransactionDirection> value) => setState(() {
                      _direction = value.first;
                      if (_direction == TransactionDirection.sortie) {
                        _sourceDonationId = null;
                      }
                    }),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.donationAmountLabel, border: const OutlineInputBorder()),
                validator: (String? value) => _validateAmount(value, l10n),
              ),
              const SizedBox(height: 12),
              SegmentedButton<CurrencyCode>(
                segments: <ButtonSegment<CurrencyCode>>[
                  ButtonSegment<CurrencyCode>(value: CurrencyCode.usd, label: Text(l10n.currencyUsd)),
                  ButtonSegment<CurrencyCode>(value: CurrencyCode.cdf, label: Text(l10n.currencyCdf)),
                ],
                selected: <CurrencyCode>{_currency},
                onSelectionChanged: (Set<CurrencyCode> value) => setState(() => _currency = value.first),
              ),
              if (_direction == TransactionDirection.entree) ...<Widget>[
                const SizedBox(height: 12),
                linkableAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => Text(l10n.financeGenericError),
                  data: (donations) => DropdownButtonFormField<String?>(
                    initialValue: _sourceDonationId,
                    decoration: InputDecoration(
                      labelText: l10n.treasuryLinkDonationLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: <DropdownMenuItem<String?>>[
                      const DropdownMenuItem<String?>(value: null, child: Text('—')),
                      for (final d in donations)
                        DropdownMenuItem<String?>(
                          value: d.id,
                          child: Text('${d.id} · ${d.amount.toStringAsFixed(2)} ${d.currency.code}'),
                        ),
                    ],
                    onChanged: (value) => setState(() => _sourceDonationId = value),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                decoration: InputDecoration(labelText: l10n.treasuryCategoryLabel, border: const OutlineInputBorder()),
                validator: (String? value) => (value == null || value.trim().isEmpty) ? l10n.treasuryCategoryRequired : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(labelText: l10n.treasuryDescriptionLabel, border: const OutlineInputBorder()),
                validator: (String? value) => (value == null || value.trim().isEmpty) ? l10n.treasuryDescriptionRequired : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _referenceController,
                decoration: InputDecoration(labelText: l10n.treasuryReferenceLabel, border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                icon: _isSaving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: Text(l10n.treasurySaveButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
