enum UserRole {
  superAdmin('super_admin'),
  pastor('pastor'),
  treasurer('treasurer'),
  secretary('secretary'),
  departmentLeader('department_leader'),
  member('member'),
  visitor('visitor');

  const UserRole(this.value);
  final String value;

  static UserRole fromValue(String raw) {
    return UserRole.values.firstWhere(
      (role) => role.value == raw,
      orElse: () => UserRole.member,
    );
  }
}

class UserModel {
  const UserModel({
    required this.id,
    required this.phoneNumber,
    required this.role,
    this.memberId,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String phoneNumber;
  final UserRole role;
  final String? memberId;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'].toString(),
      phoneNumber: json['phone_number'] as String,
      role: UserRole.fromValue(json['role'] as String),
      memberId: json['member_id']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'phone_number': phoneNumber,
      'role': role.value,
      'member_id': memberId,
      'is_active': isActive,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}