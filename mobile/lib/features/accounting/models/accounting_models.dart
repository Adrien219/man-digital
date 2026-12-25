import 'package:man_digital/features/finance/models/donation_model.dart';

/// Montants envoyés par le serveur en texte (« 12.50 ») ou en nombre.
double parseMoney(Object? raw) => switch (raw) {
  num value => value.toDouble(),
  String value => double.tryParse(value) ?? 0,
  _ => 0,
};

DateTime? parseDate(Object? raw) =>
    raw is String ? DateTime.tryParse(raw) : null;

/// Date au format attendu par le serveur (AAAA-MM-JJ).
String isoDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

enum CashAccountKind {
  especes,
  mpesa,
  orangeMoney('orange_money'),
  airtelMoney('airtel_money'),
  banque;

  const CashAccountKind([this._code]);

  final String? _code;
  String get code => _code ?? name;

  bool get isMobileMoney =>
      this == mpesa || this == orangeMoney || this == airtelMoney;

  static CashAccountKind fromCode(String? raw) => CashAccountKind.values
      .firstWhere((k) => k.code == raw, orElse: () => CashAccountKind.especes);
}

class CashAccount {
  const CashAccount({
    required this.id,
    required this.name,
    required this.kind,
    required this.currency,
    required this.balance,
    required this.isActive,
  });

  factory CashAccount.fromJson(Map<String, dynamic> json) => CashAccount(
    id: json['id'] as String,
    name: json['name'] as String,
    kind: CashAccountKind.fromCode(json['kind'] as String?),
    currency: CurrencyCode.fromCode(json['currency'] as String?),
    balance: parseMoney(json['balance']),
    isActive: json['is_active'] as bool? ?? true,
  );

  final String id;
  final String name;
  final CashAccountKind kind;
  final CurrencyCode currency;
  final double balance;
  final bool isActive;
}

class AccountingCategory {
  const AccountingCategory({
    required this.id,
    required this.code,
    required this.label,
    required this.isIncome,
    required this.isSystem,
  });

  factory AccountingCategory.fromJson(Map<String, dynamic> json) =>
      AccountingCategory(
        id: json['id'] as String,
        code: json['code'] as String,
        label: json['label'] as String,
        isIncome: json['direction'] == 'entree',
        isSystem: json['is_system'] as bool? ?? false,
      );

  final String id;
  final String code;
  final String label;
  final bool isIncome;

  /// Réservée aux écritures automatiques (transferts, frais) : jamais proposée.
  final bool isSystem;
}

/// Coupures acceptées sur le bordereau (identiques au serveur).
const Map<CurrencyCode, List<int>> denominationsByCurrency =
    <CurrencyCode, List<int>>{
      CurrencyCode.usd: <int>[100, 50, 20, 10, 5, 2, 1],
      CurrencyCode.cdf: <int>[20000, 10000, 5000, 1000, 500, 200, 100, 50],
    };

/// Total du billetage : somme des coupures × nombre de billets.
double countTotal(Map<int, int> denominations) => denominations.entries.fold(
  0,
  (double sum, MapEntry<int, int> e) => sum + e.key * e.value,
);

/// Écart entre la ventilation par rubrique et le billetage, arrondi au centime.
double allocationGap(Map<int, int> denominations, Iterable<double> lines) {
  final double allocated = lines.fold(0, (double sum, double v) => sum + v);
  return ((countTotal(denominations) - allocated) * 100).roundToDouble() / 100;
}

enum CountSheetStatus {
  enAttente('en_attente_second_comptage'),
  concordant('concordant'),
  ecart('ecart'),
  comptabilise('comptabilise');

  const CountSheetStatus(this.code);

  final String code;

  static CountSheetStatus fromCode(String? raw) =>
      CountSheetStatus.values.firstWhere(
        (s) => s.code == raw,
        orElse: () => CountSheetStatus.enAttente,
      );
}

