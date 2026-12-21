import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/utils/uuid.dart';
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

/// Bordereaux de comptage des offrandes, par culte.
class CountSheetsScreen extends ConsumerWidget {
  const CountSheetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canCountOfferings(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accSheetsTitle)),
        body: const AccessDeniedView(),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accSheetsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const CountSheetFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: Text(l10n.accNewSheet),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(countSheetsProvider),
        child: ref
            .watch(countSheetsProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, _) => ListView(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(accountingErrorText(l10n, error)),
                  ),
                ],
              ),
              data: (List<CountSheet> sheets) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: <Widget>[
                  Text(l10n.accSheetsHint),
                  const SizedBox(height: 8),
                  if (sheets.isEmpty) Text(l10n.accEmptyList),
                  for (final CountSheet sheet in sheets)
                    Card(
                      child: ListTile(
                        title: Text(sheet.serviceLabel),
                        subtitle: Text(
                          '${formatDate(sheet.serviceDate)} · '
                          '${countSheetStatusLabel(l10n, sheet.status)}',
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              sheet.firstCountTotal == null
                                  ? l10n.accCountHidden
                                  : formatMoney(
                                      sheet.firstCountTotal!,
                                      sheet.currency,
                                    ),
                            ),
                            if ((sheet.discrepancy ?? 0) != 0)
                              Text(
                                l10n.accGapShort(
                                  formatMoney(
                                    sheet.discrepancy!,
                                    sheet.currency,
                                  ),
                                ),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                          ],
                        ),
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          useSafeArea: true,
                          showDragHandle: true,
                          builder: (_) => _SheetDetail(sheet: sheet),
                        ),
                      ),
                    ),
                ],
              ),
            ),
      ),
    );
  }
}

class _SheetDetail extends ConsumerStatefulWidget {
  const _SheetDetail({required this.sheet});

  final CountSheet sheet;

  @override
  ConsumerState<_SheetDetail> createState() => _SheetDetailState();
}

class _SheetDetailState extends ConsumerState<_SheetDetail> {
  Map<int, int> _second = <int, int>{};
  final TextEditingController _comment = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _run(String path, Map<String, dynamic> body) async {
    setState(() => _busy = true);
    try {
      await ref.read(accountingRepositoryProvider).post(path, body);
      refreshAccounting(ref);
      if (!mounted) return;
      showSubmitOutcome(context, SubmitOutcome.sent);
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) showAccountingError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final CountSheet sheet = widget.sheet;
    final UserModel? user = ref.watch(authProvider).user;
    final bool posted = sheet.status == CountSheetStatus.comptabilise;
    final bool canSecondCount =
        !posted &&
        user != null &&
        canCountOfferings(user.role) &&
        user.id != sheet.firstCounterUserId &&
        (sheet.secondCounterUserId == null ||
            sheet.secondCounterUserId == user.id);
    final bool canPost =
        !posted &&
        sheet.status != CountSheetStatus.enAttente &&
        canWriteAccounting(user?.role);
    final String url = '/bordereaux/${sheet.id}';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              sheet.serviceLabel,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            InfoRow(
              label: l10n.accServiceDate,
              value: formatDate(sheet.serviceDate),
            ),
            InfoRow(
              label: l10n.accStatusLabel,
              value: countSheetStatusLabel(l10n, sheet.status),
            ),
            InfoRow(
              label: l10n.accFirstCount,
              value: sheet.firstCountTotal == null
                  ? l10n.accCountHidden
                  : formatMoney(sheet.firstCountTotal!, sheet.currency),
            ),
            if (sheet.secondCountTotal != null)
              InfoRow(
                label: l10n.accSecondCount,
                value: formatMoney(sheet.secondCountTotal!, sheet.currency),
              ),
            if (sheet.discrepancy != null)
              InfoRow(
                label: l10n.accGapLabel,
                value: formatMoney(sheet.discrepancy!, sheet.currency),
              ),
            if (sheet.discrepancyComment != null)
              InfoRow(
                label: l10n.accGapComment,
                value: sheet.discrepancyComment!,
              ),
            for (final (String categoryId, double amount) in sheet.lines)
              InfoRow(
                label: categoryLabel(ref, categoryId),
                value: formatMoney(amount, sheet.currency),
              ),
            if (canSecondCount) ...<Widget>[
              const Divider(height: 32),
              Text(l10n.accSecondCountHint),
              const SizedBox(height: 8),
              BilletageEditor(
                currency: sheet.currency,
                counts: _second,
                onChanged: (Map<int, int> v) => setState(() => _second = v),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy || countTotal(_second) <= 0
                    ? null
                    : () => _run('$url/second-comptage', <String, dynamic>{
                        'denominations': <String, int>{
                          for (final MapEntry<int, int> e in _second.entries)
                            if (e.value > 0) '${e.key}': e.value,
                        },
                      }),
                child: Text(l10n.accSaveSecondCount),
              ),
            ],
            if (canPost) ...<Widget>[
              const Divider(height: 32),
              if (sheet.status == CountSheetStatus.ecart)
                TextField(
                  controller: _comment,
                  decoration: InputDecoration(labelText: l10n.accGapComment),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run('$url/comptabiliser', <String, dynamic>{
                        'discrepancy_comment': emptyToNull(_comment.text),
                      }),
                child: Text(l10n.accPostSheet),
              ),
            ],
            const Divider(height: 32),
            AttachmentsSection(targetType: 'bordereau', targetId: sheet.id),
          ],
        ),
      ),
    );
  }
}

