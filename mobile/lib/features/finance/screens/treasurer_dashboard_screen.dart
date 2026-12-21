import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/core/widgets/sync_status_card.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/finance/widgets/amounts_hidden_button.dart';
import 'package:man_digital/features/finance/widgets/finance_labels.dart';
import 'package:man_digital/features/finance/widgets/operation_detail_sheet.dart';
import 'package:man_digital/features/finance/widgets/operation_form_sheet.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

/// Tableau de bord trésorier, protégé par RBAC.
class TreasurerDashboardScreen extends ConsumerStatefulWidget {
  const TreasurerDashboardScreen({super.key});

  @override
  ConsumerState<TreasurerDashboardScreen> createState() =>
      _TreasurerDashboardScreenState();
}

class _TreasurerDashboardScreenState
    extends ConsumerState<TreasurerDashboardScreen> {
  String _query = '';
  TransactionDirection? _direction;
  CurrencyCode? _currency;
  DateTimeRange? _period;
  bool _showDeleted = false;

  bool _matches(FinancialTransactionModel entry) {
    final String query = _query.trim().toLowerCase();
    final DateTimeRange? period = _period;
    final DateTime date = entry.createdAt.toLocal();
    return (_direction == null || entry.direction == _direction) &&
        (_currency == null || entry.currency == _currency) &&
        (period == null ||
            (!date.isBefore(period.start) &&
                date.isBefore(period.end.add(const Duration(days: 1))))) &&
        <String>[
          entry.category,
          entry.description,
          entry.reference ?? '',
          entry.projectLabel ?? '',
        ].any((String text) => text.toLowerCase().contains(query));
  }

  Future<void> _pickPeriod() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: _period,
    );
    if (picked != null) setState(() => _period = picked);
  }

  /// Totaux et journal de la sélection affichée.
  Report _journal(AppLocalizations l10n, List<FinancialTransactionModel> items) {
    final DateTimeRange? period = _period;
    double total(CurrencyCode currency, TransactionDirection direction) => items
        .where((FinancialTransactionModel e) =>
            e.currency == currency && e.direction == direction)
        .fold(0, (double sum, FinancialTransactionModel e) => sum + e.amount);
    return Report(
      title: l10n.treasuryJournalTitle,
      fileName: 'journal_tresorerie',
      subtitle: <String>[
        if (_showDeleted) l10n.filterDeleted,
        if (period != null)
          '${formatDate(period.start)} - ${formatDate(period.end)}',
      ].join(' · ').nullIfEmpty,
      sections: <ReportSection>[
        for (final CurrencyCode currency in CurrencyCode.values)
          if (items.any((FinancialTransactionModel e) => e.currency == currency))
            ReportSection(
              title: currency.code,
              fields: <(String, String)>[
                (
                  l10n.treasuryEntries,
                  formatMoney(
                    total(currency, TransactionDirection.entree),
                    currency,
                  ),
                ),
                (
                  l10n.treasuryExits,
                  formatMoney(
                    total(currency, TransactionDirection.sortie),
                    currency,
                  ),
                ),
              ],
            ),
        ReportSection(
          columns: <String>[
            l10n.donationReceiptDateLabel,
            l10n.treasuryDirectionLabel,
            l10n.treasuryCategoryLabel,
            l10n.treasuryDescriptionLabel,
            l10n.operationReferenceLabel,
            l10n.donationAmountLabel,
            l10n.donationCurrencyLabel,
          ],
          rows: <List<String>>[
            for (final FinancialTransactionModel entry in items)
              <String>[
                formatDate(entry.createdAt),
                directionLabel(l10n, entry.direction),
                entry.category,
                entry.description,
                entry.reference ?? '',
                entry.amount.toStringAsFixed(2).replaceAll('.', ','),
                entry.currency.code,
              ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final role = ref.watch(authProvider).user?.role;
    if (!canViewTreasurerDashboard(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.treasuryTitle)),
        body: const AccessDeniedView(),
      );
    }

    final AsyncValue<TreasurySummary> summaryAsync =
        ref.watch(treasurySummaryProvider);
    final AsyncValue<List<FinancialTransactionModel>> transactionsAsync = ref
        .watch(_showDeleted ? deletedTransactionsProvider : transactionsProvider);
    final List<FinancialTransactionModel> items =
        (transactionsAsync.value ?? const <FinancialTransactionModel>[])
            .where(_matches)
            .toList(growable: false);
    final bool hidden = ref.watch(amountsHiddenProvider);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DateTimeRange? period = _period;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.treasuryTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.accTitle,
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => context.push('/comptabilite'),
          ),
          const AmountsHiddenButton(),
          ReportMenu(report: () => _journal(l10n, items)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showOperationForm(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.treasuryAddOperation),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(transactionsProvider.notifier).refresh();
          ref.invalidate(linkableDonationsProvider);
          ref.invalidate(treasurySummaryProvider);
        },
        child: ListView(
          // Laisse la dernière ligne accessible sous le bouton flottant.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: <Widget>[
            Text(l10n.treasurySubtitle, style: textTheme.bodyMedium),
            const SyncStatusCard(),
            const SizedBox(height: 16),
            summaryAsync.when(
              skipLoadingOnReload: true,
              loading: () => const SkeletonList(withHeader: true),
              error: (_, _) => Text(l10n.financeGenericError),
              data: (TreasurySummary summary) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _CurrencyCard(summary: summary.usd, hidden: hidden),
                  _CurrencyCard(summary: summary.cdf, hidden: hidden),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.treasuryTransactionsTitle, style: textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.operationSearchHint,
              ),
              onChanged: (String value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final TransactionDirection direction
                    in TransactionDirection.values)
                  FilterChip(
                    label: Text(directionLabel(l10n, direction)),
                    selected: _direction == direction,
                    onSelected: (bool on) =>
                        setState(() => _direction = on ? direction : null),
                  ),
                for (final CurrencyCode currency in CurrencyCode.values)
                  FilterChip(
                    label: Text(currency.code),
                    selected: _currency == currency,
                    onSelected: (bool on) =>
                        setState(() => _currency = on ? currency : null),
                  ),
                InputChip(
                  avatar: const Icon(Icons.date_range_outlined, size: 18),
                  label: Text(
                    period == null
                        ? l10n.filterPeriod
                        : '${formatDate(period.start)} - ${formatDate(period.end)}',
                  ),
                  onPressed: _pickPeriod,
                  onDeleted: period == null
                      ? null
                      : () => setState(() => _period = null),
                ),
                FilterChip(
                  label: Text(l10n.filterDeleted),
                  selected: _showDeleted,
                  onSelected: (bool on) => setState(() => _showDeleted = on),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (transactionsAsync.hasError)
              Text(l10n.financeGenericError)
            else if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  l10n.treasuryNoTransactions,
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final FinancialTransactionModel item in items)
                _OperationTile(entry: item, hidden: hidden),
          ],
        ),
      ),
    );
  }
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}