class CountSheet {
  const CountSheet({
    required this.id,
    required this.serviceDate,
    required this.serviceLabel,
    required this.currency,
    required this.cashAccountId,
    required this.firstCounterUserId,
    required this.firstCountTotal,
    required this.secondCounterUserId,
    required this.secondCountTotal,
    required this.discrepancy,
    required this.status,
    required this.discrepancyComment,
    required this.lines,
  });

  factory CountSheet.fromJson(Map<String, dynamic> json) => CountSheet(
    id: json['id'] as String,
    serviceDate: parseDate(json['service_date']) ?? DateTime.now(),
    serviceLabel: json['service_label'] as String,
    currency: CurrencyCode.fromCode(json['currency'] as String?),
    cashAccountId: json['cash_account_id'] as String,
    firstCounterUserId: json['first_counter_user_id'] as String,
    firstCountTotal: json['first_count_total'] == null
        ? null
        : parseMoney(json['first_count_total']),
    secondCounterUserId: json['second_counter_user_id'] as String?,
    secondCountTotal: json['second_count_total'] == null
        ? null
        : parseMoney(json['second_count_total']),
    discrepancy: json['discrepancy'] == null
        ? null
        : parseMoney(json['discrepancy']),
    status: CountSheetStatus.fromCode(json['status'] as String?),
    discrepancyComment: json['discrepancy_comment'] as String?,
    lines: <(String, double)>[
      for (final Object? line in json['lines'] as List<Object?>? ?? <Object?>[])
        if (line is Map)
          (line['category_id'] as String, parseMoney(line['amount'])),
    ],
  );

  final String id;
  final DateTime serviceDate;
  final String serviceLabel;
  final CurrencyCode currency;
  final String cashAccountId;
  final String firstCounterUserId;

  /// Masqué (null) pour les autres utilisateurs tant que le second comptage manque.
  final double? firstCountTotal;
  final String? secondCounterUserId;
  final double? secondCountTotal;
  final double? discrepancy;
  final CountSheetStatus status;
  final String? discrepancyComment;
  final List<(String categoryId, double amount)> lines;
}

enum ExpenseStatus {
  soumise,
  approuvee,
  rejetee,
  payee,
  annulee;

  static ExpenseStatus fromCode(String? raw) => ExpenseStatus.values.firstWhere(
    (s) => s.name == raw,
    orElse: () => ExpenseStatus.soumise,
  );
}

class ExpenseRequest {
  const ExpenseRequest({
    required this.id,
    required this.requestedByUserId,
    required this.categoryId,
    required this.amount,
    required this.currency,
    required this.description,
    required this.status,
    required this.decisionComment,
    required this.createdAt,
  });

  factory ExpenseRequest.fromJson(Map<String, dynamic> json) => ExpenseRequest(
    id: json['id'] as String,
    requestedByUserId: json['requested_by_user_id'] as String,
    categoryId: json['category_id'] as String,
    amount: parseMoney(json['amount']),
    currency: CurrencyCode.fromCode(json['currency'] as String?),
    description: json['description'] as String,
    status: ExpenseStatus.fromCode(json['status'] as String?),
    decisionComment: json['decision_comment'] as String?,
    createdAt: parseDate(json['created_at']) ?? DateTime.now(),
  );

  final String id;
  final String requestedByUserId;
  final String categoryId;
  final double amount;
  final CurrencyCode currency;
  final String description;
  final ExpenseStatus status;
  final String? decisionComment;
  final DateTime createdAt;
}

/// Ligne de relevé d'opérateur, saisie ou collée depuis un tableur.
class StatementLine {
  const StatementLine({
    required this.externalRef,
    required this.date,
    required this.amount,
    this.fee = 0,
  });

  final String externalRef;
  final DateTime date;
  final double amount;
  final double fee;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'external_ref': externalRef,
    'date': isoDay(date),
    'amount': amount.toStringAsFixed(2),
    'fee': fee.toStringAsFixed(2),
  };
}

