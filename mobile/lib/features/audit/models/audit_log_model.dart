class AuditLogModel {
  const AuditLogModel({
    required this.id,
    required this.action,
    required this.tableName,
    this.userId,
    this.entityId,
    this.before,
    this.after,
    this.createdAt,
  });

  final String id;
  final String action;
  final String tableName;
  final String? userId;
  final String? entityId;
  final Map<String, dynamic>? before;
  final Map<String, dynamic>? after;
  final DateTime? createdAt;

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    return AuditLogModel(
      id: json['id'].toString(),
      action: json['action'] as String,
      tableName: json['table_name'] as String,
      userId: json['user_id']?.toString(),
      entityId: json['entity_id']?.toString(),
      before: json['before'] is Map<String, dynamic>
          ? json['before'] as Map<String, dynamic>
          : null,
      after: json['after'] is Map<String, dynamic>
          ? json['after'] as Map<String, dynamic>
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'action': action,
      'table_name': tableName,
      'user_id': userId,
      'entity_id': entityId,
      'before': before,
      'after': after,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}