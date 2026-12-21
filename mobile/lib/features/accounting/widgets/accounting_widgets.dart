import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/actions/device_actions.dart';
import 'package:man_digital/core/network/authed_api.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/providers/accounting_repository.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Message lisible pour une action refusée ou impossible.
String accountingErrorText(AppLocalizations l10n, Object error) =>
    serverMessage(error) ??
    (isOffline(error) ? l10n.accOfflineActionError : l10n.financeGenericError);

void showAccountingError(BuildContext context, Object error) {
  showMessage(
    context,
    accountingErrorText(AppLocalizations.of(context)!, error),
  );
}

/// Annonce l'issue d'une création : envoyée, ou gardée pour plus tard.
void showSubmitOutcome(BuildContext context, SubmitOutcome outcome) {
  final AppLocalizations l10n = AppLocalizations.of(context)!;
  showMessage(
    context,
    outcome == SubmitOutcome.sent ? l10n.accSavedNotice : l10n.accQueuedNotice,
  );
}

IconData accountKindIcon(CashAccountKind kind) => switch (kind) {
  CashAccountKind.especes => Icons.payments_outlined,
  CashAccountKind.banque => Icons.account_balance_outlined,
  _ => Icons.phone_android_outlined,
};

String countSheetStatusLabel(AppLocalizations l10n, CountSheetStatus status) =>
    switch (status) {
      CountSheetStatus.enAttente => l10n.accSheetStatusWaiting,
      CountSheetStatus.concordant => l10n.accSheetStatusMatching,
      CountSheetStatus.ecart => l10n.accSheetStatusGap,
      CountSheetStatus.comptabilise => l10n.accSheetStatusPosted,
    };

String expenseStatusLabel(AppLocalizations l10n, ExpenseStatus status) =>
    switch (status) {
      ExpenseStatus.soumise => l10n.accExpenseStatusSubmitted,
      ExpenseStatus.approuvee => l10n.accExpenseStatusApproved,
      ExpenseStatus.rejetee => l10n.accExpenseStatusRejected,
      ExpenseStatus.payee => l10n.accExpenseStatusPaid,
      ExpenseStatus.annulee => l10n.accExpenseStatusCancelled,
    };

/// Choix d'une caisse active, filtrée par devise ou par type.
class AccountDropdown extends ConsumerWidget {
  const AccountDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.currency,
    this.mobileMoneyOnly = false,
    this.label,
  });

  final String? value;
  final ValueChanged<CashAccount?> onChanged;
  final CurrencyCode? currency;
  final bool mobileMoneyOnly;
  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool showBalance = canViewAccounting(
      ref.watch(authProvider).user?.role,
    );
    final List<CashAccount> accounts =
        (ref.watch(cashAccountsProvider).value ?? const <CashAccount>[])
            .where(
              (CashAccount a) =>
                  a.isActive &&
                  (currency == null || a.currency == currency) &&
                  (!mobileMoneyOnly || a.kind.isMobileMoney),
            )
            .toList(growable: false);
    final bool known = accounts.any((CashAccount a) => a.id == value);
    return DropdownButtonFormField<String>(
      initialValue: known ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label ?? l10n.accAccountLabel),
      items: <DropdownMenuItem<String>>[
        for (final CashAccount account in accounts)
          DropdownMenuItem<String>(
            value: account.id,
            child: Text(
              showBalance
                  ? '${account.name} · ${formatMoney(account.balance, account.currency)}'
                  : account.name,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      validator: (String? v) => v == null ? l10n.accRequiredField : null,
      onChanged: (String? id) =>
          onChanged(accounts.where((CashAccount a) => a.id == id).firstOrNull),
    );
  }
}

/// Choix d'une rubrique fixe de recette ou de dépense.
class CategoryDropdown extends ConsumerWidget {
  const CategoryDropdown({
    super.key,
    required this.value,
    required this.income,
    required this.onChanged,
  });

  final String? value;
  final bool income;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<AccountingCategory> categories =
        (ref.watch(categoriesProvider).value ?? const <AccountingCategory>[])
            .where((AccountingCategory c) => c.isIncome == income)
            .toList(growable: false);
    final bool known = categories.any((AccountingCategory c) => c.id == value);
    return DropdownButtonFormField<String>(
      key: ValueKey<bool>(income),
      initialValue: known ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: l10n.accCategoryLabel),
      items: <DropdownMenuItem<String>>[
        for (final AccountingCategory category in categories)
          DropdownMenuItem<String>(
            value: category.id,
            child: Text(category.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (String? v) => v == null ? l10n.accRequiredField : null,
      onChanged: onChanged,
    );
  }
}

/// Libellé d'une rubrique à partir de son identifiant.
String categoryLabel(WidgetRef ref, String id) =>
    (ref.watch(categoriesProvider).value ?? const <AccountingCategory>[])
        .where((AccountingCategory c) => c.id == id)
        .firstOrNull
        ?.label ??
    '—';

/// Saisie du billetage : un nombre de billets par coupure, total en direct.
class BilletageEditor extends StatelessWidget {
  const BilletageEditor({
    super.key,
    required this.currency,
    required this.counts,
    required this.onChanged,
  });

