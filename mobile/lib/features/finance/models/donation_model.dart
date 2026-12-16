/// Type de don enregistré par l'église.
enum DonationType {
  dime('dime'),
  offrande('offrande'),
  donProjet('don_projet');

  const DonationType(this.code);

  /// Valeur persistée en base et envoyée à l'API (snake_case).
  final String code;

  static DonationType fromCode(String? raw) {
    final String normalized = (raw ?? '').trim().toLowerCase();
    // Valeur utilisée par le serveur.
    if (normalized == 'projet') return DonationType.donProjet;
    for (final DonationType type in DonationType.values) {
      if (type.code == normalized) {
        return type;
      }
    }
    return DonationType.offrande;
  }
}

/// Devises supportées par le module finance.
enum CurrencyCode {
  usd('USD'),
  cdf('CDF');

  const CurrencyCode(this.code);

  final String code;

  static CurrencyCode fromCode(String? raw) {
    final String normalized = (raw ?? '').trim().toUpperCase();
    for (final CurrencyCode currency in CurrencyCode.values) {
      if (currency.code == normalized) {
        return currency;
      }
    }
    return CurrencyCode.usd;
  }
}

/// Moyen de paiement déclaré à la saisie. Il ne confirme pas le don.
enum PaymentMethod {
  especes('especes'),
  mpesa('mpesa'),
  orangeMoney('orange_money'),
  airtelMoney('airtel_money');

  const PaymentMethod(this.code);

  final String code;

  static PaymentMethod? fromCode(String? raw) {
    for (final PaymentMethod method in PaymentMethod.values) {
      if (method.code == raw) return method;
    }
    return null;
  }
}

/// Cycle de vie d'un don.
///
/// Règle métier : `confirme` est **exclusivement** attribué par les webhooks
/// serveur. Un don créé côté mobile démarre toujours au statut `initie`.
enum DonationStatus {
  initie('initie'),
  confirme('confirme'),
  echoue('echoue'),
  annule('annule');

  const DonationStatus(this.code);

  final String code;

  static DonationStatus fromCode(String? raw) {
    final String normalized = (raw ?? '').trim().toLowerCase();
    for (final DonationStatus status in DonationStatus.values) {
      if (status.code == normalized) {
        return status;
      }
    }
    return DonationStatus.initie;
  }
}

/// Don (dîme, offrande ou don projet) — modèle partagé entre Drift, Riverpod
/// et l'API `/api/v1/donations`.
class DonationModel {
  const DonationModel({
    required this.id,
    required this.amount,
    required this.currency,
    required this.type,
    required this.status,
    required this.createdAt,
    this.donorId,
    this.donorName,
    this.notes,
    this.receiptNumber,
    this.paymentMethod,
    this.deletedAt,
    this.isSynced = false,
  });

  final String id;

  /// `null` pour un don anonyme.
  final String? donorId;

  /// Libellé du donateur (facultatif, `null` pour un don anonyme).
  final String? donorName;

  final double amount;
  final CurrencyCode currency;
  final DonationType type;
  final DonationStatus status;
  final String? notes;

  /// Numéro de reçu émis par le serveur (jamais généré côté mobile).
  final String? receiptNumber;

  /// `null` si le moyen de paiement n'a pas été précisé.
  final PaymentMethod? paymentMethod;

  final DateTime createdAt;

  /// Suppression **logique** : un don n'est jamais supprimé physiquement.
  final DateTime? deletedAt;

  /// `true` lorsque l'enregistrement a été accepté par le serveur.
  final bool isSynced;

  bool get isDeleted => deletedAt != null;

  /// Un don `initie` non synchronisé s'affiche « En attente de sync ».
  bool get isPendingSync => status == DonationStatus.initie && !isSynced;

  bool get isAnonymous => donorId == null;

  String get formattedAmount => '${amount.toStringAsFixed(2)} ${currency.code}';

  DonationModel copyWith({
    String? id,
    String? donorId,
    String? donorName,
    double? amount,
    CurrencyCode? currency,
    DonationType? type,
    DonationStatus? status,
    String? notes,
    String? receiptNumber,
    PaymentMethod? paymentMethod,
    DateTime? createdAt,
    DateTime? deletedAt,
    bool? isSynced,
    bool clearDonor = false,
    bool clearDeletedAt = false,
    bool clearReceiptNumber = false,
  }) {
    return DonationModel(
      id: id ?? this.id,
      donorId: clearDonor ? null : (donorId ?? this.donorId),
      donorName: clearDonor ? null : (donorName ?? this.donorName),
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      type: type ?? this.type,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      receiptNumber:
          clearReceiptNumber ? null : (receiptNumber ?? this.receiptNumber),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt ?? this.createdAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'donor_id': donorId,
        'donor_name': donorName,
        'amount': amount,
        'currency': currency.code,
        'type': type.code,
        'status': status.code,
        'notes': notes,
        'receipt_number': receiptNumber,
        'payment_method': paymentMethod?.code,
        'created_at': createdAt.toUtc().toIso8601String(),
        'deleted_at': deletedAt?.toUtc().toIso8601String(),
        'is_synced': isSynced,
      };

  factory DonationModel.fromJson(Map<String, dynamic> json) {
    return DonationModel(
      id: (json['id'] ?? '').toString(),
      donorId: json['donor_id']?.toString(),
      donorName: json['donor_name']?.toString(),
      amount: _readAmount(json['amount']),
      currency: CurrencyCode.fromCode(json['currency']?.toString()),
      type: DonationType.fromCode(json['type']?.toString()),
      status: DonationStatus.fromCode(json['status']?.toString()),
      notes: json['notes']?.toString(),
      receiptNumber: json['receipt_number']?.toString(),
      paymentMethod: PaymentMethod.fromCode(json['payment_method']?.toString()),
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
