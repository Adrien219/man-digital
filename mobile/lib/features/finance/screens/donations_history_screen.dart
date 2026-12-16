import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

String _formatDate(DateTime value) =>
    DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());

String _donationTypeLabel(AppLocalizations l10n, DonationType type) {
  switch (type) {
    case DonationType.dime:
      return l10n.donationTypeDime;
    case DonationType.offrande:
      return l10n.donationTypeOffrande;
    case DonationType.donProjet:
      return l10n.donationTypeProjet;
  }
}

String _donationStatusLabel(AppLocalizations l10n, DonationModel donation) {
  if (donation.isPendingSync) {
    return l10n.donationStatusEnAttenteSync;
  }
  switch (donation.status) {
    case DonationStatus.initie:
      return l10n.donationStatusInitie;
    case DonationStatus.confirme:
      return l10n.donationStatusConfirme;
    case DonationStatus.echoue:
      return l10n.donationStatusEchoue;
    case DonationStatus.annule:
      return l10n.donationStatusAnnule;
  }
}

String _currencyLabel(AppLocalizations l10n, CurrencyCode currency) =>
    currency == CurrencyCode.usd ? l10n.currencyUsd : l10n.currencyCdf;

/// Historique des dons avec filtre par devise et aperÃ§u de reÃ§u.
class DonationsHistoryScreen extends ConsumerStatefulWidget {
  const DonationsHistoryScreen({super.key});

  @override
  ConsumerState<DonationsHistoryScreen> createState() =>
      _DonationsHistoryScreenState();
}

class _DonationsHistoryScreenState extends ConsumerState<DonationsHistoryScreen> {
  CurrencyCode? _filter;

  Future<void> _openReceipt(DonationModel donation) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) =>
          _ReceiptSheet(donation: donation),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<DonationModel>> donationsAsync =
        ref.watch(donationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.donationHistoryTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.homeFinanceDonate,
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/finance/donate'),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChoiceChip(
                  label: Text(l10n.donationFilterAll),
                  selected: _filter == null,
                  onSelected: (bool selected) {
                    if (selected) {
                      setState(() => _filter = null);
                    }
                  },
                ),
                ChoiceChip(
                  label: Text(l10n.currencyUsd),
                  selected: _filter == CurrencyCode.usd,
                  onSelected: (bool selected) {
                    if (selected) {
                      setState(() => _filter = CurrencyCode.usd);
                    }
                  },
                ),
                ChoiceChip(
                  label: Text(l10n.currencyCdf),
                  selected: _filter == CurrencyCode.cdf,
                  onSelected: (bool selected) {
                    if (selected) {
                      setState(() => _filter = CurrencyCode.cdf);
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: donationsAsync.when(
              data: (List<DonationModel> donations) {
                final List<DonationModel> filtered = _filter == null
                    ? donations
                    : donations
                        .where((DonationModel donation) =>
                            donation.currency == _filter)
                        .toList(growable: false);

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.donationEmptyList,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  );
                }

                final bool hasPending = donations
                    .any((DonationModel donation) => donation.isPendingSync);

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length + 1,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) {
                    if (index == 0) {
                      return Row(
                        children: <Widget>[
                          Text(
                            l10n.donationListCount(filtered.length),
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const Spacer(),
                          if (hasPending) _OfflineBadge(label: l10n.offlineBadge),
                        ],
                      );
                    }
                    final DonationModel donation = filtered[index - 1];
                    return _DonationTile(
                      donation: donation,
                      onTap: () => _openReceipt(donation),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace stackTrace) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.financeGenericError,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DonationTile extends StatelessWidget {
  const _DonationTile({required this.donation, required this.onTap});

  final DonationModel donation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String? receipt = donation.receiptNumber;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: 0.12),
          child: Icon(
            Icons.volunteer_activism_outlined,
            color: colors.primary,
            size: 20,
          ),
        ),
        title: Text(_donationTypeLabel(l10n, donation.type)),
        subtitle: Text(
          '${donation.formattedAmount} â€¢ ${_formatDate(donation.createdAt)}'
          '${receipt == null ? '' : ' â€¢ $receipt'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: _StatusBadge(
          label: _donationStatusLabel(l10n, donation),
          color: _statusColor(context, donation),
        ),
      ),
    );
  }

  Color _statusColor(BuildContext context, DonationModel donation) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    if (donation.isPendingSync) {
      return colors.tertiary;
    }
    switch (donation.status) {
      case DonationStatus.confirme:
        return Colors.green.shade700;
      case DonationStatus.echoue:
      case DonationStatus.annule:
        return colors.error;
      case DonationStatus.initie:
        return colors.primary;
    }
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.tertiary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.cloud_off_outlined, size: 13, color: colors.tertiary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: colors.tertiary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptSheet extends ConsumerWidget {
  const _ReceiptSheet({required this.donation});

  final DonationModel donation;

  Future<bool?> _confirmDelete(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.donationDeleteConfirmTitle),
        content: Text(l10n.donationDeleteConfirmMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.financeCancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.donationDeleteButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final String? notes = donation.notes;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 4,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.donationReceiptTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          _ReceiptRow(
            label: l10n.donationReceiptNumberLabel,
            value: donation.receiptNumber ?? l10n.donationReceiptMissing,
            emphasize: donation.receiptNumber != null,
          ),
          _ReceiptRow(
            label: l10n.donationReceiptDateLabel,
            value: _formatDate(donation.createdAt),
          ),
          _ReceiptRow(
            label: l10n.donationReceiptAmountLabel,
            value: donation.formattedAmount,
          ),
          _ReceiptRow(
            label: l10n.donationReceiptTypeLabel,
            value: _donationTypeLabel(l10n, donation.type),
          ),
          _ReceiptRow(
            label: l10n.donationCurrencyLabel,
            value: _currencyLabel(l10n, donation.currency),
          ),
          _ReceiptRow(
            label: l10n.donationDonorLabel,
            value: donation.donorName ??
                donation.donorId ??
                l10n.donationDonorAnonymous,
          ),
          _ReceiptRow(
            label: l10n.donationReceiptStatusLabel,
            value: _donationStatusLabel(l10n, donation),
          ),
          if (donation.isPendingSync) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              l10n.donationReceiptPending,
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (notes != null && notes.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(notes, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () async {
              final bool? confirmed = await _confirmDelete(context, l10n);
              if (confirmed != true) {
                return;
              }
              await ref
                  .read(donationsProvider.notifier)
                  .softDeleteDonation(donation.id);
              if (!context.mounted) {
                return;
              }
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.donationDeleteButton),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.donationDetailClose),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 130,
            child: Text(label, style: textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: emphasize ? textTheme.titleMedium : textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
