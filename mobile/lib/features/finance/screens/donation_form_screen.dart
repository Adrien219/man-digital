import 'package:man_digital/core/widgets/form_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/finance/widgets/finance_labels.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

/// Saisie d'un don, ou correction de [donationId] par la trésorerie.
class DonationFormScreen extends ConsumerStatefulWidget {
  const DonationFormScreen({super.key, this.donationId});

  final String? donationId;

  @override
  ConsumerState<DonationFormScreen> createState() => _DonationFormScreenState();
}

class _DonationFormScreenState extends ConsumerState<DonationFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _donorController = TextEditingController();

  DonationModel? _existing;
  CurrencyCode _currency = CurrencyCode.usd;
  DonationType _type = DonationType.dime;
  PaymentMethod? _paymentMethod;
  String? _donorId;
  DateTime _date = DateTime.now();
  bool _dateChanged = false;
  bool _isAnonymous = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    _donorController.dispose();
    super.dispose();
  }

  void _load(DonationModel donation) {
    _existing = donation;
    _amountController.text = donation.amount.toStringAsFixed(2);
    _notesController.text = donation.notes ?? '';
    _donorId = donation.donorId;
    _donorController.text =
        donation.donorName ??
        (_donorId == null ? null : ref.read(memberNameProvider(_donorId!))) ??
        '';
    _currency = donation.currency;
    _type = donation.type;
    _paymentMethod = donation.paymentMethod;
    _date = donation.createdAt;
    _isAnonymous = donation.donorId == null && donation.donorName == null;
  }

  Future<void> _pickDonor() async {
    final MemberModel? member = await pickMember(context);
    if (member == null) return;
    setState(() {
      _donorController.text = member.fullName;
      _donorId = member.id;
    });
  }

  Future<void> _submit({required bool canChooseDonor}) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final DonationsNotifier notifier = ref.read(donationsProvider.notifier);
    final double amount = parseAmount(_amountController.text)!;
    final String? notes = emptyToNull(_notesController.text);
    final DonationModel? existing = _existing;
    try {
      if (existing != null) {
        await notifier.updateDonation(
          DonationModel(
            id: existing.id,
            donorId: _isAnonymous ? null : _donorId,
            donorName: _isAnonymous ? null : emptyToNull(_donorController.text),
            amount: amount,
            currency: _currency,
            type: _type,
            status: existing.status,
            receiptNumber: existing.receiptNumber,
            paymentMethod: _paymentMethod,
            notes: notes,
            createdAt: _date.toUtc(),
          ),
        );
      } else {
        await notifier.createDonation(
          amount: amount,
          currency: _currency,
          type: _type,
          isAnonymous: _isAnonymous,
          donorId: canChooseDonor ? _donorId : null,
          donorName: canChooseDonor ? emptyToNull(_donorController.text) : null,
          paymentMethod: _paymentMethod,
          notes: notes,
          createdAt: _dateChanged ? _date : null,
        );
      }
      if (!mounted) return;
      showMessage(context, l10n.donationSavedOffline);
      Navigator.of(context).maybePop();
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showMessage(
        context,
        error.message == 'donation_locked'
            ? l10n.donationLocked
            : l10n.financeGenericError,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final role = ref.watch(authProvider).user?.role;
    final bool canChooseDonor = canEditDonation(role);
    final String? id = widget.donationId;
    final String title = id == null
        ? l10n.donationFormTitle
        : l10n.donationEditTitle;

    if (!canCreateDonation(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(child: Text(l10n.homeNotConnected)),
      );
    }
    if (id != null && _existing == null) {
      final AsyncValue<List<DonationModel>> donations = ref.watch(
        donationsProvider,
      );
      final DonationModel? donation = donations.value
          ?.where((DonationModel d) => d.id == id)
          .firstOrNull;
      if (donation == null) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Center(
            child: donations.isLoading
                ? const GoldLoader()
                : Text(l10n.recordNotFound),
          ),
        );
      }
      _load(donation);
    }
    const SizedBox gap = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: <Widget>[
              FormColumns(
                children: <Widget>[
                  TextFormField(
                    controller: _amountController,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.donationAmountLabel,
                      hintText: l10n.donationAmountHint,
                      prefixIcon: const Icon(Icons.payments_outlined),
                    ),
                    validator: (String? value) => parseAmount(value) == null
                        ? l10n.donationAmountInvalid
                        : null,
                  ),
                  gap,
                  Text(l10n.donationCurrencyLabel, style: textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<CurrencyCode>(
                    segments: <ButtonSegment<CurrencyCode>>[
                      for (final CurrencyCode currency in CurrencyCode.values)
                        ButtonSegment<CurrencyCode>(
                          value: currency,
                          label: Text(currency.code),
                        ),
                    ],
                    selected: <CurrencyCode>{_currency},
                    onSelectionChanged: (Set<CurrencyCode> selection) =>
                        setState(() => _currency = selection.first),
                  ),
                  gap,
                  Text(l10n.donationTypeLabel, style: textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final DonationType type in DonationType.values)
                        ChoiceChip(
                          label: Text(donationTypeLabel(l10n, type)),
                          selected: _type == type,
                          onSelected: (_) => setState(() => _type = type),
                        ),
                    ],
                  ),
                  gap,
                  DropdownButtonFormField<PaymentMethod?>(
                    initialValue: _paymentMethod,
                    decoration: InputDecoration(
                      labelText: l10n.paymentMethodLabel,
                    ),
                    items: <DropdownMenuItem<PaymentMethod?>>[
                      DropdownMenuItem<PaymentMethod?>(
                        child: Text(l10n.notProvided),
                      ),
                      for (final PaymentMethod method in PaymentMethod.values)
                        DropdownMenuItem<PaymentMethod?>(
                          value: method,
                          child: Text(paymentMethodLabel(l10n, method)),
                        ),
                    ],
                    onChanged: (PaymentMethod? value) => _paymentMethod = value,
                  ),
                  gap,
                  DateField(
                    label: l10n.donationDateLabel,
                    value: _date,
                    clearable: false,
                    onChanged: (DateTime? value) => setState(() {
                      _date = value!;
                      _dateChanged = true;
                    }),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _isAnonymous,
                    onChanged: (bool value) =>
                        setState(() => _isAnonymous = value),
                    title: Text(l10n.donationAnonymousLabel),
                    subtitle: Text(l10n.donationAnonymousHelper),
                  ),
                  if (canChooseDonor && !_isAnonymous) ...<Widget>[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _donorController,
                      maxLength: 200,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: l10n.donationDonorLabel,
                        counterText: '',
                        helperText: _donorId == null
                            ? l10n.donationDonorHelper
                            : l10n.donationDonorLinked,
                        suffixIcon: canViewMemberDirectory(role)
                            ? IconButton(
                                tooltip: l10n.memberPickTooltip,
                                icon: const Icon(Icons.person_search_outlined),
                                onPressed: _pickDonor,
                              )
                            : null,
                      ),
                      // Un nom retapé ne désigne plus la fiche choisie.
                      onChanged: (_) {
                        if (_donorId != null) setState(() => _donorId = null);
                      },
                      validator: (String? value) =>
                          value!.trim().isEmpty && _donorId == null
                          ? l10n.donationDonorRequired
                          : null,
                    ),
                  ],
                  gap,
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.donationNotesLabel,
                      hintText: l10n.donationNotesHint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _isSaving
                    ? null
                    : () => _submit(canChooseDonor: canChooseDonor),
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  _isSaving
                      ? l10n.donationSavingLabel
                      : l10n.donationSubmitButton,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
