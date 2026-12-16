import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

String donationTypeLabel(AppLocalizations l10n, DonationType type) =>
    switch (type) {
      DonationType.dime => l10n.donationTypeDime,
      DonationType.offrande => l10n.donationTypeOffrande,
      DonationType.donProjet => l10n.donationTypeProjet,
    };

String donationStatusLabel(AppLocalizations l10n, DonationModel donation) {
  if (donation.isPendingSync) return l10n.donationStatusEnAttenteSync;
  return switch (donation.status) {
    DonationStatus.initie => l10n.donationStatusInitie,
    DonationStatus.confirme => l10n.donationStatusConfirme,
    DonationStatus.echoue => l10n.donationStatusEchoue,
    DonationStatus.annule => l10n.donationStatusAnnule,
  };
}

String paymentMethodLabel(AppLocalizations l10n, PaymentMethod method) =>
    switch (method) {
      PaymentMethod.especes => l10n.paymentMethodCash,
      PaymentMethod.mpesa => 'M-Pesa',
      PaymentMethod.orangeMoney => 'Orange Money',
      PaymentMethod.airtelMoney => 'Airtel Money',
    };

String directionLabel(AppLocalizations l10n, TransactionDirection direction) =>
    direction == TransactionDirection.entree
        ? l10n.treasuryDirectionIn
        : l10n.treasuryDirectionOut;
