import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/database/app_database.dart';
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

/// Tous les membres actifs, sans le filtre de recherche de l'annuaire.
final allMembersProvider = FutureProvider<List<MemberModel>>((ref) async {
  ref.watch(databaseChangesProvider);
  final rows = await ref.watch(appDatabaseProvider).getActiveMembers();
  return rows.map(_fromRow).toList();
});

final deletedMembersProvider = FutureProvider<List<MemberModel>>((ref) async {
  ref.watch(databaseChangesProvider);
  final rows = await ref.watch(appDatabaseProvider).getDeletedMembers();
  return rows.map(_fromRow).toList();
});

final membersListProvider = FutureProvider<List<MemberModel>>((ref) async {
  ref.watch(databaseChangesProvider);
  final db = ref.watch(appDatabaseProvider);
  final search = ref.watch(memberSearchQueryProvider).trim().toLowerCase();
  final rows = await db.getActiveMembers();
  final members = rows.map(_fromRow).toList();
  if (search.isEmpty) return members;
  return members
      .where((m) =>
          m.fullName.toLowerCase().contains(search) ||
          '${m.lastName} ${m.firstName}'.toLowerCase().contains(search) ||
          (m.phoneNumber ?? '').toLowerCase().contains(search))
      .toList();
});

final memberByIdProvider =
    FutureProvider.family<MemberModel?, String>((ref, memberId) async {
  ref.watch(databaseChangesProvider);
  final db = ref.watch(appDatabaseProvider);
  final row = await db.getMemberById(memberId);
  // Une fiche supprimée reste consultable pour pouvoir être restaurée.
  return row == null ? null : _fromRow(row);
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
      payloadJson: jsonEncode(toSave.toJson()),
      actorUserId: user?.id,
      actorRole: user?.role.value,
    );

  }

  Future<void> delete(String memberId) async {
    final user = _requireManager();
    await ref.read(appDatabaseProvider).softDeleteMember(
          memberId,
          actorUserId: user.id,
          actorRole: user.role.value,
        );
  }

  Future<void> restore(String memberId) async {
    final user = _requireManager();
    await ref.read(appDatabaseProvider).restoreEntity(
          'member',
          memberId,
          actorUserId: user.id,
          actorRole: user.role.value,
        );
  }

  UserModel _requireManager() {
    final user = ref.read(authProvider).user;
    if (user == null || !canManageMembers(user.role)) {
      throw StateError('access_denied');
    }
    return user;
  }
}

final memberRepositoryProvider = Provider<MemberRepository>((ref) {
  return MemberRepository(ref);
});

final pendingSyncCountProvider = FutureProvider<int>((ref) async {
  ref.watch(databaseChangesProvider);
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

final canCurrentUserViewDirectoryProvider = Provider<bool>((ref) {
  final role = ref.watch(authProvider).user?.role;
  return canViewDirectory(role);
});



