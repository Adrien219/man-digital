import 'package:man_digital/features/finance/models/donation_model.dart';

/// Sens comptable d'une op��ration de tr��sorerie.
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

/// Op��ration de caisse ou de banque (entr��e / sortie).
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
    this.sourceDonationId,
    this.departmentId,
    this.projectLabel,
    this.deletedAt,
    this.isSynced = false,
  });

  final String id;
  final TransactionDirection direction;
  final String category;
  final double amount;
  final CurrencyCode currency;
  final String description;

  /// R��f��rence de pi��ce comptable (bordereau, re��u, facture).
  final String? reference;

  /// Rattachement optionnel a un don confirme (anti double comptage).
  final String? sourceDonationId;
  final String? departmentId;
  final String? projectLabel;

  /// Utilisateur ayant saisi l'op��ration.
  final String recordedByUserId;

  final DateTime createdAt;

  /// Suppression **logique** uniquement (`deleted_at`).
  final DateTime? deletedAt;

  final bool isSynced;

  bool get isDeleted => deletedAt != null;
  bool get isPendingSync => !isSynced;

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
    String? sourceDonationId,
    String? departmentId,
    String? projectLabel,
    String? recordedByUserId,
    DateTime? createdAt,
    DateTime? deletedAt,
    bool? isSynced,
    bool clearReference = false,
    bool clearSourceDonationId = false,
    bool clearDepartmentId = false,
    bool clearProjectLabel = false,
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
      sourceDonationId: clearSourceDonationId
          ? null
          : (sourceDonationId ?? this.sourceDonationId),
      departmentId: clearDepartmentId ? null : (departmentId ?? this.departmentId),
      projectLabel: clearProjectLabel ? null : (projectLabel ?? this.projectLabel),
      recordedByUserId: recordedByUserId ?? this.recordedByUserId,
      createdAt: createdAt ?? this.createdAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'direction': direction.code,
      'category': category,
      'amount': amount,
      'currency': currency.code,
      'description': description,
      'reference': reference,
      'source_donation_id': sourceDonationId,
      'department_id': departmentId,
      'project_label': projectLabel,
      'recorded_by_user_id': recordedByUserId,
      'created_at': createdAt.toUtc().toIso8601String(),
      'deleted_at': deletedAt?.toUtc().toIso8601String(),
      'is_synced': isSynced,
    };
  }

  factory FinancialTransactionModel.fromJson(Map<String, dynamic> json) {
    return FinancialTransactionModel(
      id: json['id'] as String,
      direction: TransactionDirection.fromCode(json['direction'] as String?),
      category: (json['category'] as String?)?.trim() ?? '',
      amount: (json['amount'] as num).toDouble(),
      currency: CurrencyCode.fromCode(json['currency'] as String?),
      description: (json['description'] as String?)?.trim() ?? '',
      reference: json['reference'] as String?,
      sourceDonationId: json['source_donation_id'] as String?,
      departmentId: json['department_id'] as String?,
      projectLabel: json['project_label'] as String?,
      recordedByUserId: (json['recorded_by_user_id'] as String?) ?? '',
      createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      deletedAt: json['deleted_at'] == null
          ? null
          : DateTime.parse(json['deleted_at'] as String).toUtc(),
      isSynced: json['is_synced'] as bool? ?? false,
    );
  }
}
