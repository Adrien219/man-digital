/// Nature d'une notification in-app ; le texte est traduit à l'affichage.
enum AppNotificationKind {
  welcome('welcome'),
  offline('offline'),
  backOnline('back_online'),
  rejected('rejected');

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
    this.read = false,
  });

  final String id;
  final AppNotificationKind kind;
  final DateTime createdAt;

  /// Valeur à insérer dans le texte (rôle, nombre de refus...).
  final String? argument;
  final bool read;

  AppNotification markRead() => AppNotification(
    id: id,
    kind: kind,
    createdAt: createdAt,
    argument: argument,
    read: true,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'kind': kind.value,
    'created_at': createdAt.toIso8601String(),
    'argument': argument,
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
      read: json['read'] == true,
    );
  }
}