/// Résultat de lecture d'un relevé collé : les lignes valides et les numéros
/// des lignes ignorées (1 = première ligne du texte).
class ParsedStatement {
  const ParsedStatement(this.lines, this.rejectedLineNumbers);

  final List<StatementLine> lines;
  final List<int> rejectedLineNumbers;
}

/// Lit un relevé collé : « référence;date;montant;frais » par ligne
/// (séparateur `;`, `,` ou tabulation ; date JJ/MM/AAAA ou AAAA-MM-JJ ;
/// virgule décimale acceptée avec `;` ou la tabulation). L'en-tête est ignoré.
ParsedStatement parseStatementText(String text) {
  final List<StatementLine> lines = <StatementLine>[];
  final List<int> rejected = <int>[];
  final List<String> rows = text.split(RegExp(r'\r?\n'));
  for (int index = 0; index < rows.length; index++) {
    final String row = rows[index].trim();
    if (row.isEmpty) continue;
    final String separator = row.contains('\t')
        ? '\t'
        : (row.contains(';') ? ';' : ',');
    final List<String> cells = row
        .split(separator)
        .map((String c) => c.trim())
        .toList();
    final DateTime? date = cells.length >= 3 ? _parseDay(cells[1]) : null;
    final double? amount = cells.length >= 3 ? _parseNumber(cells[2]) : null;
    final double fee = cells.length >= 4 ? (_parseNumber(cells[3]) ?? 0) : 0;
    if (cells.first.isEmpty || date == null || amount == null || amount <= 0) {
      // Une première ligne illisible est un en-tête, pas une erreur.
      if (lines.isNotEmpty || rejected.isNotEmpty || index > 0) {
        rejected.add(index + 1);
      }
      continue;
    }
    lines.add(
      StatementLine(
        externalRef: cells.first,
        date: date,
        amount: amount,
        fee: fee,
      ),
    );
  }
  return ParsedStatement(lines, rejected);
}

DateTime? _parseDay(String raw) {
  final RegExpMatch? french = RegExp(
    r'^(\d{1,2})/(\d{1,2})/(\d{4})$',
  ).firstMatch(raw);
  if (french != null) {
    final int day = int.parse(french.group(1)!);
    final int month = int.parse(french.group(2)!);
    final int year = int.parse(french.group(3)!);
    final DateTime date = DateTime(year, month, day);
    return date.month == month && date.day == day ? date : null;
  }
  final DateTime? iso = DateTime.tryParse(raw);
  return iso == null ? null : DateTime(iso.year, iso.month, iso.day);
}

double? _parseNumber(String raw) =>
    double.tryParse(raw.replaceAll(' ', '').replaceAll(',', '.'));

/// Don confirmé qui n'est encore dans aucune caisse.
class PendingDonation {
  const PendingDonation({
    required this.id,
    required this.donor,
    required this.type,
    required this.amount,
    required this.currency,
    required this.method,
    required this.date,
    this.accountId,
    this.accountName,
  });

  factory PendingDonation.fromJson(Map<String, dynamic> json) =>
      PendingDonation(
        id: '${json['id']}',
        donor: '${json['donor'] ?? ''}',
        type: DonationType.fromCode(json['type'] as String?),
        amount: parseMoney(json['amount']),
        currency: CurrencyCode.fromCode(json['currency'] as String?),
        method:
            PaymentMethod.fromCode(json['payment_method'] as String?) ??
            PaymentMethod.especes,
        date: parseDate(json['date']) ?? DateTime.now(),
        accountId: json['suggested_account_id'] as String?,
        accountName: json['suggested_account_name'] as String?,
      );

  final String id;
  final String donor;
  final DonationType type;
  final double amount;
  final CurrencyCode currency;
  final PaymentMethod method;
  final DateTime date;

  /// Caisse proposée (même moyen de paiement, même devise), `null` s'il n'y en a pas.
  final String? accountId;
  final String? accountName;
}
