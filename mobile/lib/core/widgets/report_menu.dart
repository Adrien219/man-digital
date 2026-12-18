import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/actions/device_actions.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/l10n/app_localizations.dart';

enum _ReportAction { copy, share, sendPdf, print, csv }

/// Menu commun : copier, partager, envoyer en PDF, imprimer, exporter.
class ReportMenu extends ConsumerWidget {
  const ReportMenu({super.key, required this.report});

  /// Construit au moment du clic, avec les données affichées.
  final Report Function() report;

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    _ReportAction action,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final DeviceActions device = ref.read(deviceActionsProvider);
    final Report document = report();
    Future<Uint8List> pdf() => document.toPdf(
          organization: l10n.churchName,
          footer: l10n.reportGeneratedAt(formatDateTime(DateTime.now())),
        );
    try {
      switch (action) {
        case _ReportAction.copy:
          await device.copy(document.toText());
          if (context.mounted) showMessage(context, l10n.copiedNotice);
        case _ReportAction.share:
          await device.shareText(document.toText(), subject: document.title);
        case _ReportAction.sendPdf:
          await device.shareFile(
            await pdf(),
            fileName: '${document.fileName}.pdf',
            mimeType: 'application/pdf',
          );
        case _ReportAction.print:
          await device.printPdf(await pdf(), name: document.fileName);
        case _ReportAction.csv:
          await device.shareFile(
            document.toCsv(),
            fileName: '${document.fileName}.csv',
            mimeType: 'text/csv',
          );
      }
    } on Exception {
      if (context.mounted) showMessage(context, l10n.actionUnavailable);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    PopupMenuItem<_ReportAction> item(
      _ReportAction value,
      IconData icon,
      String label,
    ) {
      return PopupMenuItem<_ReportAction>(
        value: value,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon),
          title: Text(label),
        ),
      );
    }

    return PopupMenuButton<_ReportAction>(
      tooltip: l10n.actionPrintAndShare,
      icon: const Icon(Icons.ios_share),
      onSelected: (_ReportAction action) => _run(context, ref, action),
      itemBuilder: (_) => <PopupMenuEntry<_ReportAction>>[
        item(_ReportAction.print, Icons.print_outlined, l10n.actionPrint),
        item(
          _ReportAction.sendPdf,
          Icons.picture_as_pdf_outlined,
          l10n.actionSendPdf,
        ),
        item(_ReportAction.share, Icons.send_outlined, l10n.actionShare),
        item(_ReportAction.copy, Icons.copy_outlined, l10n.actionCopy),
        if (report().hasTable)
          item(_ReportAction.csv, Icons.table_view_outlined, l10n.actionExportCsv),
      ],
    );
  }
}
