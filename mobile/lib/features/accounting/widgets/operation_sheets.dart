import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/providers/accounting_repository.dart';
import 'package:man_digital/features/accounting/widgets/accounting_widgets.dart';
import 'package:man_digital/l10n/app_localizations.dart';

Future<void> _sheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(child: child),
      ),
    );

/// Recette ou dépense directe, dans une caisse et une rubrique fixe.
Future<void> showOperationSheet(BuildContext context) =>
    _sheet(context, const _OperationForm());

/// Transfert entre caisses ; change USD/CDF si les devises diffèrent.
Future<void> showTransferSheet(BuildContext context) =>
    _sheet(context, const _TransferForm());

class _OperationForm extends ConsumerStatefulWidget {
  const _OperationForm();

  @override
  ConsumerState<_OperationForm> createState() => _OperationFormState();
}

class _OperationFormState extends ConsumerState<_OperationForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _reference = TextEditingController();
  bool _income = true;
  String? _categoryId;
  CashAccount? _account;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    setState(() => _saving = true);
    try {
      final SubmitOutcome outcome = await ref
          .read(accountingRepositoryProvider)
          .submit('/operations', <String, dynamic>{
            'id': newUuid(),
            'direction': _income ? 'entree' : 'sortie',
            'category_id': _categoryId,
            'cash_account_id': _account!.id,
            'amount': parseAmount(_amount.text)!.toStringAsFixed(2),
            'description': _description.text.trim(),
            'reference': emptyToNull(_reference.text),
            'operation_date': isoDay(_date),
          }, label: l10n.accOutboxOperationLabel(_description.text.trim()));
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
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.accNewOperation,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: <ButtonSegment<bool>>[
              ButtonSegment<bool>(
                value: true,
                label: Text(l10n.treasuryEntries),
              ),
              ButtonSegment<bool>(
                value: false,
                label: Text(l10n.treasuryExits),
              ),
            ],
            selected: <bool>{_income},
            onSelectionChanged: (Set<bool> v) => setState(() {
              _income = v.first;
              _categoryId = null;
            }),
          ),
          const SizedBox(height: 8),
          CategoryDropdown(
            value: _categoryId,
            income: _income,
            onChanged: (String? id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 8),
          AccountDropdown(
            value: _account?.id,
            onChanged: (CashAccount? a) => setState(() => _account = a),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.donationAmountLabel,
              suffixText: _account?.currency.code,
            ),
            validator: (String? v) =>
                parseAmount(v) == null ? l10n.accInvalidAmount : null,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _description,
            decoration: InputDecoration(
              labelText: l10n.treasuryDescriptionLabel,
            ),
            validator: (String? v) =>
                (v ?? '').trim().isEmpty ? l10n.accRequiredField : null,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _reference,
            decoration: InputDecoration(
              labelText: l10n.operationReferenceLabel,
            ),
          ),
          const SizedBox(height: 8),
          DateField(
            label: l10n.accOperationDate,
            value: _date,
            clearable: false,
            onChanged: (DateTime? d) => setState(() => _date = d ?? _date),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.actionSave),
          ),
        ],
      ),
    );
  }
}

class _TransferForm extends ConsumerStatefulWidget {
  const _TransferForm();

  @override
  ConsumerState<_TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends ConsumerState<_TransferForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _rate = TextEditingController();
  final TextEditingController _description = TextEditingController();
  CashAccount? _from;
  CashAccount? _to;
  DateTime _date = DateTime.now();
  bool _saving = false;

  bool get _isExchange =>
      _from != null && _to != null && _from!.currency != _to!.currency;

  @override
  void dispose() {
    _amount.dispose();
    _rate.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final double? rate = parseAmount(_rate.text);
      await ref
          .read(accountingRepositoryProvider)
          .post('/transferts', <String, dynamic>{
            'from_account_id': _from!.id,
            'to_account_id': _to!.id,
            'amount': parseAmount(_amount.text)!.toStringAsFixed(2),
            'description': _description.text.trim(),
            'operation_date': isoDay(_date),
            if (_isExchange && rate != null)
              'exchange_rate': rate.toStringAsFixed(4),
          });
      refreshAccounting(ref);
      if (!mounted) return;
      showSubmitOutcome(context, SubmitOutcome.sent);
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
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.accTransferTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(l10n.accTransferHint),
          const SizedBox(height: 12),
          AccountDropdown(
            label: l10n.accTransferFrom,
            value: _from?.id,
            onChanged: (CashAccount? a) => setState(() => _from = a),
          ),
          const SizedBox(height: 8),
          AccountDropdown(
            label: l10n.accTransferTo,
            value: _to?.id,
            onChanged: (CashAccount? a) => setState(() => _to = a),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.donationAmountLabel,
              suffixText: _from?.currency.code,
            ),
            validator: (String? v) =>
                parseAmount(v) == null ? l10n.accInvalidAmount : null,
          ),
          if (_isExchange) ...<Widget>[
            const SizedBox(height: 8),
            TextFormField(
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.accRateLabel,
                helperText: l10n.accRateOptionalHint,
              ),
            ),
          ],
          const SizedBox(height: 8),
          TextFormField(
            controller: _description,
            decoration: InputDecoration(
              labelText: l10n.treasuryDescriptionLabel,
            ),
            validator: (String? v) =>
                (v ?? '').trim().isEmpty ? l10n.accRequiredField : null,
          ),
          const SizedBox(height: 8),
          DateField(
            label: l10n.accOperationDate,
            value: _date,
            clearable: false,
            onChanged: (DateTime? d) => setState(() => _date = d ?? _date),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.actionSave),
          ),
        ],
      ),
    );
  }
}
