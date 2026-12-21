import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/providers/accounting_repository.dart';
import 'package:man_digital/features/accounting/widgets/accounting_widgets.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Demandes de dépense : soumission, approbation du pasteur, paiement.
class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserRole? role = ref.watch(authProvider).user?.role;
    if (!canRequestExpense(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accExpensesTitle)),
        body: const AccessDeniedView(),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accExpensesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _sheet(context, const _ExpenseForm()),
        icon: const Icon(Icons.add),
        label: Text(l10n.accNewExpense),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(expensesProvider),
        child: ref
            .watch(expensesProvider)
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
              data: (List<ExpenseRequest> items) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: <Widget>[
                  Text(l10n.accExpensesHint),
                  const SizedBox(height: 8),
                  if (items.isEmpty) Text(l10n.accEmptyList),
                  for (final ExpenseRequest expense in items)
                    Card(
                      child: ListTile(
                        title: Text(expense.description),
                        subtitle: Text(
                          '${categoryLabel(ref, expense.categoryId)} · '
                          '${expenseStatusLabel(l10n, expense.status)}',
                        ),
                        trailing: Text(
                          formatMoney(expense.amount, expense.currency),
                        ),
                        onTap: () =>
                            _sheet(context, _ExpenseDetail(expense: expense)),
                      ),
                    ),
                ],
              ),
            ),
      ),
    );
  }
}

class _ExpenseForm extends ConsumerStatefulWidget {
  const _ExpenseForm();

  @override
  ConsumerState<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<_ExpenseForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _description = TextEditingController();
  CurrencyCode _currency = CurrencyCode.usd;
  String? _categoryId;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    setState(() => _saving = true);
    try {
      final SubmitOutcome outcome = await ref
          .read(accountingRepositoryProvider)
          .submit('/depenses', <String, dynamic>{
            'id': newUuid(),
            'category_id': _categoryId,
            'amount': parseAmount(_amount.text)!.toStringAsFixed(2),
            'currency': _currency.code,
            'description': _description.text.trim(),
          }, label: l10n.accOutboxExpenseLabel(_description.text.trim()));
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
            l10n.accNewExpense,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          CategoryDropdown(
            value: _categoryId,
            income: false,
            onChanged: (String? id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 8),
          SegmentedButton<CurrencyCode>(
            segments: <ButtonSegment<CurrencyCode>>[
              for (final CurrencyCode c in CurrencyCode.values)
                ButtonSegment<CurrencyCode>(value: c, label: Text(c.code)),
            ],
            selected: <CurrencyCode>{_currency},
            onSelectionChanged: (Set<CurrencyCode> v) =>
                setState(() => _currency = v.first),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l10n.donationAmountLabel),
            validator: (String? v) =>
                parseAmount(v) == null ? l10n.accInvalidAmount : null,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _description,
            maxLines: 3,
            decoration: InputDecoration(labelText: l10n.accExpenseReason),
            validator: (String? v) =>
                (v ?? '').trim().length < 3 ? l10n.accRequiredField : null,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.accSubmitExpense),
          ),
        ],
      ),
    );
  }
}

class _ExpenseDetail extends ConsumerStatefulWidget {
  const _ExpenseDetail({required this.expense});

  final ExpenseRequest expense;

  @override
  ConsumerState<_ExpenseDetail> createState() => _ExpenseDetailState();
}

class _ExpenseDetailState extends ConsumerState<_ExpenseDetail> {
  final TextEditingController _comment = TextEditingController();
  CashAccount? _account;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _run(String action, Map<String, dynamic> body) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(accountingRepositoryProvider)
          .post('/depenses/${widget.expense.id}/$action', body);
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
    final ExpenseRequest expense = widget.expense;
    final UserModel? user = ref.watch(authProvider).user;
    final bool mine = user?.id == expense.requestedByUserId;
    // Le trésorier voit aussi les boutons : le serveur applique le seuil configuré.
    final bool canDecide =
        !mine &&
        expense.status == ExpenseStatus.soumise &&
        (canApproveExpense(user?.role) || canWriteAccounting(user?.role));
    final bool canPay =
        expense.status == ExpenseStatus.approuvee &&
        canWriteAccounting(user?.role);
    final bool canCancel =
        (mine || canWriteAccounting(user?.role)) &&
        (expense.status == ExpenseStatus.soumise ||
            expense.status == ExpenseStatus.approuvee);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          expense.description,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        InfoRow(
          label: l10n.accCategoryLabel,
          value: categoryLabel(ref, expense.categoryId),
        ),
        InfoRow(
          label: l10n.donationAmountLabel,
          value: formatMoney(expense.amount, expense.currency),
        ),
        InfoRow(
          label: l10n.accStatusLabel,
          value: expenseStatusLabel(l10n, expense.status),
        ),
        InfoRow(
          label: l10n.accRequestedOn,
          value: formatDate(expense.createdAt),
        ),
        if (expense.decisionComment != null)
          InfoRow(
            label: l10n.accDecisionComment,
            value: expense.decisionComment!,
          ),
        if (canDecide) ...<Widget>[
          const Divider(height: 32),
          TextField(
            controller: _comment,
            decoration: InputDecoration(labelText: l10n.accDecisionComment),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run('decision', <String, dynamic>{
                          'approve': false,
                          'comment': emptyToNull(_comment.text),
                        }),
                  child: Text(l10n.accReject),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run('decision', <String, dynamic>{
                          'approve': true,
                          'comment': emptyToNull(_comment.text),
                        }),
                  child: Text(l10n.accApprove),
                ),
              ),
            ],
          ),
        ],
        if (canPay) ...<Widget>[
          const Divider(height: 32),
          AccountDropdown(
            currency: expense.currency,
            value: _account?.id,
            onChanged: (CashAccount? a) => setState(() => _account = a),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy || _account == null
                ? null
                : () => _run('payer', <String, dynamic>{
                    'cash_account_id': _account!.id,
                    'operation_date': isoDay(DateTime.now()),
                  }),
            child: Text(l10n.accPay),
          ),
        ],
        if (canCancel)
          TextButton(
            onPressed: _busy
                ? null
                : () => _run('annuler', <String, dynamic>{}),
            child: Text(l10n.accCancelExpense),
          ),
        const Divider(height: 32),
        AttachmentsSection(
          targetType: 'depense',
          targetId: expense.id,
          canAdd: mine || canWriteAccounting(user?.role),
        ),
      ],
    );
  }
}
