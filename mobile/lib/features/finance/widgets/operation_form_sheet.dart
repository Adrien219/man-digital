import 'package:man_digital/core/widgets/form_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/finance/widgets/finance_labels.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Ouvre le formulaire : création, correction de [entry] ou copie ([duplicate]).
Future<void> showOperationForm(
  BuildContext context, {
  FinancialTransactionModel? entry,
  bool duplicate = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _OperationFormSheet(entry: entry, duplicate: duplicate),
  );
}

class _OperationFormSheet extends ConsumerStatefulWidget {
  const _OperationFormSheet({this.entry, required this.duplicate});

  final FinancialTransactionModel? entry;
  final bool duplicate;

  @override
  ConsumerState<_OperationFormSheet> createState() =>
      _OperationFormSheetState();
}

class _OperationFormSheetState extends ConsumerState<_OperationFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _categoryController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _referenceController;
  late final TextEditingController _projectController;

  late TransactionDirection _direction;
  late CurrencyCode _currency;
  String? _sourceDonationId;
  String? _departmentId;
  late DateTime _date;
  bool _dateChanged = false;
  bool _isSaving = false;

  bool get _isEdit => widget.entry != null && !widget.duplicate;

  @override
  void initState() {
    super.initState();
    final FinancialTransactionModel? entry = widget.entry;
    _amountController = TextEditingController(
      text: entry?.amount.toStringAsFixed(2),
    );
    _categoryController = TextEditingController(text: entry?.category);
    _descriptionController = TextEditingController(text: entry?.description);
    _referenceController = TextEditingController(
      text: _isEdit ? entry?.reference : null,
    );
    _projectController = TextEditingController(text: entry?.projectLabel);
    _direction = entry?.direction ?? TransactionDirection.entree;
    _currency = entry?.currency ?? CurrencyCode.usd;
    _departmentId = entry?.departmentId;
    // Un don ne s'encaisse qu'une fois : la copie n'est pas rattachée.
    _sourceDonationId = _isEdit ? entry?.sourceDonationId : null;
    _date = _isEdit ? entry!.createdAt : DateTime.now();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _referenceController.dispose();
    _projectController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final FinancialTransactionsNotifier notifier = ref.read(
      transactionsProvider.notifier,
    );
    final double amount = parseAmount(_amountController.text)!;
    final String category = _categoryController.text.trim();
    final String description = _descriptionController.text.trim();
    final String? reference = emptyToNull(_referenceController.text);
    final String? project = emptyToNull(_projectController.text);
    try {
      if (_isEdit) {
        final FinancialTransactionModel entry = widget.entry!;
        await notifier.updateEntry(
          FinancialTransactionModel(
            id: entry.id,
            direction: _direction,
            category: category,
            amount: amount,
            currency: _currency,
            description: description,
            reference: reference,
            sourceDonationId: _sourceDonationId,
            departmentId: _departmentId,
            projectLabel: project,
            recordedByUserId: entry.recordedByUserId,
            createdAt: _date.toUtc(),
          ),
        );
      } else {
        await notifier.recordEntry(
          direction: _direction,
          category: category,
          amount: amount,
          currency: _currency,
          description: description,
          reference: reference,
          sourceDonationId: _sourceDonationId,
          departmentId: _departmentId,
          projectLabel: project,
          createdAt: _dateChanged ? _date : null,
        );
      }
      ref.invalidate(linkableDonationsProvider);
      if (!mounted) return;
      showMessage(context, l10n.treasurySavedOffline);
      Navigator.of(context).pop();
    } on StateError {
      if (!mounted) return;
      setState(() => _isSaving = false);
      await confirmError(l10n.financeGenericError);
    }
  }

  /// Une notification resterait cachée derrière le formulaire.
  Future<void> confirmError(String message) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.actionClose),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<DonationModel> donations = <DonationModel>[
      ...ref.watch(linkableDonationsProvider).value ?? const <DonationModel>[],
      // En correction, le don déjà rattaché doit rester proposé.
      for (final DonationModel donation
          in ref.watch(donationsProvider).value ?? const <DonationModel>[])
        if (_isEdit && donation.id == widget.entry!.sourceDonationId) donation,
    ];
    final bool donationKnown = donations.any(
      (DonationModel d) => d.id == _sourceDonationId,
    );
    final List<DepartmentModel> departments =
        ref.watch(departmentsProvider).value ?? const <DepartmentModel>[];
    final bool departmentKnown = departments.any(
      (DepartmentModel d) => d.id == _departmentId,
    );
    final Set<String> categories = <String>{
      for (final FinancialTransactionModel item
          in ref.watch(transactionsProvider).value ??
              const <FinancialTransactionModel>[])
        item.category,
    };
    const SizedBox gap = SizedBox(height: 12);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                _isEdit ? l10n.treasuryEditTitle : l10n.treasuryFormTitle,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<TransactionDirection>(
                segments: <ButtonSegment<TransactionDirection>>[
                  ButtonSegment<TransactionDirection>(
                    value: TransactionDirection.entree,
                    label: Text(l10n.treasuryDirectionIn),
                    icon: const Icon(Icons.south_west),
                  ),
                  ButtonSegment<TransactionDirection>(
                    value: TransactionDirection.sortie,
                    label: Text(l10n.treasuryDirectionOut),
                    icon: const Icon(Icons.north_east),
                  ),
                ],
                selected: <TransactionDirection>{_direction},
                onSelectionChanged: (Set<TransactionDirection> value) =>
                    setState(() {
                      _direction = value.first;
                      if (_direction == TransactionDirection.sortie) {
                        _sourceDonationId = null;
                      }
                    }),
              ),
              gap,
              FormColumns(
                children: <Widget>[
                  TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.donationAmountLabel,
                    ),
                    validator: (String? value) => parseAmount(value) == null
                        ? l10n.donationAmountInvalid
                        : null,
                  ),
                  gap,
                  SegmentedButton<CurrencyCode>(
                    segments: <ButtonSegment<CurrencyCode>>[
                      ButtonSegment<CurrencyCode>(
                        value: CurrencyCode.usd,
                        label: Text(l10n.currencyUsd),
                      ),
                      ButtonSegment<CurrencyCode>(
                        value: CurrencyCode.cdf,
                        label: Text(l10n.currencyCdf),
                      ),
                    ],
                    selected: <CurrencyCode>{_currency},
                    onSelectionChanged: (Set<CurrencyCode> value) =>
                        setState(() => _currency = value.first),
                  ),
                  gap,
                  DateField(
                    label: l10n.operationDateLabel,
                    value: _date,
                    clearable: false,
                    onChanged: (DateTime? value) => setState(() {
                      _date = value!;
                      _dateChanged = true;
                    }),
                  ),
                  gap,
                  TextFormField(
                    controller: _categoryController,
                    maxLength: 100,
                    decoration: InputDecoration(
                      labelText: l10n.treasuryCategoryLabel,
                      counterText: '',
                      suffixIcon: categories.isEmpty
                          ? null
                          : PopupMenuButton<String>(
                              icon: const Icon(Icons.arrow_drop_down),
                              onSelected: (String value) =>
                                  _categoryController.text = value,
                              itemBuilder: (_) => <PopupMenuEntry<String>>[
                                for (final String category in categories)
                                  PopupMenuItem<String>(
                                    value: category,
                                    child: Text(category),
                                  ),
                              ],
                            ),
                    ),
                    validator: (String? value) => value!.trim().isEmpty
                        ? l10n.treasuryCategoryRequired
                        : null,
                  ),
                  gap,
                  TextFormField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      labelText: l10n.treasuryDescriptionLabel,
                    ),
                    validator: (String? value) => value!.trim().isEmpty
                        ? l10n.treasuryDescriptionRequired
                        : null,
                  ),
                  gap,
                  TextFormField(
                    controller: _referenceController,
                    maxLength: 100,
                    decoration: InputDecoration(
                      labelText: l10n.treasuryReferenceLabel,
                      counterText: '',
                    ),
                  ),
                  gap,
                  DropdownButtonFormField<String?>(
                    key: ValueKey<String>('departement-$departmentKnown'),
                    initialValue: departmentKnown ? _departmentId : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.operationDepartmentLabel,
                    ),
                    items: <DropdownMenuItem<String?>>[
                      DropdownMenuItem<String?>(child: Text(l10n.optionNone)),
                      for (final DepartmentModel department in departments)
                        DropdownMenuItem<String?>(
                          value: department.id,
                          child: Text(department.name),
                        ),
                    ],
                    onChanged: (String? value) => _departmentId = value,
                  ),
                  gap,
                  TextFormField(
                    controller: _projectController,
                    maxLength: 150,
                    decoration: InputDecoration(
                      labelText: l10n.operationProjectLabel,
                      counterText: '',
                    ),
                  ),
                  if (_direction == TransactionDirection.entree) ...<Widget>[
                    gap,
                    DropdownButtonFormField<String?>(
                      key: ValueKey<String>('don-$donationKnown'),
                      initialValue: donationKnown ? _sourceDonationId : null,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.treasuryLinkDonationLabel,
                        helperText: donations.isEmpty
                            ? l10n.treasuryNoConfirmedDonations
                            : null,
                      ),
                      items: <DropdownMenuItem<String?>>[
                        DropdownMenuItem<String?>(child: Text(l10n.optionNone)),
                        for (final DonationModel donation in donations)
                          DropdownMenuItem<String?>(
                            value: donation.id,
                            child: Text(
                              '${formatDate(donation.createdAt)} · '
                              '${donationTypeLabel(l10n, donation.type)} · '
                              '${donation.formattedAmount}',
                            ),
                          ),
                      ],
                      onChanged: (String? value) => _sourceDonationId = value,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                icon: const Icon(Icons.save_outlined),
                label: Text(l10n.treasurySaveButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
