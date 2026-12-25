import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/finance/widgets/finance_labels.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';

String donorLabel(AppLocalizations l10n, WidgetRef ref, DonationModel donation) {
  final String? id = donation.donorId;
  if (id == null && donation.donorName == null) {
    return l10n.donationDonorAnonymous;
  }
  return donation.donorName ??
      ref.read(memberNameProvider(id!)) ??
      // Trésorier : pas d'annuaire, mais la liste des donateurs de la compta.
      ref.read(donorNamesProvider)[id] ??
      l10n.offlineLoginRoleMember;
}

/// Reçu d'un don, avec les actions permises par le rôle.
Future<void> showDonationDetail(BuildContext context, DonationModel donation) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _DonationDetailSheet(donation: donation),
  );
}

class _DonationDetailSheet extends ConsumerWidget {
  const _DonationDetailSheet({required this.donation});

  final DonationModel donation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final role = ref.watch(authProvider).user?.role;
    final DonationsNotifier notifier = ref.read(donationsProvider.notifier);
    final bool isFinal = donation.receiptNumber != null;

    final List<(String, String?)> fields = <(String, String?)>[
      (
        l10n.donationReceiptNumberLabel,
        donation.receiptNumber ?? l10n.donationReceiptMissing,
      ),
      (l10n.donationReceiptDateLabel, formatDateTime(donation.createdAt)),
      (l10n.donationReceiptAmountLabel, donation.formattedAmount),
      (l10n.donationReceiptTypeLabel, donationTypeLabel(l10n, donation.type)),
      (
        l10n.paymentMethodLabel,
        donation.paymentMethod == null
            ? null
            : paymentMethodLabel(l10n, donation.paymentMethod!),
      ),
      (l10n.donationDonorLabel, donorLabel(l10n, ref, donation)),
      (l10n.donationReceiptStatusLabel, donationStatusLabel(l10n, donation)),
      (l10n.donationNotesShortLabel, donation.notes),
    ];

    Future<void> delete() async {
      if (!await confirmDelete(context, donation.formattedAmount)) return;
      await notifier.softDeleteDonation(donation.id);
      if (!context.mounted) return;
      showMessage(context, l10n.deletedNotice);
      Navigator.of(context).pop();
    }

    Future<void> restore() async {
      await notifier.restoreDonation(donation.id);
      if (!context.mounted) return;
      showMessage(context, l10n.restoredNotice);
      Navigator.of(context).pop();
    }

    void edit() {
      final GoRouter router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.push('/finance/donations/${donation.id}/edit');
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  isFinal ? l10n.receiptTitle : l10n.receiptProvisionalTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ReportMenu(
                report: () => Report(
                  title:
                      isFinal ? l10n.receiptTitle : l10n.receiptProvisionalTitle,
                  fileName: 'recu_${donation.id.split('-').first}',
                  subtitle: isFinal ? null : l10n.donationReceiptPending,
                  sections: <ReportSection>[
                    ReportSection(
                      fields: <(String, String)>[
                        for (final (String label, String? value) in fields)
                          (label, value ?? l10n.notProvided),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final (String label, String? value) in fields)
            InfoRow(label: label, value: value),
          if (!isFinal)
            Text(
              l10n.donationReceiptPending,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 12),
          if (donation.isDeleted)
            FilledButton.icon(
              onPressed: restore,
              icon: const Icon(Icons.restore),
              label: Text(l10n.actionRestore),
            )
          else ...<Widget>[
            if (canEditDonation(role) &&
                donation.status == DonationStatus.initie) ...<Widget>[
              FilledButton.icon(
                onPressed: edit,
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.actionEdit),
              ),
              const SizedBox(height: 8),
            ],
            if (canSoftDeleteDonation(role))
              OutlinedButton.icon(
                onPressed: delete,
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.actionDelete),
              ),
          ],
        ],
      ),
    );
  }
}
