import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/network/authed_dio_provider.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/member_model.dart';

bool canViewDirectory(UserRole? role) => canViewMemberDirectory(role);

bool canEditMember(UserModel? user, String targetMemberId) =>
    canEditMemberRecord(user: user, targetMemberId: targetMemberId);

class MemberSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;
}

final memberSearchQueryProvider =
    NotifierProvider<MemberSearchQueryNotifier, String>(
  MemberSearchQueryNotifier.new,
);

final membersListProvider = FutureProvider<List<MemberModel>>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final search = ref.watch(memberSearchQueryProvider).trim().toLowerCase();
  final auth = ref.watch(authProvider);

  if (auth.accessToken != null) {
    try {
      final dio = ref.read(authedDioProvider);
      final response = await dio.get<dynamic>('/api/v1/members/');
      final data = (response.data as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(MemberModel.fromJson)
          .toList();
      for (final m in data) {
        await db.into(db.membersTable).insertOnConflictUpdate(_toCompanion(m));
      }
    } catch (_) {
      // Offline fallback: keep local cache.
    }
  }

  final rows = await db.getActiveMembers();
  final members = rows.map(_fromRow).toList();
  if (search.isEmpty) return members;
  return members
      .where((m) =>
          m.firstName.toLowerCase().contains(search) ||
          m.lastName.toLowerCase().contains(search) ||
          (m.phoneNumber ?? '').toLowerCase().contains(search))
      .toList();
});

final memberByIdProvider =
    FutureProvider.family<MemberModel?, String>((ref, memberId) async {
  final db = ref.watch(appDatabaseProvider);
  final row = await db.getMemberById(memberId);
  if (row == null || row.deletedAt != null) return null;
  return _fromRow(row);
});

class MemberRepository {
  MemberRepository(this.ref);
  final Ref ref;
  // Compat test/API existante.
  Future<void> saveMemberOffline(MemberModel member, {bool isNew = false}) {
    return saveMember(member: member, isCreate: isNew);
  }

  Future<void> saveMember({
    required MemberModel member,
    required bool isCreate,
  }) async {
    final db = ref.read(appDatabaseProvider);
    final now = DateTime.now().toUtc();
    final toSave = member.copyWith(
      createdAt: member.createdAt ?? now,
      updatedAt: now,
    );
    final user = ref.read(authProvider).user;
    await db.upsertMemberWithQueue(
      member: _toCompanion(toSave),
      operation: isCreate ? 'create' : 'update',
      payloadJson: _toJsonString(toSave.toJson()),
      actorUserId: user?.id,
      actorRole: user?.role.value,
    );

    final auth = ref.read(authProvider);
    if (auth.accessToken != null) {
      try {
        final dio = ref.read(authedDioProvider);
        if (isCreate) {
          await dio.post<dynamic>('/api/v1/members/', data: toSave.toJson());
        } else {
          await dio.put<dynamic>('/api/v1/members/${toSave.id}', data: toSave.toJson());
        }
      } catch (_) {
        // Keep queued for sync.
      }
    }
  }
}

final memberRepositoryProvider = Provider<MemberRepository>((ref) {
  return MemberRepository(ref);
});

final pendingSyncCountProvider = FutureProvider<int>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  return db.pendingSyncCount();
});

MemberModel _fromRow(MembersTableData row) {
  return MemberModel(
    id: row.id,
    familyId: row.familyId,
    firstName: row.firstName,
    lastName: row.lastName,
    phoneNumber: row.phoneNumber,
    email: row.email,
    dateOfBirth: row.dateOfBirth,
    marriageDate: row.marriageDate,
    status: MemberStatus.fromValue(row.status),
    photoUrl: row.photoUrl,
    campusId: row.campusId,
    departmentId: row.departmentId,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
  );
}

MembersTableCompanion _toCompanion(MemberModel member) {
  return MembersTableCompanion(
    id: Value<String>(member.id),
    familyId: Value<String?>(member.familyId),
    firstName: Value<String>(member.firstName),
    lastName: Value<String>(member.lastName),
    phoneNumber: Value<String?>(member.phoneNumber),
    email: Value<String?>(member.email),
    dateOfBirth: Value<DateTime?>(member.dateOfBirth),
    marriageDate: Value<DateTime?>(member.marriageDate),
    status: Value<String>(member.status.value),
    photoUrl: Value<String?>(member.photoUrl),
    campusId: Value<String?>(member.campusId),
    departmentId: Value<String?>(member.departmentId),
    createdAt: Value<DateTime?>(member.createdAt),
    updatedAt: Value<DateTime?>(member.updatedAt),
    deletedAt: Value<DateTime?>(member.deletedAt),
  );
}

String _toJsonString(Map<String, dynamic> json) {
  return json.toString();
}

final canCurrentUserViewDirectoryProvider = Provider<bool>((ref) {
  final role = ref.watch(authProvider).user?.role;
  return canViewDirectory(role);
});



