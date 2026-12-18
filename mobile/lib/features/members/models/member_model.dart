enum MemberStatus {
  membreBaptise('membre_baptise'),
  converti('converti'),
  visiteur('visiteur');

  const MemberStatus(this.value);
  final String value;

  static MemberStatus fromValue(String raw) {
    final String normalized = raw.trim().toLowerCase();
    for (final MemberStatus status in MemberStatus.values) {
      // Accepte la valeur persistée (snake_case) et l'ancien nom d'enum pour
      // les enregistrements historiques.
      if (status.value == normalized || status.name.toLowerCase() == normalized) {
        return status;
      }
    }
    return MemberStatus.visiteur;
  }
}

class MemberModel {
  const MemberModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.status,
    this.familyId,
    this.phoneNumber,
    this.email,
    this.dateOfBirth,
    this.marriageDate,
    this.photoUrl,
    this.campusId,
    this.departmentId,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String firstName;
  final String lastName;
  final MemberStatus status;
  final String? familyId;
  final String? phoneNumber;
  final String? email;
  final DateTime? dateOfBirth;
  final DateTime? marriageDate;
  final String? photoUrl;
  final String? campusId;
  final String? departmentId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
  String get fullName => '$firstName $lastName'.trim();

  MemberModel copyWith({
    String? id,
    String? firstName,
    String? lastName,
    MemberStatus? status,
    String? familyId,
    String? phoneNumber,
    String? email,
    DateTime? dateOfBirth,
    DateTime? marriageDate,
    String? photoUrl,
    String? campusId,
    String? departmentId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    bool clearFamilyId = false,
  }) {
    return MemberModel(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      status: status ?? this.status,
      familyId: clearFamilyId ? null : (familyId ?? this.familyId),
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      marriageDate: marriageDate ?? this.marriageDate,
      photoUrl: photoUrl ?? this.photoUrl,
      campusId: campusId ?? this.campusId,
      departmentId: departmentId ?? this.departmentId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  factory MemberModel.fromJson(Map<String, dynamic> json) {
    return MemberModel(
      id: json['id'].toString(),
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      status: MemberStatus.fromValue(json['status'] as String),
      familyId: json['family_id']?.toString(),
      phoneNumber: json['phone_number'] as String?,
      email: json['email'] as String?,
      dateOfBirth: json['date_of_birth'] != null
          ? DateTime.tryParse(json['date_of_birth'].toString())
          : null,
      marriageDate: json['marriage_date'] != null
          ? DateTime.tryParse(json['marriage_date'].toString())
          : null,
      photoUrl: json['photo_url'] as String?,
      campusId: json['campus_id']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      deletedAt: json['deleted_at'] != null
          ? DateTime.tryParse(json['deleted_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'first_name': firstName,
      'last_name': lastName,
      'status': status.value,
      'family_id': familyId,
      'phone_number': phoneNumber,
      'email': email,
      'date_of_birth': dateOfBirth?.toIso8601String().split('T').first,
      'marriage_date': marriageDate?.toIso8601String().split('T').first,
      'photo_url': photoUrl,
      'campus_id': campusId,
      'department_id': departmentId,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'deleted_at': deletedAt?.toIso8601String(),
    };
  }
}
