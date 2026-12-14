import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/network/authed_dio_provider.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/member_model.dart';

bool canViewDirectory(UserRole? role) {
  return role == UserRole.superAdmin ||
      role == UserRole.pastor ||
      role == UserRole.secretary ||
      role == UserRole.departmentLeader;
}

bool canEditMember(UserModel? user, String targetMemberId) {
  if (user == null) return false;
  if (user.role == UserRole.superAdmin ||
      user.role == UserRole.pastor ||
      user.role == UserRole.secretary) {
    return true;
  }
  return user.memberId == targetMemberId;
}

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
  final query = ref.watch(memberSearchQueryProvider).trim().toLowerCase();
  final auth = ref.watch(authProvider);

  // Tentative de synchronisation/chargement depuis l'API si connecté.
  if (auth.accessToken != null && auth.accessToken != 'offline-token') {
    try {
      final dio = ref.read(authedDioProvider);
      final resp = await dio.get<Map<String, dynamic>>(
        '/members',
        queryParameters: <String, dynamic>{'page': 1, 'size': 100, if (query.isNotEmpty) 'q': query},
      );
      final data = resp.data ?? <String, dynamic>{};
      final items = (data['items'] as List<dynamic>? ?? <dynamic>[]);
      for (final item in items) {
        final json = Map<String, dynamic>.from(item as Map);
        final model = MemberModel.fromJson(json);
        await db.into(db.membersTable).insertOnConflictUpdate(
              MembersTableCompanion(
                id: Value(model.id),
                familyId: Value(model.familyId),
                firstName: Value(model.firstName),
                lastName: Value(model.lastName),
                phoneNumber: Value(model.phoneNumber),
                email: Value(model.email),
                dateOfBirth: Value(model.dateOfBirth),
                marriageDate: Value(model.marriageDate),
                status: Value(model.status.value),
                photoUrl: Value(model.photoUrl),
                campusId: Value(model.campusId),
                createdAt: Value(model.createdAt),
                updatedAt: Value(model.updatedAt),
                deletedAt: Value(model.deletedAt),
              ),
            );
      }
    } catch (_) {
      // Offline / erreur API : on continue avec le cache local.
    }
  }

  final rows = await db.getActiveMembers();
  final models = rows
      .map(
        (r) => MemberModel(
          id: r.id,
          familyId: r.familyId,
          firstName: r.firstName,
          lastName: r.lastName,
          phoneNumber: r.phoneNumber,
          email: r.email,
          dateOfBirth: r.dateOfBirth,
          marriageDate: r.marriageDate,
          status: MemberStatus.fromValue(r.status),
          photoUrl: r.photoUrl,
          campusId: r.campusId,
          createdAt: r.createdAt,
          updatedAt: r.updatedAt,
          deletedAt: r.deletedAt,
        ),
      )
      .toList();

  if (query.isEmpty) return models;
  return models.where((m) {
    final fullName = m.fullName.toLowerCase();
    final phone = (m.phoneNumber ?? '').toLowerCase();
    return fullName.contains(query) || phone.contains(query);
  }).toList();
});

final pendingSyncCountProvider = FutureProvider<int>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  return db.pendingSyncCount();
});

class MemberRepository {
  MemberRepository(this._ref);
  final Ref _ref;

  AppDatabase get _db => _ref.read(appDatabaseProvider);

  Future<void> saveMemberOffline(MemberModel member, {required bool isNew}) async {
    final now = DateTime.now();
    final updated = MemberModel(
      id: member.id,
      familyId: member.familyId,
      firstName: member.firstName,
      lastName: member.lastName,
      phoneNumber: member.phoneNumber,
      email: member.email,
      dateOfBirth: member.dateOfBirth,
      marriageDate: member.marriageDate,
      status: member.status,
      photoUrl: member.photoUrl,
      campusId: member.campusId,
      createdAt: member.createdAt ?? now,
      updatedAt: now,
      deletedAt: member.deletedAt,
    );

    await _db.upsertMemberWithQueue(
      member: MembersTableCompanion(
        id: Value(updated.id),
        familyId: Value(updated.familyId),
        firstName: Value(updated.firstName),
        lastName: Value(updated.lastName),
        phoneNumber: Value(updated.phoneNumber),
        email: Value(updated.email),
        dateOfBirth: Value(updated.dateOfBirth),
        marriageDate: Value(updated.marriageDate),
        status: Value(updated.status.value),
        photoUrl: Value(updated.photoUrl),
        campusId: Value(updated.campusId),
        createdAt: Value(updated.createdAt),
        updatedAt: Value(updated.updatedAt),
        deletedAt: Value(updated.deletedAt),
      ),
      operation: isNew ? 'create' : 'update',
      payloadJson: _encodePayload(updated),
    );

    // Tentative d'envoi immédiat à l'API (best effort).
    final auth = _ref.read(authProvider);
    if (auth.accessToken != null && auth.accessToken != 'offline-token') {
      try {
        final dio = _ref.read(authedDioProvider);
        if (isNew) {
          await dio.post<Map<String, dynamic>>('/members', data: updated.toJson());
        } else {
          await dio.patch<Map<String, dynamic>>('/members/${updated.id}', data: updated.toJson());
        }
      } catch (_) {
        // Reste en file locale.
      }
    }
  }

  String _encodePayload(MemberModel member) {
    // Payload minimal pour future synchro.
    return '{"id":"${member.id}","first_name":"${member.firstName}","last_name":"${member.lastName}","status":"${member.status.value}"}';
  }
}

final memberRepositoryProvider = Provider<MemberRepository>((ref) {
  return MemberRepository(ref);
});

final canCurrentUserViewDirectoryProvider = Provider<bool>((ref) {
  final user = ref.watch(authProvider).user;
  return canViewDirectory(user?.role);
});





