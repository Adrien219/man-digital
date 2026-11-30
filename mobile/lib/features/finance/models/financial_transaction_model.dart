import 'package:man_digital/features/finance/models/donation_model.dart';

/// Sens comptable d'une opération de trésorerie.
enum TransactionDirection {
  entree('entree'),
  sortie('sortie');

  const TransactionDirection(this.code);

  final String code;

  static TransactionDirection fromCode(String? raw) {
    final String normalized = (raw ?? '').trim().toLowerCase();
    for (final TransactionDirection direction in TransactionDirection.values) {
      if (direction.code == normalized) {
        return direction;
      }
    }
    return TransactionDirection.entree;
  }
}

/// Opération de caisse ou de banque (entrée / sortie) — modèle partagé entre
/// Drift, Riverpod et l'API `/api/v1/finance/transactions`.
class FinancialTransactionModel {
  const FinancialTransactionModel({
    required this.id,
    required this.direction,
    required this.category,
    required this.amount,
    required this.currency,
    required this.description,
    required this.recordedByUserId,
    required this.createdAt,
    this.reference,
    this.deletedAt,
    this.isSynced = false,
  });

  final String id;
  final TransactionDirection direction;
  final String category;
  final double amount;
  final CurrencyCode currency;
  final String description;

  /// Référence de pièce comptable (bordereau, reçu, facture).
  final String? reference;

  /// Utilisateur ayant saisi l'opération.
  final String recordedByUserId;

  final DateTime createdAt;

  /// Suppression **logique** uniquement (`deleted_at`).
  final DateTime? deletedAt;

  final bool isSynced;

  bool get isDeleted => deletedAt != null;

  bool get isEntry => direction == TransactionDirection.entree;

  double get signedAmount => isEntry ? amount : -amount;

  String get formattedAmount => '${amount.toStringAsFixed(2)} ${currency.code}';

  FinancialTransactionModel copyWith({
    String? id,
    TransactionDirection? direction,
    String? category,
    double? amount,
    CurrencyCode? currency,
    String? description,
    String? reference,
    String? recordedByUserId,
    DateTime? createdAt,
    DateTime? deletedAt,
    bool? isSynced,
    bool clearReference = false,
    bool clearDeletedAt = false,
  }) {
    return FinancialTransactionModel(
      id: id ?? this.id,
      direction: direction ?? this.direction,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      reference: clearReference ? null : (reference ?? this.reference),
      recordedByUserId: recordedByUserId ?? this.recordedByUserId,
      createdAt: createdAt ?? this.createdAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'direction': direction.code,
        'category': category,
        'amount': amount,
        'currency': currency.code,
        'description': description,
        'reference': reference,
        'recorded_by_user_id': recordedByUserId,
        'created_at': createdAt.toUtc().toIso8601String(),
        'deleted_at': deletedAt?.toUtc().toIso8601String(),
        'is_synced': isSynced,
      };

  factory FinancialTransactionModel.fromJson(Map<String, dynamic> json) {
    return FinancialTransactionModel(
      id: (json['id'] ?? '').toString(),
      direction: TransactionDirection.fromCode(json['direction']?.toString()),
      category: (json['category'] ?? '').toString(),
      amount: _readAmount(json['amount']),
      currency: CurrencyCode.fromCode(json['currency']?.toString()),
      description: (json['description'] ?? '').toString(),
      reference: json['reference']?.toString(),
      recordedByUserId: (json['recorded_by_user_id'] ?? '').toString(),
      createdAt: _readDate(json['created_at']) ?? DateTime.now(),
      deletedAt: _readDate(json['deleted_at']),
      isSynced: json['is_synced'] as bool? ?? false,
    );
  }
}

double _readAmount(Object? raw) {
  if (raw is num) {
    return raw.toDouble();
  }
  if (raw is String) {
    return double.tryParse(raw.replaceAll(',', '.').trim()) ?? 0;
  }
  return 0;
}

DateTime? _readDate(Object? raw) {
  if (raw == null) {
    return null;
  }
  return DateTime.tryParse(raw.toString());
}
