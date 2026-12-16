class DepartmentModel {
  const DepartmentModel({
    required this.id,
    required this.name,
    this.description,
    this.leaderMemberId,
    this.leaderUserId,
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.isSynced = false,
  });

  final String id;
  final String name;
  final String? description;
  final String? leaderMemberId;
  final String? leaderUserId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final bool isSynced;

  bool get isDeleted => deletedAt != null;

  DepartmentModel copyWith({
    String? id,
    String? name,
    String? description,
    String? leaderMemberId,
    String? leaderUserId,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool? isSynced,
    bool clearDescription = false,
    bool clearLeaderMemberId = false,
    bool clearLeaderUserId = false,
    bool clearUpdatedAt = false,
    bool clearDeletedAt = false,
  }) {
    return DepartmentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
      leaderMemberId:
          clearLeaderMemberId ? null : (leaderMemberId ?? this.leaderMemberId),
      leaderUserId:
          clearLeaderUserId ? null : (leaderUserId ?? this.leaderUserId),
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: clearUpdatedAt ? null : (updatedAt ?? this.updatedAt),
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'leader_member_id': leaderMemberId,
      'leader_user_id': leaderUserId,
      'is_active': isActive,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
      'deleted_at': deletedAt?.toUtc().toIso8601String(),
      'is_synced': isSynced,
    };
  }

  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    return DepartmentModel(
      id: json['id'] as String,
      name: (json['name'] as String?)?.trim() ?? '',
      description: json['description'] as String?,
      leaderMemberId: json['leader_member_id'] as String?,
      leaderUserId: json['leader_user_id'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String).toUtc(),
      deletedAt: json['deleted_at'] == null
          ? null
          : DateTime.parse(json['deleted_at'] as String).toUtc(),
      isSynced: json['is_synced'] as bool? ?? false,
    );
  }
}
