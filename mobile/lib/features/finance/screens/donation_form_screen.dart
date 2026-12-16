import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Formulaire de saisie d'un don â€” enregistrement offline-first.
class DonationFormScreen extends ConsumerStatefulWidget {
  const DonationFormScreen({super.key});

  @override
  ConsumerState<DonationFormScreen> createState() => _DonationFormScreenState();
}

class _DonationFormScreenState extends ConsumerState<DonationFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  CurrencyCode _currency = CurrencyCode.usd;
  DonationType _type = DonationType.dime;
  bool _isAnonymous = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _typeLabel(AppLocalizations l10n, DonationType type) {
    switch (type) {
      case DonationType.dime:
        return l10n.donationTypeDime;
      case DonationType.offrande:
        return l10n.donationTypeOffrande;
      case DonationType.donProjet:
        return l10n.donationTypeProjet;
    }
  }

  String? _validateAmount(String? raw, AppLocalizations l10n) {
    final String normalized = (raw ?? '').replaceAll(',', '.').trim();
    final double? parsed = double.tryParse(normalized);
    if (parsed == null || parsed <= 0) {
      return l10n.donationAmountInvalid;
    }
    return null;
  }

  Future<void> _submit() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final double amount = double.parse(
      _amountController.text.replaceAll(',', '.').trim(),
    );
    setState(() => _isSaving = true);
    try {
      await ref.read(donationsProvider.notifier).createDonation(
            amount: amount,
            currency: _currency,
            type: _type,
            notes: _notesController.text,
            isAnonymous: _isAnonymous,
          );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.donationSavedOffline)),
      );
      Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.financeGenericError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.donationFormTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: <Widget>[
              Card(
                margin: EdgeInsets.zero,
                color: colors.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.cloud_off_outlined,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.offlineQueuedNotice,
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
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
                  border: const OutlineInputBorder(),
                ),
                validator: (String? value) => _validateAmount(value, l10n),
              ),
              const SizedBox(height: 20),
              Text(l10n.donationCurrencyLabel, style: textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<CurrencyCode>(
                segments: <ButtonSegment<CurrencyCode>>[
                  ButtonSegment<CurrencyCode>(
                    value: CurrencyCode.usd,
                    label: Text(l10n.currencyUsd),
                    icon: const Icon(Icons.attach_money),
                  ),
                  ButtonSegment<CurrencyCode>(
                    value: CurrencyCode.cdf,
                    label: Text(l10n.currencyCdf),
                    icon: const Icon(Icons.savings_outlined),
                  ),
                ],
                selected: <CurrencyCode>{_currency},
                onSelectionChanged: (Set<CurrencyCode> selection) {
                  setState(() => _currency = selection.first);
                },
              ),
              const SizedBox(height: 20),
              Text(l10n.donationTypeLabel, style: textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final DonationType type in DonationType.values)
                    ChoiceChip(
                      label: Text(_typeLabel(l10n, type)),
                      selected: _type == type,
                      onSelected: (bool selected) {
                        if (selected) {
                          setState(() => _type = type);
                        }
                      },
                    ),
                ],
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
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.donationNotesLabel,
                  hintText: l10n.donationNotesHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _isSaving ? l10n.donationSavingLabel : l10n.donationSubmitButton,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
