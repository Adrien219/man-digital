import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/family_model.dart';

class FamiliesNotifier extends AsyncNotifier<List<FamilyModel>> {
  @override
  Future<List<FamilyModel>> build() async {
    ref.watch(databaseChangesProvider);
    final List<FamiliesTableData> rows =
        await ref.watch(appDatabaseProvider).getActiveFamilies();
    return rows.map(_fromRow).toList(growable: false);
  }

  /// Crée la famille si [existing] est vide, la modifie sinon.
  Future<void> save({
    FamilyModel? existing,
    required String name,
    String? address,
    String? headMemberId,
  }) async {
    final UserModel user = _requireManager();
    await ref.read(appDatabaseProvider).upsertFamilyOffline(
          id: existing?.id ?? newUuid(),
          name: name,
          address: address,
          headMemberId: headMemberId,
          campusId: existing?.campusId,
          operation: existing == null ? 'create' : 'update',
          actorUserId: user.id,
          actorRole: user.role.value,
        );
  }

  Future<void> delete(String id) async {
    final UserModel user = _requireManager();
    await ref.read(appDatabaseProvider).softDeleteFamily(
          id,
          actorUserId: user.id,
          actorRole: user.role.value,
        );
  }

  Future<void> restore(String id) async {
    final UserModel user = _requireManager();
    await ref.read(appDatabaseProvider).restoreEntity(
          'family',
          id,
          actorUserId: user.id,
          actorRole: user.role.value,
        );
  }

  UserModel _requireManager() {
    final UserModel? user = ref.read(authProvider).user;
    if (user == null || !canManageMembers(user.role)) {
      throw StateError('access_denied');
    }
    return user;
  }
}

FamilyModel _fromRow(FamiliesTableData row) => FamilyModel(
      id: row.id,
      name: row.name,
      headMemberId: row.headMemberId,
      address: row.address,
      campusId: row.campusId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );

final familiesProvider =
    AsyncNotifierProvider<FamiliesNotifier, List<FamilyModel>>(
  FamiliesNotifier.new,
);

final deletedFamiliesProvider = FutureProvider<List<FamilyModel>>((ref) async {
  ref.watch(databaseChangesProvider);
  final List<FamiliesTableData> rows =
      await ref.watch(appDatabaseProvider).getDeletedFamilies();
  return rows.map(_fromRow).toList(growable: false);
});
