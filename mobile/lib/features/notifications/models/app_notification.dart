/// Nature d'une notification in-app ; le texte est traduit à l'affichage.
enum AppNotificationKind {
  welcome('welcome'),
  offline('offline'),
  backOnline('back_online'),
  rejected('rejected'),
  // Travail qui attend l'utilisateur, annoncé par le serveur (/notifications/a-faire).
  expenseToApprove('depense_a_approuver'),
  expenseToPay('depense_a_payer'),
  countToRecheck('bordereau_a_recompter'),
  expenseApproved('depense_approuvee'),
  expenseRejected('depense_rejetee'),
  expensePaid('depense_payee');

  const AppNotificationKind(this.value);
  final String value;

  static AppNotificationKind? fromValue(String raw) {
    for (final AppNotificationKind kind in values) {
      if (kind.value == raw) return kind;
    }
    return null;
  }
}

/// Notification conservée sur l'appareil (lisible hors ligne).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.argument,
    this.amount,
    this.route,
    this.read = false,
  });

  final String id;
  final AppNotificationKind kind;
  final DateTime createdAt;

  /// Valeur à insérer dans le texte (rôle, nombre de refus...).
  final String? argument;

  /// Montant concerné, déjà accompagné de sa devise (ex. « 60.00 USD »).
  final String? amount;

  /// Écran à ouvrir quand on touche la notification.
  final String? route;
  final bool read;

  AppNotification markRead() => AppNotification(
    id: id,
    kind: kind,
    createdAt: createdAt,
    argument: argument,
    amount: amount,
    route: route,
    read: true,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'kind': kind.value,
    'created_at': createdAt.toIso8601String(),
    'argument': argument,
    'amount': amount,
    'route': route,
    'read': read,
  };

  /// `null` si l'entrée est illisible (ancienne version, donnée corrompue).
  static AppNotification? fromJson(Map<String, dynamic> json) {
    final AppNotificationKind? kind = AppNotificationKind.fromValue(
      '${json['kind']}',
    );
    final DateTime? createdAt = DateTime.tryParse('${json['created_at']}');
    if (kind == null || createdAt == null || json['id'] is! String) return null;
    return AppNotification(
      id: json['id'] as String,
      kind: kind,
      createdAt: createdAt,
      argument: json['argument'] as String?,
      amount: json['amount'] as String?,
      route: json['route'] as String?,
      read: json['read'] == true,
    );
  }
}
