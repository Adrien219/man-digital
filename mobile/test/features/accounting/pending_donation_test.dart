import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';

void main() {
  test('un don à encaisser se lit avec sa caisse proposée', () {
    final PendingDonation donation = PendingDonation.fromJson(<String, dynamic>{
      'id': 'd1',
      'donor': 'Donateur Fictif',
      'type': 'dime',
      'amount': '25.00',
      'currency': 'USD',
      'payment_method': 'especes',
      'receipt_number': 'REC-2026-000001',
      'date': '2026-12-20',
      'suggested_account_id': 'c1',
      'suggested_account_name': 'Caisse espèces USD',
    });
    expect(donation.amount, 25);
    expect(donation.currency, CurrencyCode.usd);
    expect(donation.method, PaymentMethod.especes);
    expect(donation.type, DonationType.dime);
    expect(donation.accountName, 'Caisse espèces USD');

    final PendingDonation orphan = PendingDonation.fromJson(<String, dynamic>{
      'id': 'd2',
      'donor': 'Anonyme',
      'type': 'offrande',
      'amount': 5000,
      'currency': 'CDF',
      'payment_method': 'airtel_money',
      'date': '2026-12-21',
      'suggested_account_id': null,
      'suggested_account_name': null,
    });
    expect(orphan.method, PaymentMethod.airtelMoney);
    expect(orphan.accountId, isNull);
  });
}