class _CurrencyCard extends StatelessWidget {
  const _CurrencyCard({required this.summary, required this.hidden});

  final CurrencySummary summary;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppPalette palette = AppPalette.of(context);
    final CurrencyCode currency = summary.currency;
    String money(double amount) =>
        hidden ? hiddenAmount : formatMoney(amount, currency);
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
                Text(currency.code, style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            _SummaryLine(
              label: l10n.treasuryConfirmedNotCashed,
              value: money(summary.confirmedNotCashed),
              color: palette.info,
            ),
            _SummaryLine(
              label: l10n.treasuryManualEntries,
              value: money(summary.manualEntries),
              color: palette.success.withValues(alpha: 0.8),
            ),
            _SummaryLine(
              label: l10n.treasuryEntries,
              value: money(summary.entries),
              color: palette.success,
            ),
            _SummaryLine(
              label: l10n.treasuryExits,
              value: money(summary.exits),
              color: colors.error,
            ),
            const Divider(height: 20),
            _SummaryLine(
              label: l10n.treasuryBalance,
              value: money(summary.balance),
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
  const _OperationTile({required this.entry, required this.hidden});

  final FinancialTransactionModel entry;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final bool isEntry = entry.isEntry;
    final Color color =
        isEntry ? AppPalette.of(context).success : theme.colorScheme.error;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => showOperationDetail(context, entry),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          foregroundColor: color,
          child: Icon(isEntry ? Icons.south_west : Icons.north_east),
        ),
        title: Text(
          entry.category.isEmpty ? entry.description : entry.category,
        ),
        subtitle: Text(
          <String>[
            formatDateTime(entry.createdAt),
            if (entry.category.isNotEmpty) entry.description,
            if (entry.isPendingSync) l10n.syncPendingLabel,
          ].join(' • '),
        ),
        trailing: Text(
          hidden
              ? hiddenAmount
              : '${isEntry ? '+' : '-'}${formatMoney(entry.amount, entry.currency)}',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