  final CurrencyCode currency;
  final Map<int, int> counts;
  final ValueChanged<Map<int, int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<int> faces = denominationsByCurrency[currency]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            // Deux colonnes sur téléphone, plus sur grand écran : libellés lisibles.
            final int columns = (constraints.maxWidth / 170).floor().clamp(
              2,
              4,
            );
            final double width =
                (constraints.maxWidth - 8 * (columns - 1)) / columns;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final int face in faces)
                  SizedBox(
                    width: width,
                    child: TextFormField(
                      key: ValueKey<String>('${currency.code}-$face'),
                      initialValue: counts[face]?.toString() ?? '',
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.accBillLabel('$face ${currency.code}'),
                      ),
                      onChanged: (String raw) {
                        final int quantity = int.tryParse(raw.trim()) ?? 0;
                        onChanged(<int, int>{
                          ...counts,
                          face: quantity < 0 ? 0 : quantity,
                        });
                      },
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          l10n.accCountTotal(formatMoney(countTotal(counts), currency)),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

/// Liste et ajout des justificatifs (photo de facture, reçu, PDF).
class AttachmentsSection extends ConsumerStatefulWidget {
  const AttachmentsSection({
    super.key,
    required this.targetType,
    required this.targetId,
    this.canAdd = true,
  });

  /// `operation`, `depense`, `bordereau` ou `releve`.
  final String targetType;
  final String targetId;
  final bool canAdd;

  @override
  ConsumerState<AttachmentsSection> createState() => _AttachmentsSectionState();
}

class _AttachmentsSectionState extends ConsumerState<AttachmentsSection> {
  late Future<List<Map<String, dynamic>>> _items = _load();
  bool _busy = false;

  Future<List<Map<String, dynamic>>> _load() => ref
      .read(accountingRepositoryProvider)
      .fetchList(
        '/justificatifs',
        query: <String, dynamic>{
          'cible': widget.targetType,
          'cible_id': widget.targetId,
        },
      );

  static const Map<String, String> _types = <String, String>{
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'pdf': 'application/pdf',
  };

  Future<void> _add() async {
    final PlatformFile? file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: _types.keys.toList(),
    );
    if (file == null) return;
    final String? type = _types[(file.extension ?? '').toLowerCase()];
    if (type == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final Uint8List bytes = await file.readAsBytes();
      await ref
          .read(accountingRepositoryProvider)
          .post('/justificatifs', <String, dynamic>{
            'target_type': widget.targetType,
            'target_id': widget.targetId,
            'filename': file.name,
            'content_type': type,
            'data_base64': base64Encode(bytes),
          });
      if (mounted)
        showMessage(context, AppLocalizations.of(context)!.accAttachmentAdded);
      setState(() => _items = _load());
    } catch (error) {
      if (mounted) showAccountingError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(Map<String, dynamic> item) async {
    try {
      final Response<List<int>> response = await ref
          .read(authedApiProvider)
          .send(
            (Dio dio) => dio.get<List<int>>(
              '${AccountingRepository.base}/justificatifs/${item['id']}/fichier',
              options: Options(responseType: ResponseType.bytes),
            ),
          );
      await ref
          .read(deviceActionsProvider)
          .shareFile(
            Uint8List.fromList(response.data ?? <int>[]),
            fileName: item['filename'] as String,
            mimeType: item['content_type'] as String,
          );
    } catch (error) {
      if (mounted) showAccountingError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.accAttachmentsTitle,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            if (widget.canAdd)
              TextButton.icon(
                onPressed: _busy ? null : _add,
                icon: const Icon(Icons.attach_file),
                label: Text(l10n.accAttachmentAdd),
              ),
          ],
        ),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _items,
          builder:
              (
                BuildContext context,
                AsyncSnapshot<List<Map<String, dynamic>>> snap,
              ) {
                if (snap.hasError)
                  return Text(accountingErrorText(l10n, snap.error!));
                final List<Map<String, dynamic>> items =
                    snap.data ?? <Map<String, dynamic>>[];
                if (snap.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (items.isEmpty) return Text(l10n.accAttachmentsEmpty);
                return Column(
                  children: <Widget>[
                    for (final Map<String, dynamic> item in items)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          item['content_type'] == 'application/pdf'
                              ? Icons.picture_as_pdf_outlined
                              : Icons.image_outlined,
                        ),
                        title: Text(item['filename'] as String),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => _open(item),
                      ),
                  ],
                );
              },
        ),
      ],
    );
  }
}

/// Bandeau « données du … » quand l'écran affiche la copie locale.
class CachedNotice extends StatelessWidget {
  const CachedNotice({super.key, required this.fetchedAt});

  final DateTime? fetchedAt;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final DateTime? at = fetchedAt;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.cloud_off_outlined),
        title: Text(
          at == null
              ? l10n.offlineBadge
              : l10n.accCachedNotice(formatDateTime(at)),
        ),
      ),
    );
  }
}
