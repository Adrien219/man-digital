import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/models/department_model.dart';

final departmentsDioProvider = Provider<Dio?>((ref) => null);

class DepartmentsRepository {
  DepartmentsRepository({required this.db, required this.dio, this.onPendingSyncChanged});
  final AppDatabase db;
  final Dio? dio;
  final void Function()? onPendingSyncChanged;

  Future<List<DepartmentModel>> fetchDepartments() async {
    final local = await db.getActiveDepartments();
    final client = dio;
    if (client == null) return local;
    try {
      final res = await client.get<dynamic>('/api/v1/departments');
      final rows = (res.data as List<dynamic>).whereType<Map<String, dynamic>>();
      return rows.map(DepartmentModel.fromJson).where((d) => !d.isDeleted).toList();
    } catch (_) {
      return local;
    }
  }

  Future<DepartmentModel> upsert(DepartmentModel department,
      {required String operation, String? actorUserId, String? actorRole}) async {
    final saved = await db.upsertDepartmentOffline(department,
        operation: operation, actorUserId: actorUserId, actorRole: actorRole);
    onPendingSyncChanged?.call();
    final client = dio;
    if (client != null) {
      try {
        if (operation == 'create') {
          await client.post<dynamic>('/api/v1/departments', data: saved.toJson());
        } else {
          await client.put<dynamic>('/api/v1/departments/${saved.id}', data: saved.toJson());
        }
      } catch (_) {}
    }
    return saved;
  }

  Future<void> archive(String id, {String? actorUserId, String? actorRole}) async {
    await db.softDeleteDepartment(id, actorUserId: actorUserId, actorRole: actorRole);
    onPendingSyncChanged?.call();
    final client = dio;
    if (client != null) {
      try {
        await client.delete<dynamic>('/api/v1/departments/$id');
      } catch (_) {}
    }
  }
}

final departmentRepositoryProvider = Provider<DepartmentsRepository>((ref) {
  return DepartmentsRepository(
    db: ref.watch(appDatabaseProvider),
    dio: ref.watch(departmentsDioProvider),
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
    final model = DepartmentModel(
      id: id ?? 'dep_${now.microsecondsSinceEpoch}',
      name: trimmed,
      description: (description ?? '').trim().isEmpty ? null : description!.trim(),
      leaderMemberId: (leaderMemberId ?? '').trim().isEmpty ? null : leaderMemberId!.trim(),
      leaderUserId: (leaderUserId ?? '').trim().isEmpty ? null : leaderUserId!.trim(),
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


