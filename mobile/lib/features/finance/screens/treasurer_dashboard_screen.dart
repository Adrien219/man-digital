import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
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

/// Tableau de bord trÃ©sorier â€” protÃ©gÃ© par [canViewTreasurerDashboard].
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
    final UserModel? user = ref.watch(authProvider).user;
    if (!canViewTreasurerDashboard(user?.role)) {
      return const _AccessDeniedView();
    }

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AsyncValue<TreasurySummary> summaryAsync =
        ref.watch(treasurySummaryProvider);
    final AsyncValue<List<FinancialTransactionModel>> journalAsync =
        ref.watch(transactionsProvider);
    final bool canRecord = canRecordAccountingEntry(user?.role);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.treasurerDashboardTitle)),
      floatingActionButton: canRecord
          ? FloatingActionButton.extended(
              onPressed: () => _openOperationForm(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.treasuryAddOperation),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Text(l10n.treasurySummaryTitle, style: textTheme.titleMedium),
          const SizedBox(height: 12),
          summaryAsync.when(
            data: (TreasurySummary summary) => Column(
              children: <Widget>[
                _CurrencySummaryCard(summary: summary.usd),
                _CurrencySummaryCard(summary: summary.cdf),
              ],
            ),
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (Object error, StackTrace stackTrace) => Text(
              l10n.financeGenericError,
              style: textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 24),
          Text(l10n.treasuryJournalTitle, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          journalAsync.when(
            data: (List<FinancialTransactionModel> entries) {
              if (entries.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    l10n.treasuryJournalEmpty,
                    style: textTheme.bodyMedium,
                  ),
                );
              }
              return Column(
                children: <Widget>[
                  for (final FinancialTransactionModel entry in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _OperationTile(entry: entry),
                    ),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (Object error, StackTrace stackTrace) => Text(
              l10n.financeGenericError,
              style: textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencySummaryCard extends StatelessWidget {
  const _CurrencySummaryCard({required this.summary});

  final CurrencySummary summary;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  _currencyLabel(l10n, summary.currency),
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _SummaryLine(
              label: l10n.treasuryEntries,
              value: _money(summary.entries, summary.currency),
              color: Colors.green.shade700,
            ),
            _SummaryLine(
              label: l10n.treasuryExits,
              value: _money(summary.exits, summary.currency),
              color: colors.error,
            ),
            const Divider(height: 20),
            _SummaryLine(
              label: l10n.treasuryBalance,
              value: _money(summary.balance, summary.currency),
              color: colors.onSurface,
              bold: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          Text(
            value,
            style: (bold ? textTheme.titleMedium : textTheme.bodyMedium)
                ?.copyWith(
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
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isEntry = entry.direction == TransactionDirection.entree;
    final Color accent = isEntry ? Colors.green.shade700 : colors.error;
    final String? reference = entry.reference;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.12),
          child: Icon(
            isEntry ? Icons.south_west : Icons.north_east,
            color: accent,
            size: 20,
          ),
        ),
        title: Text(
          entry.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${entry.category} â€¢ ${_formatDate(entry.createdAt)}'
          '${reference == null ? '' : ' â€¢ $reference'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(
              '${isEntry ? '+' : '-'}${entry.amount.toStringAsFixed(2)}',
              style: theme.textTheme.titleSmall?.copyWith(color: accent),
            ),
            Text(entry.currency.code, style: theme.textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _OperationFormSheet extends ConsumerStatefulWidget {
  const _OperationFormSheet();

  @override
  ConsumerState<_OperationFormSheet> createState() =>
      _OperationFormSheetState();
}

class _OperationFormSheetState extends ConsumerState<_OperationFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();

  TransactionDirection _direction = TransactionDirection.entree;
  CurrencyCode _currency = CurrencyCode.usd;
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final double amount = double.parse(
      _amountController.text.replaceAll(',', '.').trim(),
    );
    setState(() => _isSaving = true);
    try {
      await ref.read(transactionsProvider.notifier).recordTransaction(
            direction: _direction,
            category: _categoryController.text.trim(),
            amount: amount,
            currency: _currency,
            description: _descriptionController.text.trim(),
            reference: _referenceController.text,
            recordedByUserId: ref.read(authProvider).user?.id ?? 'local-user',
          );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.treasurySavedOffline)),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.financeGenericError)),
      );
    }
  }

  String? _validateAmount(String? raw, AppLocalizations l10n) {
    final double? parsed =
        double.tryParse((raw ?? '').replaceAll(',', '.').trim());
    if (parsed == null || parsed <= 0) {
      return l10n.donationAmountInvalid;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.treasuryOperationFormTitle,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(l10n.treasuryDirectionLabel, style: textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<TransactionDirection>(
                segments: <ButtonSegment<TransactionDirection>>[
                  ButtonSegment<TransactionDirection>(
                    value: TransactionDirection.entree,
                    label: Text(l10n.treasuryDirectionEntree),
                    icon: const Icon(Icons.south_west),
                  ),
                  ButtonSegment<TransactionDirection>(
                    value: TransactionDirection.sortie,
                    label: Text(l10n.treasuryDirectionSortie),
                    icon: const Icon(Icons.north_east),
                  ),
                ],
                selected: <TransactionDirection>{_direction},
                onSelectionChanged: (Set<TransactionDirection> selection) {
                  setState(() => _direction = selection.first);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.donationAmountLabel,
                  hintText: l10n.donationAmountHint,
                  border: const OutlineInputBorder(),
                ),
                validator: (String? value) => _validateAmount(value, l10n),
              ),
              const SizedBox(height: 16),
              Text(l10n.donationCurrencyLabel, style: textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<CurrencyCode>(
                segments: <ButtonSegment<CurrencyCode>>[
                  ButtonSegment<CurrencyCode>(
                    value: CurrencyCode.usd,
                    label: Text(l10n.currencyUsd),
                  ),
                  ButtonSegment<CurrencyCode>(
                    value: CurrencyCode.cdf,
                    label: Text(l10n.currencyCdf),
                  ),
                ],
                selected: <CurrencyCode>{_currency},
                onSelectionChanged: (Set<CurrencyCode> selection) {
                  setState(() => _currency = selection.first);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _categoryController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.treasuryCategoryLabel,
                  hintText: l10n.treasuryCategoryHint,
                  border: const OutlineInputBorder(),
                ),
                validator: (String? value) =>
                    (value ?? '').trim().isEmpty ? l10n.treasuryFieldRequired : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.treasuryDescriptionLabel,
                  hintText: l10n.treasuryDescriptionHint,
                  border: const OutlineInputBorder(),
                ),
                validator: (String? value) =>
                    (value ?? '').trim().isEmpty ? l10n.treasuryFieldRequired : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _referenceController,
                decoration: InputDecoration(
                  labelText: l10n.treasuryReferenceLabel,
                  hintText: l10n.treasuryReferenceHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _isSaving
                      ? l10n.treasurySavingLabel
                      : l10n.treasurySaveButton,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessDeniedView extends StatelessWidget {
  const _AccessDeniedView();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.financeAccessDeniedTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.lock_outline,
                size: 56,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.financeAccessDeniedTitle,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.financeAccessDeniedMessage,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.home_outlined),
                label: Text(l10n.financeBackHome),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

