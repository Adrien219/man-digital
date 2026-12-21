import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/departments/models/membership_model.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';

part 'app_database.g.dart';

class MembersTable extends Table {
  TextColumn get id => text()();
  TextColumn get familyId => text().nullable()();
  TextColumn get firstName => text()();
  TextColumn get lastName => text()();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get email => text().nullable()();
  DateTimeColumn get dateOfBirth => dateTime().nullable()();
  DateTimeColumn get marriageDate => dateTime().nullable()();
  TextColumn get status => text()();
  TextColumn get photoUrl => text().nullable()();
  TextColumn get campusId => text().nullable()();
  TextColumn get departmentId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class FamiliesTable extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get headMemberId => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get campusId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class SyncQueueTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Motif du dernier refus par le serveur, `null` si jamais refusé.
  TextColumn get lastError => text().nullable()();
}

/// Date serveur de la dernière synchronisation, par utilisateur et rôle.
class SyncStateTable extends Table {
  TextColumn get userKey => text()();

  /// Texte ISO 8601 : une colonne date perdrait les fractions de seconde.
  TextColumn get lastSyncAt => text()();

  @override
  Set<Column<Object>> get primaryKey => {userKey};
}

/// Dons (dimes, offrandes, dons projet).
class DonationsTable extends Table {
  TextColumn get id => text()();

  /// `null` pour un don anonyme.
  TextColumn get donorId => text().nullable()();
  TextColumn get donorName => text().nullable()();

  RealColumn get amount => real()();
  TextColumn get currency => text()();
  TextColumn get type => text()();
  TextColumn get status => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get receiptNumber => text().nullable()();
  TextColumn get paymentMethod => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  /// Suppression logique - aucune suppression physique n'est autorisee.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Operations de tresorerie (entrees / sorties de caisse ou de banque).
class FinancialTransactionsTable extends Table {
  TextColumn get id => text()();
  TextColumn get direction => text()();
  TextColumn get category => text()();
  RealColumn get amount => real()();
  TextColumn get currency => text()();
  TextColumn get description => text()();
  TextColumn get reference => text().nullable()();
  TextColumn get recordedByUserId => text()();
  TextColumn get sourceDonationId => text().nullable()();
  TextColumn get departmentId => text().nullable()();
  TextColumn get projectLabel => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Dernière réponse du serveur pour un écran de comptabilité (lecture hors ligne).
class ApiCacheTable extends Table {
  TextColumn get cacheKey => text()();

  /// Corps JSON de la réponse.
  TextColumn get body => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {cacheKey};
}

/// Créations comptables faites hors ligne (bordereau, demande de dépense, opération),
/// envoyées au retour du réseau. L'identifiant client rend l'envoi rejouable.
class AccountingOutboxTable extends Table {
  TextColumn get id => text()();
  TextColumn get path => text()();

  /// Corps JSON de la requête POST.
  TextColumn get body => text()();

  /// Libellé affiché dans la file (« Bordereau du 12/10 »…).
  TextColumn get label => text()();
  DateTimeColumn get createdAt => dateTime()();

  /// Refus du serveur : l'élément reste visible jusqu'à ce qu'on l'écarte.
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DepartmentsTable extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get leaderMemberId => text().nullable()();
  TextColumn get leaderUserId => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Appartenance des membres aux départements.
class MembershipsTable extends Table {
  TextColumn get id => text()();
  TextColumn get departmentId => text()();
  TextColumn get memberId => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// APPEND-ONLY: aucune mise a jour/suppression exposee.
class AuditLogsTable extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get action => text()(); // create|update|soft_delete|restore
  TextColumn get actorUserId => text().nullable()();
  TextColumn get actorRole => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get payloadSummaryJson => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

QueryExecutor _openConnection() {
  return driftDatabase(
    name: 'man_digital_local',
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  );
}

@DriftDatabase(
  tables: <Type>[
    MembersTable,
    FamiliesTable,
    SyncQueueTable,
    SyncStateTable,
    DonationsTable,
    FinancialTransactionsTable,
    DepartmentsTable,
    MembershipsTable,
    AuditLogsTable,
    ApiCacheTable,
    AccountingOutboxTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator migrator) async {
          await migrator.createAll();
        },
        onUpgrade: (Migrator migrator, int from, int to) async {
          if (from < 2) {
            await migrator.createTable(donationsTable);
            await migrator.createTable(financialTransactionsTable);
          }
          if (from < 3) {
            await migrator.createTable(departmentsTable);
            await migrator.createTable(auditLogsTable);
            // members existed since v1.
            await migrator.addColumn(membersTable, membersTable.departmentId);
            // financial_transactions existed since v2; when upgrading from <2 it was
            // just created with the current schema, so skip column adds in that case.
            if (from >= 2) {
              await migrator.addColumn(
                financialTransactionsTable,
                financialTransactionsTable.sourceDonationId,
              );
              await migrator.addColumn(
                financialTransactionsTable,
                financialTransactionsTable.departmentId,
              );
              await migrator.addColumn(
                financialTransactionsTable,
                financialTransactionsTable.projectLabel,
              );
            }
          }
          if (from < 4) {
            await migrator.createTable(syncStateTable);
            await migrator.addColumn(syncQueueTable, syncQueueTable.lastError);
            await _replaceLocalIds();
          }
          if (from < 5) {
            await migrator.createTable(membershipsTable);
            // Avant la version 2, la table vient d'être créée au schéma actuel.
            if (from >= 2) {
              await migrator.addColumn(
                donationsTable,
                donationsTable.paymentMethod,
              );
            }
          }
          if (from < 6) {
            await migrator.createTable(apiCacheTable);
            await migrator.createTable(accountingOutboxTable);
          }
        },
      );