/// Saisie du bordereau par le premier compteur : billetage et ventilation.
class CountSheetFormScreen extends ConsumerStatefulWidget {
  const CountSheetFormScreen({super.key});

  @override
  ConsumerState<CountSheetFormScreen> createState() =>
      _CountSheetFormScreenState();
}

class _Line {
  String? categoryId;
  final TextEditingController amount = TextEditingController();
}

class _CountSheetFormScreenState extends ConsumerState<CountSheetFormScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _label = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  final List<_Line> _lines = <_Line>[_Line()];
  CurrencyCode _currency = CurrencyCode.usd;
  CashAccount? _account;
  DateTime _date = DateTime.now();
  Map<int, int> _counts = <int, int>{};
  bool _saving = false;

  @override
  void dispose() {
    _label.dispose();
    _notes.dispose();
    for (final _Line line in _lines) {
      line.amount.dispose();
    }
    super.dispose();
  }

  double get _gap => allocationGap(
    _counts,
    _lines.map((_Line l) => parseAmount(l.amount.text) ?? 0),
  );

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_form.currentState!.validate()) return;
    if (countTotal(_counts) <= 0 || _gap != 0) {
      showMessage(context, l10n.accAllocationMismatch);
      return;
    }
    setState(() => _saving = true);
    try {
      final SubmitOutcome outcome = await ref
          .read(accountingRepositoryProvider)
          .submit(
            '/bordereaux',
            <String, dynamic>{
              'id': newUuid(),
              'service_date': isoDay(_date),
              'service_label': _label.text.trim(),
              'currency': _currency.code,
              'cash_account_id': _account!.id,
              'denominations': <String, int>{
                for (final MapEntry<int, int> e in _counts.entries)
                  if (e.value > 0) '${e.key}': e.value,
              },
              'lines': <Map<String, String>>[
                for (final _Line line in _lines)
                  <String, String>{
                    'category_id': line.categoryId!,
                    'amount': parseAmount(line.amount.text)!.toStringAsFixed(2),
                  },
              ],
              'notes': emptyToNull(_notes.text),
            },
            label: l10n.accOutboxSheetLabel(
              formatDate(_date),
              _label.text.trim(),
            ),
          );
      refreshAccounting(ref);
      if (!mounted) return;
      showSubmitOutcome(context, outcome);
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
    final double gap = _gap;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accNewSheet)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            TextFormField(
              controller: _label,
              decoration: InputDecoration(
                labelText: l10n.accServiceLabel,
                hintText: l10n.accServiceLabelHint,
              ),
              validator: (String? v) =>
                  (v ?? '').trim().isEmpty ? l10n.accRequiredField : null,
            ),
            const SizedBox(height: 8),
            DateField(
              label: l10n.accServiceDate,
              value: _date,
              clearable: false,
              onChanged: (DateTime? d) => setState(() => _date = d ?? _date),
            ),
            const SizedBox(height: 8),
            SegmentedButton<CurrencyCode>(
              segments: <ButtonSegment<CurrencyCode>>[
                for (final CurrencyCode c in CurrencyCode.values)
                  ButtonSegment<CurrencyCode>(value: c, label: Text(c.code)),
              ],
              selected: <CurrencyCode>{_currency},
              onSelectionChanged: (Set<CurrencyCode> v) => setState(() {
                _currency = v.first;
                _account = null;
                _counts = <int, int>{};
              }),
            ),
            const SizedBox(height: 8),
            AccountDropdown(
              key: ValueKey<CurrencyCode>(_currency),
              currency: _currency,
              value: _account?.id,
              onChanged: (CashAccount? a) => setState(() => _account = a),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.accBilletageTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            BilletageEditor(
              key: ValueKey<CurrencyCode>(_currency),
              currency: _currency,
              counts: _counts,
              onChanged: (Map<int, int> v) => setState(() => _counts = v),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.accAllocationTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final _Line line in _lines)
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: CategoryDropdown(
                      value: line.categoryId,
                      income: true,
                      onChanged: (String? id) =>
                          setState(() => line.categoryId = id),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: line.amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.donationAmountLabel,
                      ),
                      validator: (String? v) =>
                          parseAmount(v) == null ? l10n.accInvalidAmount : null,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (_lines.length > 1)
                    IconButton(
                      tooltip: l10n.actionRemove,
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _lines.remove(line)),
                    ),
                ],
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _lines.add(_Line())),
                icon: const Icon(Icons.add),
                label: Text(l10n.accAddLine),
              ),
            ),
            Text(
              gap == 0
                  ? l10n.accAllocationOk
                  : l10n.accAllocationGap(formatMoney(gap, _currency)),
              style: TextStyle(
                color: gap == 0
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notes,
              decoration: InputDecoration(labelText: l10n.accNotesLabel),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(l10n.accSaveFirstCount),
            ),
          ],
        ),
      ),
    );
  }
}
