import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/finance/widgets/finance_labels.dart';
import 'package:man_digital/features/finance/widgets/operation_form_sheet.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Détail d'une opération de trésorerie, active ou supprimée.
Future<void> showOperationDetail(
  BuildContext context,
  FinancialTransactionModel entry,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    // Le formulaire s'ouvre depuis la page, une fois ce volet fermé.
    builder: (_) => _OperationDetailSheet(entry: entry, pageContext: context),
  );
}

class _OperationDetailSheet extends ConsumerWidget {
  const _OperationDetailSheet({required this.entry, required this.pageContext});

  final FinancialTransactionModel entry;
  final BuildContext pageContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final DepartmentModel? department = entry.departmentId == null
        ? null
        : ref.watch(departmentByIdProvider(entry.departmentId!)).value;
    final DonationModel? donation =
        (ref.watch(donationsProvider).value ?? const <DonationModel>[])
            .where((DonationModel d) => d.id == entry.sourceDonationId)
            .firstOrNull;
    final FinancialTransactionsNotifier notifier =
        ref.read(transactionsProvider.notifier);

    final List<(String, String?)> fields = <(String, String?)>[
      (l10n.treasuryDirectionLabel, directionLabel(l10n, entry.direction)),
      (l10n.donationAmountLabel, formatMoney(entry.amount, entry.currency)),
      (l10n.operationDateLabel, formatDateTime(entry.createdAt)),
      (l10n.treasuryCategoryLabel, entry.category),
      (l10n.treasuryDescriptionLabel, entry.description),
      (l10n.operationReferenceLabel, entry.reference),
      (l10n.auditEntityDepartment, department?.name),
      (l10n.operationProjectShortLabel, entry.projectLabel),
      if (donation != null)
        (
          l10n.operationLinkedDonationLabel,
          '${donationTypeLabel(l10n, donation.type)} · '
              '${formatDate(donation.createdAt)} · ${donation.formattedAmount}',
        ),
      (
        l10n.syncStateLabel,
        entry.isPendingSync ? l10n.syncPendingLabel : l10n.syncDoneLabel,
      ),
    ];

    void openForm({required bool duplicate}) {
      Navigator.of(context).pop();
      showOperationForm(pageContext, entry: entry, duplicate: duplicate);
    }

    Future<void> delete() async {
      if (!await confirmDelete(context, entry.category)) return;
      await notifier.softDeleteTransaction(entry.id);
      if (!context.mounted) return;
      showMessage(context, l10n.deletedNotice);
      Navigator.of(context).pop();
    }

    Future<void> restore() async {
      String message = l10n.restoredNotice;
      try {
        await notifier.restoreTransaction(entry.id);
      } on StateError {
        message = l10n.restoreLinkedDonationError;
      }
      if (!context.mounted) return;
      showMessage(context, message);
      Navigator.of(context).pop();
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
                  l10n.operationDetailTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ReportMenu(
                report: () => Report(
                  title: l10n.operationVoucherTitle,
                  fileName: 'operation_${entry.id.split('-').first}',
                  subtitle: entry.isDeleted ? l10n.deletedNotice : null,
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
          const SizedBox(height: 12),
          if (entry.isDeleted)
            FilledButton.icon(
              onPressed: restore,
              icon: const Icon(Icons.restore),
              label: Text(l10n.actionRestore),
            )
          else ...<Widget>[
            FilledButton.icon(
              onPressed: () => openForm(duplicate: false),
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.actionEdit),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => openForm(duplicate: true),
                    icon: const Icon(Icons.control_point_duplicate),
                    label: Text(l10n.actionDuplicate),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: delete,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.actionDelete),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
