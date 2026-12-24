import 'package:intl/intl.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';

String formatDate(DateTime value) =>
    DateFormat('dd/MM/yyyy').format(value.toLocal());

String formatDateTime(DateTime value) =>
    DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());

String formatMoney(double amount, CurrencyCode currency) =>
    '${amount.toStringAsFixed(2)} ${currency.code}';

/// Montant saisi avec une virgule ou un point, `null` s'il est invalide.
double? parseAmount(String? raw) {
  final double? amount =
      double.tryParse((raw ?? '').replaceAll(',', '.').replaceAll(' ', ''));
  return amount != null && amount.isFinite && amount >= 0.01 ? amount : null;
}

/// Numéro au format attendu par le serveur : +243 suivi de 9 chiffres.
/// Accepte aussi `0812345678`, `243812345678`, `+2430812345678` et les espaces.
String? normalizePhone(String raw) {
  final String digits = raw.replaceAll(RegExp(r'\D'), '');
  final String local = switch (digits) {
    _ when digits.startsWith('243') && digits.length == 12 =>
      digits.substring(3),
    _ when digits.startsWith('2430') && digits.length == 13 =>
      digits.substring(4),
    _ when digits.startsWith('0') && digits.length == 10 => digits.substring(1),
    _ => digits,
  };
  return local.length == 9 && !local.startsWith('0') ? '+243$local' : null;
}

bool isValidEmail(String value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);

String? emptyToNull(String value) {
  final String trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