  /// Les anciens identifiants locaux (`dep_…`, `don_…`) ne sont pas des UUID et
  /// seraient refusés par le serveur : ils sont remplacés partout, liens compris.
  Future<void> _replaceLocalIds() async {
    const Map<String, List<(String, String)>> references =
        <String, List<(String, String)>>{
      'members_table': <(String, String)>[
        ('families_table', 'head_member_id'),
        ('departments_table', 'leader_member_id'),
        ('donations_table', 'donor_id'),
      ],
      'families_table': <(String, String)>[('members_table', 'family_id')],
      'departments_table': <(String, String)>[
        ('members_table', 'department_id'),
        ('financial_transactions_table', 'department_id'),
      ],
      'donations_table': <(String, String)>[
        ('financial_transactions_table', 'source_donation_id'),
      ],
      'financial_transactions_table': <(String, String)>[],
    };
    for (final MapEntry<String, List<(String, String)>> entry
        in references.entries) {
      final rows = await customSelect('SELECT id FROM ${entry.key}').get();
      for (final row in rows) {
        final String oldId = row.read<String>('id');
        if (isUuid(oldId)) continue;
        final String id = newUuid();
        for (final (String table, String column) in <(String, String)>[
          (entry.key, 'id'),
          ...entry.value,
          ('sync_queue_table', 'entity_id'),
          ('audit_logs_table', 'entity_id'),
        ]) {
          await customStatement(
            'UPDATE $table SET $column = ? WHERE $column = ?',
            <Object?>[id, oldId],
          );
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Audit (append-only)
  // ---------------------------------------------------------------------------

  Future<void> _recordAudit({
    required String entityType,
    required String entityId,
    required String action,
    String? actorUserId,
    String? actorRole,
    Map<String, dynamic>? summary,
    DateTime? occurredAt,
  }) async {
    final now = (occurredAt ?? DateTime.now()).toUtc();
    final id = 'audit_${now.microsecondsSinceEpoch}_${entityType}_$entityId';
    await into(auditLogsTable).insert(
      AuditLogsTableCompanion.insert(
        id: id,
        entityType: entityType,
        entityId: entityId,
        action: action,
        actorUserId: Value<String?>(actorUserId),
        actorRole: Value<String?>(actorRole),
        occurredAt: now,
        payloadSummaryJson:
            Value<String?>(summary == null ? null : jsonEncode(summary)),
      ),
    );
  }

  Future<List<AuditLogsTableData>> getAuditLogs({
    int limit = 200,
    String? entityType,
  }) {
    final q = select(auditLogsTable)
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
      ..limit(limit);
    if (entityType != null && entityType.isNotEmpty) {
      q.where((t) => t.entityType.equals(entityType));
    }
    return q.get();
  }

  // ---------------------------------------------------------------------------
  // Membres (existant)
  // ---------------------------------------------------------------------------

  Future<List<MembersTableData>> getActiveMembers() {
    return (select(membersTable)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.lastName)]))
        .get();
  }

  Future<MembersTableData?> getMemberById(String memberId) {
    return (select(membersTable)..where((t) => t.id.equals(memberId)))
        .getSingleOrNull();
  }

  Future<void> upsertMemberWithQueue({
    required MembersTableCompanion member,
    required String operation,
    required String payloadJson,
    String? actorUserId,
    String? actorRole,
  }) async {
    await transaction(() async {
      await into(membersTable).insertOnConflictUpdate(member);
      await _enqueue(
        entityType: 'member',
        entityId: member.id.value,
        operation: operation,
        payloadJson: payloadJson,
      );
      await _recordAudit(
        entityType: 'member',
        entityId: member.id.value,
        action: operation == 'create' ? 'create' : 'update',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{'operation': operation},
      );
    });
  }

  Future<List<MembersTableData>> getDeletedMembers() {
    return (select(membersTable)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]))
        .get();
  }

  /// Suppression **logique** d'un membre.
  Future<int> softDeleteMember(
    String memberId, {
    String? actorUserId,
    String? actorRole,
  }) {
    final DateTime now = DateTime.now().toUtc();
    return transaction(() async {
      final int affected = await (update(membersTable)
            ..where((t) => t.id.equals(memberId) & t.deletedAt.isNull()))
          .write(MembersTableCompanion(
        deletedAt: Value<DateTime?>(now),
        updatedAt: Value<DateTime?>(now),
      ));
      if (affected > 0) {
        await _trace(
          entityType: 'member',
          entityId: memberId,
          operation: 'soft_delete',
          actorUserId: actorUserId,
          actorRole: actorRole,
        );
      }
      return affected;
    });
  }

