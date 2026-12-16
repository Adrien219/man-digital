import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/departments/models/membership_model.dart';

class DepartmentsRepository {
  DepartmentsRepository({required this.db, this.onPendingSyncChanged});
  final AppDatabase db;
  final void Function()? onPendingSyncChanged;

  /// Drift est la source de vérité : la liste, les compteurs et la file de
  /// synchronisation lisent les mêmes lignes. Les échanges avec le serveur
  /// passent uniquement par la synchronisation.
  Future<List<DepartmentModel>> fetchDepartments() async {
    return db.getActiveDepartments();
  }

  Future<List<DepartmentModel>> fetchArchivedDepartments() async {
    return db.getArchivedDepartments();
  }

  Future<DepartmentModel> upsert(DepartmentModel department,
      {required String operation, String? actorUserId, String? actorRole}) async {
    final saved = await db.upsertDepartmentOffline(department,
        operation: operation, actorUserId: actorUserId, actorRole: actorRole);
    onPendingSyncChanged?.call();
    return saved;
  }

  Future<void> archive(String id, {String? actorUserId, String? actorRole}) async {
    await db.softDeleteDepartment(id, actorUserId: actorUserId, actorRole: actorRole);
    onPendingSyncChanged?.call();
  }
}

/// Département actif ou archivé, à jour après chaque écriture.
final departmentByIdProvider =
    FutureProvider.family<DepartmentModel?, String>((ref, id) {
  ref.watch(databaseChangesProvider);
  return ref.watch(appDatabaseProvider).getDepartmentById(id);
});

final membershipsProvider = FutureProvider<List<MembershipModel>>((ref) {
  ref.watch(databaseChangesProvider);
  return ref.watch(appDatabaseProvider).getActiveMemberships();
});

/// Départements archivés (suppression logique), affichés sur demande.
final archivedDepartmentsProvider =
    FutureProvider<List<DepartmentModel>>((ref) async {
  final user = ref.watch(authProvider).user;
  if (!canConsultDepartments(user?.role)) return const <DepartmentModel>[];
  return ref.watch(departmentRepositoryProvider).fetchArchivedDepartments();
});

final departmentRepositoryProvider = Provider<DepartmentsRepository>((ref) {
  return DepartmentsRepository(
    db: ref.watch(appDatabaseProvider),
    onPendingSyncChanged: () {},
  );
});

class DepartmentsNotifier extends AsyncNotifier<List<DepartmentModel>> {
  @override
  Future<List<DepartmentModel>> build() async {
    return ref.watch(departmentRepositoryProvider).fetchDepartments();
  }

  Future<void> refresh() async {
    state = const AsyncLoading<List<DepartmentModel>>();
    state = await AsyncValue.guard(build);
    ref.invalidate(archivedDepartmentsProvider);
  }

  Future<void> save({
    String? id,
    required String name,
    String? description,
    String? leaderMemberId,
    String? leaderUserId,
    required bool isActive,
  }) async {
    final user = ref.read(authProvider).user;
    if (!canManageDepartments(user?.role)) throw StateError('access_denied');
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw StateError('name_required');
    final now = DateTime.now().toUtc();
    final existing = id == null ? null : await ref.read(appDatabaseProvider).getDepartmentById(id);
    final bool mayAssignLeader = canAssignDepartmentLeader(user?.role);
    final String? requestedLeaderId = (leaderMemberId ?? '').trim().isEmpty ? null : leaderMemberId!.trim();
    final model = DepartmentModel(
      id: id ?? newUuid(),
      name: trimmed,
      description: (description ?? '').trim().isEmpty ? null : description!.trim(),
      leaderMemberId: mayAssignLeader ? requestedLeaderId : existing?.leaderMemberId,
      leaderUserId: mayAssignLeader
          ? ((leaderUserId ?? '').trim().isEmpty ? null : leaderUserId!.trim())
          : existing?.leaderUserId,
      isActive: isActive,
      createdAt: existing?.createdAt ?? now,
      updatedAt: existing == null ? null : now,
    );
    await ref.read(departmentRepositoryProvider).upsert(
          model,
          operation: existing == null ? 'create' : 'update',
          actorUserId: user?.id,
          actorRole: user?.role.value,
        );
    await refresh();
  }

  Future<void> restore(String id) async {
    final user = ref.read(authProvider).user;
    if (!canManageDepartments(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).restoreEntity('department', id,
        actorUserId: user?.id, actorRole: user?.role.value);
    await refresh();
  }

  Future<void> addMember(String departmentId, String memberId) async {
    final user = ref.read(authProvider).user;
    if (!canManageDepartments(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).addMembership(
          departmentId: departmentId,
          memberId: memberId,
          actorUserId: user?.id,
          actorRole: user?.role.value,
        );
  }

  Future<void> removeMember(String membershipId) async {
    final user = ref.read(authProvider).user;
    if (!canManageDepartments(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).removeMembership(membershipId,
        actorUserId: user?.id, actorRole: user?.role.value);
  }

  Future<void> archive(String id) async {
    final user = ref.read(authProvider).user;
    if (!canManageDepartments(user?.role)) throw StateError('access_denied');
    await ref.read(departmentRepositoryProvider)
        .archive(id, actorUserId: user?.id, actorRole: user?.role.value);
    await refresh();
  }
}

final departmentsProvider =
    AsyncNotifierProvider<DepartmentsNotifier, List<DepartmentModel>>(DepartmentsNotifier.new);


