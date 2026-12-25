import 'package:flutter/material.dart';
import 'package:man_digital/core/layout/breakpoints.dart';
import 'package:man_digital/core/layout/page_panel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/finance/widgets/amounts_hidden_button.dart';
import 'package:man_digital/features/finance/widgets/donation_detail_sheet.dart';
import 'package:man_digital/features/finance/widgets/finance_labels.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';

/// Historique des dons : recherche, filtres, reçu, export et corbeille.
class DonationsHistoryScreen extends ConsumerStatefulWidget {
  const DonationsHistoryScreen({super.key});

  @override
  ConsumerState<DonationsHistoryScreen> createState() =>
      _DonationsHistoryScreenState();
}

class _DonationsHistoryScreenState
    extends ConsumerState<DonationsHistoryScreen> {
  String _query = '';
  CurrencyCode? _currency;
  DonationType? _type;
  DonationStatus? _status;
  bool _showDeleted = false;

  Report _report(AppLocalizations l10n, List<DonationModel> donations) {
    return Report(
      title: l10n.donationHistoryTitle,
      fileName: 'dons',
      subtitle: _showDeleted ? l10n.filterDeleted : null,
      sections: <ReportSection>[
        ReportSection(
          columns: <String>[
            l10n.donationReceiptDateLabel,
            l10n.donationDonorLabel,
            l10n.donationTypeLabel,
            l10n.paymentMethodLabel,
            l10n.donationAmountLabel,
            l10n.donationCurrencyLabel,
            l10n.donationReceiptStatusLabel,
            l10n.donationReceiptNumberLabel,
          ],
          rows: <List<String>>[
            for (final DonationModel donation in donations)
              <String>[
                formatDate(donation.createdAt),
                donorLabel(l10n, ref, donation),
                donationTypeLabel(l10n, donation.type),
                donation.paymentMethod == null
                    ? ''
                    : paymentMethodLabel(l10n, donation.paymentMethod!),
                donation.amount.toStringAsFixed(2).replaceAll('.', ','),
                donation.currency.code,
                donationStatusLabel(l10n, donation),
                donation.receiptNumber ?? '',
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
    final AsyncValue<List<DonationModel>> donationsAsync = ref.watch(
      _showDeleted ? deletedDonationsProvider : donationsProvider,
    );
    final bool hidden = ref.watch(amountsHiddenProvider);
    // Redessine la liste quand les noms des donateurs arrivent (trésorerie).
    ref.watch(donorNamesProvider);
    final String query = _query.trim().toLowerCase();
    final List<DonationModel> donations = <DonationModel>[
      for (final DonationModel donation
          in donationsAsync.value ?? const <DonationModel>[])
        if ((_currency == null || donation.currency == _currency) &&
            (_type == null || donation.type == _type) &&
            (_status == null || donation.status == _status) &&
            '${donorLabel(l10n, ref, donation)} ${donation.notes ?? ''} '
                    '${donation.receiptNumber ?? ''}'
                .toLowerCase()
                .contains(query))
          donation,
    ];

    final bool wide = isDesktop(context);
    final Widget filters = Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final CurrencyCode currency in CurrencyCode.values)
          FilterChip(
            label: Text(currency.code),
            selected: _currency == currency,
            onSelected: (bool on) =>
                setState(() => _currency = on ? currency : null),
          ),
        for (final DonationType type in DonationType.values)
          FilterChip(
            label: Text(donationTypeLabel(l10n, type)),
            selected: _type == type,
            onSelected: (bool on) => setState(() => _type = on ? type : null),
          ),
        for (final (DonationStatus status, String label)
            in <(DonationStatus, String)>[
              (DonationStatus.initie, l10n.donationStatusInitie),
              (DonationStatus.confirme, l10n.donationStatusConfirme),
            ])
          FilterChip(
            label: Text(label),
            selected: _status == status,
            onSelected: (bool on) =>
                setState(() => _status = on ? status : null),
          ),
        if (canSoftDeleteDonation(role))
          FilterChip(
            label: Text(l10n.filterDeleted),
            selected: _showDeleted,
            onSelected: (bool on) => setState(() => _showDeleted = on),
          ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.donationHistoryTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.accAttestationTitle,
            icon: const Icon(Icons.workspace_premium_outlined),
            onPressed: () => context.push('/comptabilite/attestation'),
          ),
          const AmountsHiddenButton(),
          ReportMenu(report: () => _report(l10n, donations)),
        ],
      ),
      floatingActionButton: canCreateDonation(role) && !wide
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/finance/donate'),
              icon: const Icon(Icons.add),
              label: Text(l10n.donationFormTitle),
            )
          : null,
      body: PageWithPanel(
        title: l10n.panelFiltersTitle,
        panel: <Widget>[
          Text(
            l10n.panelFilterBy,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          filters,
          const SizedBox(height: 24),
          if (canCreateDonation(role))
            PanelAction(
              icon: Icons.add,
              label: l10n.donationFormTitle,
              hint: l10n.panelNewDonationHint,
              onTap: () => context.push('/finance/donate'),
            ),
          PanelAction(
            icon: Icons.workspace_premium_outlined,
            label: l10n.accAttestationTitle,
            hint: l10n.panelAttestationHint,
            onTap: () => context.push('/comptabilite/attestation'),
          ),
        ],
        child: RefreshIndicator(
          onRefresh: () => ref.read(donationsProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: <Widget>[
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.donationSearchHint,
                ),
                onChanged: (String value) => setState(() => _query = value),
              ),
              const SizedBox(height: 8),
              if (!wide) filters,
              const SizedBox(height: 12),
              if (donationsAsync.hasError)
                Text(l10n.financeGenericError)
              else if (donations.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.donationEmptyList,
                    textAlign: TextAlign.center,
                  ),
                )
              else ...<Widget>[
                Text(
                  l10n.donationListCount(donations.length),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 8),
                for (final DonationModel donation in donations)
                  _DonationTile(
                    donation: donation,
                    donor: donorLabel(l10n, ref, donation),
                    hidden: hidden,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DonationTile extends StatelessWidget {
  const _DonationTile({
    required this.donation,
    required this.donor,
    required this.hidden,
  });

  final DonationModel donation;
  final String donor;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => showDonationDetail(context, donation),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
          foregroundColor: theme.colorScheme.primary,
          child: const Icon(Icons.volunteer_activism_outlined, size: 20),
        ),
        title: Text('${donationTypeLabel(l10n, donation.type)} · $donor'),
        subtitle: Text(
          <String>[
            formatDateTime(donation.createdAt),
            donationStatusLabel(l10n, donation),
            ?donation.receiptNumber,
          ].join(' • '),
        ),
        trailing: Text(
          hidden ? hiddenAmount : donation.formattedAmount,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