  // ---------------------------------------------------------------------------
  // Restauration
  // ---------------------------------------------------------------------------

  /// Annule la suppression logique d'une fiche.
  Future<int> restoreEntity(
    String entityType,
    String entityId, {
    String? actorUserId,
    String? actorRole,
  }) {
    return transaction(() async {
      if (entityType == 'department') await _checkDepartmentNameFree(entityId);
      if (entityType == 'transaction') await _checkDonationStillFree(entityId);
      final TableInfo<Table, Object?> table = _tableOf(entityType);
      final int affected = await customUpdate(
        'UPDATE ${table.actualTableName} SET deleted_at = NULL'
        "${entityType == 'department' ? ', is_active = 1' : ''}"
        ' WHERE id = ? AND deleted_at IS NOT NULL',
        variables: <Variable<Object>>[Variable<String>(entityId)],
        updates: <TableInfo<Table, Object?>>{table},
        updateKind: UpdateKind.update,
      );
      if (affected > 0) {
        await _trace(
          entityType: entityType,
          entityId: entityId,
          operation: 'restore',
          actorUserId: actorUserId,
          actorRole: actorRole,
        );
      }
      return affected;
    });
  }

  TableInfo<Table, Object?> _tableOf(String entityType) => switch (entityType) {
        'member' => membersTable,
        'family' => familiesTable,
        'department' => departmentsTable,
        'membership' => membershipsTable,
        'donation' => donationsTable,
        'transaction' => financialTransactionsTable,
        _ => throw ArgumentError.value(entityType, 'entityType'),
      };

  Future<void> _checkDepartmentNameFree(String departmentId) async {
    final DepartmentModel? department = await getDepartmentById(departmentId);
    if (department == null) return;
    final String name = department.name.toLowerCase().trim();
    final List<DepartmentModel> active = await getActiveDepartments();
    if (active.any((DepartmentModel d) => d.name.toLowerCase().trim() == name)) {
      throw StateError('department_name_duplicate');
    }
  }

  Future<void> _checkDonationStillFree(String transactionId) async {
    final row = await (select(financialTransactionsTable)
          ..where((t) => t.id.equals(transactionId)))
        .getSingleOrNull();
    if (row?.sourceDonationId == null) return;
    await _checkLinkedDonation(_toTransactionModel(row!));
  }

  /// File de synchronisation et journal d'audit d'une même écriture.
  Future<void> _trace({
    required String entityType,
    required String entityId,
    required String operation,
    String? actorUserId,
    String? actorRole,
    Map<String, dynamic>? summary,
  }) async {
    await _enqueue(
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payloadJson: jsonEncode(<String, dynamic>{'id': entityId}),
    );
    await _recordAudit(
      entityType: entityType,
      entityId: entityId,
      action: operation,
      actorUserId: actorUserId,
      actorRole: actorRole,
      summary: summary,
    );
  }

  // ---------------------------------------------------------------------------
  // Membres des départements
  // ---------------------------------------------------------------------------

  Future<List<MembershipModel>> getActiveMemberships() async {
    final rows = await (select(membershipsTable)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    return <MembershipModel>[
      for (final row in rows)
        MembershipModel(
          id: row.id,
          departmentId: row.departmentId,
          memberId: row.memberId,
        ),
    ];
  }

  /// Ajoute un membre à un département ; sans effet s'il y est déjà.
  Future<void> addMembership({
    required String departmentId,
    required String memberId,
    String? actorUserId,
    String? actorRole,
  }) {
    return transaction(() async {
      final existing = await (select(membershipsTable)
            ..where((t) =>
                t.departmentId.equals(departmentId) &
                t.memberId.equals(memberId))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();
      if (existing.any((row) => row.deletedAt == null)) return;
      if (existing.isNotEmpty) {
        await restoreEntity(
          'membership',
          existing.first.id,
          actorUserId: actorUserId,
          actorRole: actorRole,
        );
        return;
      }
      final String id = newUuid();
      await into(membershipsTable).insert(
        MembershipsTableCompanion.insert(
          id: id,
          departmentId: departmentId,
          memberId: memberId,
          createdAt: DateTime.now().toUtc(),
        ),
      );
      await _trace(
        entityType: 'membership',
        entityId: id,
        operation: 'create',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{
          'department_id': departmentId,
          'member_id': memberId,
        },
      );
    });
  }

  Future<void> removeMembership(
    String membershipId, {
    String? actorUserId,
    String? actorRole,
  }) {
    return transaction(() async {
      final int affected = await (update(membershipsTable)
            ..where((t) => t.id.equals(membershipId) & t.deletedAt.isNull()))
          .write(MembershipsTableCompanion(
        deletedAt: Value<DateTime?>(DateTime.now().toUtc()),
      ));
      if (affected == 0) return;
      await _trace(
        entityType: 'membership',
        entityId: membershipId,
        operation: 'soft_delete',
        actorUserId: actorUserId,
        actorRole: actorRole,
      );
    });
  }

  Future<int> pendingSyncCount() async {
    final rows = await select(syncQueueTable).get();
    return rows.length;
  }

  // ---------------------------------------------------------------------------
  // Familles (offline-first)
  // ---------------------------------------------------------------------------

  Future<List<FamiliesTableData>> getActiveFamilies() {
    return (select(familiesTable)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  Future<List<FamiliesTableData>> getDeletedFamilies() {
    return (select(familiesTable)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]))
        .get();
  }

  Future<void> upsertFamilyOffline({
    required String id,
    required String name,
    String? address,
    String? headMemberId,
    String? campusId,
    required String operation, // create|update
    String? actorUserId,
    String? actorRole,
  }) async {
    final now = DateTime.now().toUtc();
    await transaction(() async {
      final existing = await (select(familiesTable)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      await into(familiesTable).insertOnConflictUpdate(
        FamiliesTableCompanion(
          id: Value<String>(id),
          name: Value<String>(name.trim()),
          address: Value<String?>(address?.trim().isEmpty == true ? null : address?.trim()),
          headMemberId: Value<String?>(headMemberId),
          campusId: Value<String?>(campusId),
          createdAt: Value<DateTime?>(existing?.createdAt ?? now),
          updatedAt: Value<DateTime?>(now),
          deletedAt: const Value<DateTime?>(null),
        ),
      );
      final payload = <String, dynamic>{
        'id': id,
        'name': name.trim(),
        'address': (address ?? '').trim().isEmpty ? null : address?.trim(),
        'head_member_id': headMemberId,
        'campus_id': campusId,
        'updated_at': now.toIso8601String(),
      };
      await _enqueue(
        entityType: 'family',
        entityId: id,
        operation: operation,
        payloadJson: jsonEncode(payload),
      );
      await _recordAudit(
        entityType: 'family',
        entityId: id,
        action: operation == 'create' ? 'create' : 'update',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{'name': name.trim()},
      );
    });
  }

  Future<int> softDeleteFamily(
    String familyId, {
    DateTime? at,
    String? actorUserId,
    String? actorRole,
  }) async {
    final deletedAt = at ?? DateTime.now().toUtc();
    return transaction(() async {
      final affected = await (update(familiesTable)
            ..where((t) => t.id.equals(familyId) & t.deletedAt.isNull()))
          .write(FamiliesTableCompanion(
        deletedAt: Value<DateTime>(deletedAt),
        updatedAt: Value<DateTime>(deletedAt),
      ));
      if (affected > 0) {
        await _enqueue(
          entityType: 'family',
          entityId: familyId,
          operation: 'soft_delete',
          payloadJson: jsonEncode(<String, dynamic>{
            'id': familyId,
            'deleted_at': deletedAt.toIso8601String(),
          }),
        );
        await _recordAudit(
          entityType: 'family',
          entityId: familyId,
          action: 'soft_delete',
          actorUserId: actorUserId,
          actorRole: actorRole,
          summary: const <String, dynamic>{'soft_deleted': true},
        );
      }
      return affected;
    });
  }

  // ---------------------------------------------------------------------------
  // Departements
  // ---------------------------------------------------------------------------

  Future<List<DepartmentModel>> getActiveDepartments() async {
    final rows = await (select(departmentsTable)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    return rows.map(_toDepartmentModel).toList(growable: false);
  }

  /// Départements archivés (suppression logique), pour l'historique et la supervision.
  Future<List<DepartmentModel>> getArchivedDepartments() async {
    final rows = await (select(departmentsTable)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    return rows.map(_toDepartmentModel).toList(growable: false);
  }

  Future<DepartmentModel?> getDepartmentById(String id) async {
    final row = await (select(departmentsTable)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toDepartmentModel(row);
  }

  Future<DepartmentModel> upsertDepartmentOffline(
    DepartmentModel department, {
    required String operation, // create|update
    String? actorUserId,
    String? actorRole,
  }) {
    return transaction(() async {
      // unicite nom (insensible a la casse) parmi actifs
      final existing = await (select(departmentsTable)
            ..where((t) => t.deletedAt.isNull()))
          .get();
      final dup = existing.any((d) =>
          d.id != department.id &&
          d.name.toLowerCase().trim() == department.name.toLowerCase().trim());
      if (dup) {
        throw StateError('department_name_duplicate');
      }
      await into(departmentsTable)
          .insertOnConflictUpdate(_departmentCompanion(department, isSynced: false));
      await _enqueue(
        entityType: 'department',
        entityId: department.id,
        operation: operation,
        payloadJson: jsonEncode(department.toJson()),
      );
      await _recordAudit(
        entityType: 'department',
        entityId: department.id,
        action: operation == 'create' ? 'create' : 'update',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{
          'name': department.name,
          'is_active': department.isActive,
          'has_leader': department.leaderUserId != null || department.leaderMemberId != null,
        },
      );
      return department.copyWith(isSynced: false);
    });
  }

  Future<int> softDeleteDepartment(
    String departmentId, {
    DateTime? at,
    String? actorUserId,
    String? actorRole,
  }) {
    final deletedAt = at ?? DateTime.now();
    return transaction(() async {
      final affected = await (update(departmentsTable)
            ..where((t) => t.id.equals(departmentId) & t.deletedAt.isNull()))
          .write(DepartmentsTableCompanion(
        deletedAt: Value<DateTime>(deletedAt),
        isActive: const Value<bool>(false),
        isSynced: const Value<bool>(false),
      ));
      if (affected > 0) {
        await _enqueue(
          entityType: 'department',
          entityId: departmentId,
          operation: 'soft_delete',
          payloadJson: jsonEncode(<String, dynamic>{
            'id': departmentId,
            'deleted_at': deletedAt.toUtc().toIso8601String(),
          }),
        );
        await _recordAudit(
          entityType: 'department',
          entityId: departmentId,
          action: 'soft_delete',
          actorUserId: actorUserId,
          actorRole: actorRole,
          summary: const <String, dynamic>{'archived': true},
        );
      }
      return affected;
    });
  }

  Future<void> setDepartmentLeader({
    required String departmentId,
    String? leaderMemberId,
    String? leaderUserId,
    String? actorUserId,
    String? actorRole,
  }) async {
    await transaction(() async {
      final row = await getDepartmentById(departmentId);
      if (row == null || row.isDeleted) throw StateError('department_not_found');
      final updated = row.copyWith(
        leaderMemberId: leaderMemberId,
        leaderUserId: leaderUserId,
        updatedAt: DateTime.now().toUtc(),
        isSynced: false,
        clearLeaderMemberId: leaderMemberId == null,
        clearLeaderUserId: leaderUserId == null,
      );
      await into(departmentsTable)
          .insertOnConflictUpdate(_departmentCompanion(updated, isSynced: false));
      await _enqueue(
        entityType: 'department',
        entityId: departmentId,
        operation: 'update',
        payloadJson: jsonEncode(updated.toJson()),
      );
      await _recordAudit(
        entityType: 'department',
        entityId: departmentId,
        action: 'update',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{
          'leader_assigned': leaderMemberId != null || leaderUserId != null,
        },
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Dons - lecture des enregistrements actifs (deletedAt == null)
  // ---------------------------------------------------------------------------

  Future<List<DonationModel>> getActiveDonations({String? donorId}) async {
    final query = select(donationsTable)..where((t) => t.deletedAt.isNull());
    if (donorId != null) {
      query.where((t) => t.donorId.equals(donorId));
    }
    query.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(_toDonationModel).toList(growable: false);
  }

  Future<List<DonationModel>> getDeletedDonations() async {
    final rows = await (select(donationsTable)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]))
        .get();
    return rows.map(_toDonationModel).toList(growable: false);
  }

  /// Corrige un don. Un don confirmé ou échoué est verrouillé, comme sur le
  /// serveur ; le statut et le numéro de reçu ne changent jamais ici.
  Future<void> updateDonationOffline(
    DonationModel donation, {
    String? actorUserId,
    String? actorRole,
  }) {
    return transaction(() async {
      final DonationModel? existing = await getDonationById(donation.id);
      if (existing == null ||
          existing.isDeleted ||
          existing.status != DonationStatus.initie) {
        throw StateError('donation_locked');
      }
      await into(donationsTable).insertOnConflictUpdate(
        _donationCompanion(
          donation.copyWith(
            status: existing.status,
            receiptNumber: existing.receiptNumber,
            isSynced: false,
          ),
        ),
      );
      await _trace(
        entityType: 'donation',
        entityId: donation.id,
        operation: 'update',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{
          'amount_before': existing.amount,
          'amount': donation.amount,
          'currency_before': existing.currency.code,
          'currency': donation.currency.code,
          'type': donation.type.code,
        },
      );
    });
  }

  Future<DonationModel?> getDonationById(String donationId) async {
    final row = await (select(donationsTable)
          ..where((t) => t.id.equals(donationId)))
        .getSingleOrNull();
    return row == null ? null : _toDonationModel(row);
  }

  /// Enregistre un don hors ligne puis l'ajoute a la file de synchronisation.
  ///
  /// Le statut est **toujours** force a `initie` : `confirme` est reserve aux
  /// webhooks serveur, aucune soumission client ne peut l'obtenir.
  Future<DonationModel> saveDonationOffline(
    DonationModel donation, {
    String? actorUserId,
    String? actorRole,
  }) {
    final DonationModel queued = donation.copyWith(
      status: DonationStatus.initie,
      isSynced: false,
    );
    return transaction(() async {
      await into(donationsTable)
          .insertOnConflictUpdate(_donationCompanion(queued));
      await _enqueue(
        entityType: 'donation',
        entityId: queued.id,
        operation: 'create',
        payloadJson: jsonEncode(queued.toJson()),
      );
      await _recordAudit(
        entityType: 'donation',
        entityId: queued.id,
        action: 'create',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{
          'type': queued.type.code,
          'currency': queued.currency.code,
          'amount': queued.amount,
          'status': queued.status.code,
          'anonymous': queued.donorId == null,
        },
      );
      return queued;
    });
  }

  /// Marque un don comme accepte par le serveur (numero de recu eventuel)
  /// et purge l'entree correspondante de la file de synchronisation.
  Future<void> markDonationSynced({
    required String donationId,
    String? receiptNumber,
  }) async {
    await transaction(() async {
      final companion = DonationsTableCompanion(
        isSynced: const Value<bool>(true),
      ).copyWith(
        receiptNumber:
            receiptNumber == null ? null : Value<String?>(receiptNumber),
      );
      await (update(donationsTable)..where((t) => t.id.equals(donationId)))
          .write(companion);
      await _dequeue(
        entityType: 'donation',
        entityId: donationId,
        operation: 'create',
      );
    });
  }

  /// Pipeline serveur uniquement (webhook de confirmation de paiement).
  /// C'est le seul point d'entree autorise vers le statut `confirme`.
  Future<void> applyServerConfirmation({
    required String donationId,
    String? receiptNumber,
  }) async {
    await transaction(() async {
      final companion = DonationsTableCompanion(
        status: Value<String>(DonationStatus.confirme.code),
        isSynced: const Value<bool>(true),
      ).copyWith(
        receiptNumber:
            receiptNumber == null ? null : Value<String?>(receiptNumber),
      );
      await (update(donationsTable)..where((t) => t.id.equals(donationId)))
          .write(companion);
      await _dequeue(
        entityType: 'donation',
        entityId: donationId,
        operation: 'create',
      );
      await _recordAudit(
        entityType: 'donation',
        entityId: donationId,
        action: 'update',
        actorRole: 'server',
        summary: <String, dynamic>{
          'status': DonationStatus.confirme.code,
          'has_receipt': receiptNumber != null && receiptNumber.isNotEmpty,
        },
      );
    });
  }

  /// Suppression **logique** d'un don : `UPDATE deleted_at`, jamais de `DELETE`.
  Future<int> softDeleteDonation(
    String donationId, {
    DateTime? at,
    String? actorUserId,
    String? actorRole,
  }) {
    final DateTime deletedAt = at ?? DateTime.now();
    return transaction(() async {
      final int affected = await (update(donationsTable)
            ..where((t) => t.id.equals(donationId) & t.deletedAt.isNull()))
          .write(
        DonationsTableCompanion(
          deletedAt: Value<DateTime>(deletedAt),
          isSynced: const Value<bool>(false),
        ),
      );
      if (affected > 0) {
        await _enqueue(
          entityType: 'donation',
          entityId: donationId,
          operation: 'soft_delete',
          payloadJson: jsonEncode(<String, dynamic>{
            'id': donationId,
            'deleted_at': deletedAt.toUtc().toIso8601String(),
          }),
        );
        await _recordAudit(
          entityType: 'donation',
          entityId: donationId,
          action: 'soft_delete',
          actorUserId: actorUserId,
          actorRole: actorRole,
          summary: const <String, dynamic>{'soft_deleted': true},
        );
      }
      return affected;
    });
  }

  // ---------------------------------------------------------------------------
  // Operations de tresorerie
  // ---------------------------------------------------------------------------

  Future<List<FinancialTransactionModel>> getActiveTransactions() async {
    final query = select(financialTransactionsTable)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(_toTransactionModel).toList(growable: false);
  }

  Future<List<FinancialTransactionModel>> getDeletedTransactions() async {
    final rows = await (select(financialTransactionsTable)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]))
        .get();
    return rows.map(_toTransactionModel).toList(growable: false);
  }

  /// Garde-fous regle monetaire: lien entree -> don confirme, unique.
  Future<void> _checkLinkedDonation(FinancialTransactionModel entry) async {
    if (entry.sourceDonationId != null && entry.sourceDonationId!.isNotEmpty) {
      if (entry.direction != TransactionDirection.entree) {
        throw StateError('only_entry_can_be_linked');
      }
      final don = await (select(donationsTable)
            ..where((t) => t.id.equals(entry.sourceDonationId!)))
          .getSingleOrNull();
      if (don == null || don.deletedAt != null || don.status != 'confirme') {
        throw StateError('donation_must_be_confirmed');
      }
      final existing = await (select(financialTransactionsTable)
            ..where((t) =>
                t.sourceDonationId.equals(entry.sourceDonationId!) &
                t.deletedAt.isNull()))
          .get();
      final conflict = existing.any((e) => e.id != entry.id);
      if (conflict) {
        throw StateError('donation_already_linked');
      }
    }
  }

  /// Corrige une opération ; l'ancien montant reste dans le journal d'audit.
  Future<void> updateTransactionOffline(
    FinancialTransactionModel entry, {
    String? actorUserId,
    String? actorRole,
  }) {
    return transaction(() async {
      final row = await (select(financialTransactionsTable)
            ..where((t) => t.id.equals(entry.id)))
          .getSingleOrNull();
      if (row == null || row.deletedAt != null) {
        throw StateError('transaction_not_found');
      }
      await _checkLinkedDonation(entry);
      await into(financialTransactionsTable).insertOnConflictUpdate(
        _transactionCompanion(entry.copyWith(isSynced: false)),
      );
      await _trace(
        entityType: 'transaction',
        entityId: entry.id,
        operation: 'update',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{
          'direction_before': row.direction,
          'direction': entry.direction.code,
          'amount_before': row.amount,
          'amount': entry.amount,
          'currency_before': row.currency,
          'currency': entry.currency.code,
          'category': entry.category,
        },
      );
    });
  }

  Future<FinancialTransactionModel> saveTransactionOffline(
    FinancialTransactionModel entry, {
    String? actorUserId,
    String? actorRole,
  }) {
    return transaction(() async {
      await _checkLinkedDonation(entry);

      await into(financialTransactionsTable)
          .insertOnConflictUpdate(_transactionCompanion(entry));
      await _enqueue(
        entityType: 'transaction',
        entityId: entry.id,
        operation: 'create',
        payloadJson: jsonEncode(entry.toJson()),
      );
      await _recordAudit(
        entityType: 'transaction',
        entityId: entry.id,
        action: 'create',
        actorUserId: actorUserId ?? entry.recordedByUserId,
        actorRole: actorRole,
        summary: <String, dynamic>{
          'direction': entry.direction.code,
          'category': entry.category,
          'currency': entry.currency.code,
          'amount': entry.amount,
          'linked_to_donation': entry.sourceDonationId != null,
        },
      );
      return entry;
    });
  }

  Future<void> markTransactionSynced(String transactionId) async {
    await transaction(() async {
      await (update(financialTransactionsTable)
            ..where((t) => t.id.equals(transactionId)))
          .write(
        const FinancialTransactionsTableCompanion(
          isSynced: Value<bool>(true),
        ),
      );
      await _dequeue(
        entityType: 'transaction',
        entityId: transactionId,
        operation: 'create',
      );
    });
  }

  Future<void> linkDonationToTransaction({
    required String transactionId,
    required String donationId,
    String? actorUserId,
    String? actorRole,
  }) async {
    await transaction(() async {
      final tx = await (select(financialTransactionsTable)
            ..where((t) => t.id.equals(transactionId)))
          .getSingleOrNull();
      if (tx == null || tx.deletedAt != null) throw StateError('transaction_not_found');
      if (tx.direction != 'entree') throw StateError('only_entry_can_be_linked');
      if (tx.sourceDonationId != null && tx.sourceDonationId!.isNotEmpty) {
        throw StateError('source_donation_immutable');
      }
      final don = await (select(donationsTable)..where((t) => t.id.equals(donationId)))
          .getSingleOrNull();
      if (don == null || don.deletedAt != null || don.status != 'confirme') {
        throw StateError('donation_must_be_confirmed');
      }
      final existing = await (select(financialTransactionsTable)
            ..where((t) => t.sourceDonationId.equals(donationId) & t.deletedAt.isNull()))
          .get();
      if (existing.isNotEmpty) throw StateError('donation_already_linked');
      await (update(financialTransactionsTable)
            ..where((t) => t.id.equals(transactionId)))
          .write(FinancialTransactionsTableCompanion(
        sourceDonationId: Value<String?>(donationId),
        isSynced: const Value<bool>(false),
      ));
      await _enqueue(
        entityType: 'transaction',
        entityId: transactionId,
        operation: 'update',
        payloadJson: jsonEncode(<String, dynamic>{
          'id': transactionId,
          'source_donation_id': donationId,
        }),
      );
      await _recordAudit(
        entityType: 'transaction',
        entityId: transactionId,
        action: 'update',
        actorUserId: actorUserId,
        actorRole: actorRole,
        summary: const <String, dynamic>{'linked_donation': true},
      );
    });
  }

  /// Suppression **logique** d'une operation comptable.
  Future<int> softDeleteTransaction(
    String transactionId, {
    DateTime? at,
    String? actorUserId,
    String? actorRole,
  }) {
    final DateTime deletedAt = at ?? DateTime.now();
    return transaction(() async {
      final int affected = await (update(financialTransactionsTable)
            ..where((t) => t.id.equals(transactionId) & t.deletedAt.isNull()))
          .write(
        FinancialTransactionsTableCompanion(
          deletedAt: Value<DateTime>(deletedAt),
          isSynced: const Value<bool>(false),
        ),
      );
      if (affected > 0) {
        await _enqueue(
          entityType: 'transaction',
          entityId: transactionId,
          operation: 'soft_delete',
          payloadJson: jsonEncode(<String, dynamic>{
            'id': transactionId,
            'deleted_at': deletedAt.toUtc().toIso8601String(),
          }),
        );
        await _recordAudit(
          entityType: 'transaction',
          entityId: transactionId,
          action: 'soft_delete',
          actorUserId: actorUserId,
          actorRole: actorRole,
          summary: const <String, dynamic>{'soft_deleted': true},
        );
      }
      return affected;
    });
  }

  // ---------------------------------------------------------------------------
  // File de synchronisation
  // ---------------------------------------------------------------------------

  Future<void> _enqueue({
    required String entityType,
    required String entityId,
    required String operation,
    required String payloadJson,
  }) async {
    await into(syncQueueTable).insert(
      SyncQueueTableCompanion.insert(
        entityType: entityType,
        entityId: entityId,
        operation: operation,
        payloadJson: payloadJson,
      ),
    );
  }

  /// Purge d'un message de la file de synchronisation (transport uniquement :
  /// aucune donnee financiere n'est supprimee ici).
  Future<void> _dequeue({
    required String entityType,
    required String entityId,
    required String operation,
  }) async {
    await (delete(syncQueueTable)
          ..where((t) =>
              t.entityType.equals(entityType) &
              t.entityId.equals(entityId) &
              t.operation.equals(operation)))
        .go();
  }
}

DonationModel _toDonationModel(DonationsTableData row) {
  return DonationModel(
    id: row.id,
    donorId: row.donorId,
    donorName: row.donorName,
    amount: row.amount,
    currency: CurrencyCode.fromCode(row.currency),
    type: DonationType.fromCode(row.type),
    status: DonationStatus.fromCode(row.status),
    notes: row.notes,
    receiptNumber: row.receiptNumber,
    paymentMethod: PaymentMethod.fromCode(row.paymentMethod),
    createdAt: row.createdAt,
    deletedAt: row.deletedAt,
    isSynced: row.isSynced,
  );
}

DonationsTableCompanion _donationCompanion(DonationModel donation) {
  return DonationsTableCompanion(
    id: Value<String>(donation.id),
    donorId: Value<String?>(donation.donorId),
    donorName: Value<String?>(donation.donorName),
    amount: Value<double>(donation.amount),
    currency: Value<String>(donation.currency.code),
    type: Value<String>(donation.type.code),
    status: Value<String>(donation.status.code),
    notes: Value<String?>(donation.notes),
    receiptNumber: Value<String?>(donation.receiptNumber),
    paymentMethod: Value<String?>(donation.paymentMethod?.code),
    createdAt: Value<DateTime>(donation.createdAt),
    deletedAt: Value<DateTime?>(donation.deletedAt),
    isSynced: Value<bool>(donation.isSynced),
  );
}

FinancialTransactionModel _toTransactionModel(
  FinancialTransactionsTableData row,
) {
  return FinancialTransactionModel(
    id: row.id,
    direction: TransactionDirection.fromCode(row.direction),
    category: row.category,
    amount: row.amount,
    currency: CurrencyCode.fromCode(row.currency),
    description: row.description,
    reference: row.reference,
    sourceDonationId: row.sourceDonationId,
    departmentId: row.departmentId,
    projectLabel: row.projectLabel,
    recordedByUserId: row.recordedByUserId,
    createdAt: row.createdAt,
    deletedAt: row.deletedAt,
    isSynced: row.isSynced,
  );
}

FinancialTransactionsTableCompanion _transactionCompanion(
  FinancialTransactionModel entry,
) {
  return FinancialTransactionsTableCompanion(
    id: Value<String>(entry.id),
    direction: Value<String>(entry.direction.code),
    category: Value<String>(entry.category),
    amount: Value<double>(entry.amount),
    currency: Value<String>(entry.currency.code),
    description: Value<String>(entry.description),
    reference: Value<String?>(entry.reference),
    sourceDonationId: Value<String?>(entry.sourceDonationId),
    departmentId: Value<String?>(entry.departmentId),
    projectLabel: Value<String?>(entry.projectLabel),
    recordedByUserId: Value<String>(entry.recordedByUserId),
    createdAt: Value<DateTime>(entry.createdAt),
    deletedAt: Value<DateTime?>(entry.deletedAt),
    isSynced: Value<bool>(entry.isSynced),
  );
}

DepartmentModel _toDepartmentModel(DepartmentsTableData row) {
  return DepartmentModel(
    id: row.id,
    name: row.name,
    description: row.description,
    leaderMemberId: row.leaderMemberId,
    leaderUserId: row.leaderUserId,
    isActive: row.isActive,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
    isSynced: row.isSynced,
  );
}

DepartmentsTableCompanion _departmentCompanion(
  DepartmentModel d, {
  required bool isSynced,
}) {
  return DepartmentsTableCompanion(
    id: Value<String>(d.id),
    name: Value<String>(d.name),
    description: Value<String?>(d.description),
    leaderMemberId: Value<String?>(d.leaderMemberId),
    leaderUserId: Value<String?>(d.leaderUserId),
    isActive: Value<bool>(d.isActive),
    createdAt: Value<DateTime>(d.createdAt),
    updatedAt: Value<DateTime?>(d.updatedAt),
    deletedAt: Value<DateTime?>(d.deletedAt),
    isSynced: Value<bool>(isSynced),
  );
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Se déclenche à chaque écriture locale : un écran qui l'observe se recalcule.
final databaseChangesProvider = StreamProvider<Object>((ref) {
  int revision = 0;
  return ref.watch(appDatabaseProvider).tableUpdates().map((_) => ++revision);
});
