import 'package:drift/drift.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';

/// Fiche modifiée localement, à envoyer au serveur dans son état actuel.
class PendingEntity {
  PendingEntity({
    required this.entityType,
    required this.entityId,
    required this.queueIds,
    required this.operations,
    required this.payload,
  });

  final String entityType;
  final String entityId;

  /// Lignes de la file couvertes par cet envoi.
  final List<int> queueIds;

  /// `create`, `update`, `restore` et/ou `soft_delete`, dans l'ordre d'envoi.
  final List<String> operations;
  final Map<String, dynamic> payload;
}

/// Accès à la file de synchronisation et au cache local.
extension SyncStore on AppDatabase {
  /// Numéro de la plus récente écriture jamais tentée (hors refus du serveur).
  Stream<int?> watchNewestUnsent() {
    final Expression<int> newest = syncQueueTable.id.max();
    final query = selectOnly(syncQueueTable)
      ..addColumns(<Expression<Object>>[newest])
      ..where(syncQueueTable.lastError.isNull());
    return query.map((TypedResult row) => row.read(newest)).watchSingle();
  }

  Future<List<PendingEntity>> pendingEntities() async {
    final List<SyncQueueTableData> rows = await (select(syncQueueTable)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final Map<(String, String), List<SyncQueueTableData>> grouped =
        <(String, String), List<SyncQueueTableData>>{};
    for (final SyncQueueTableData row in rows) {
      grouped
          .putIfAbsent(
            (row.entityType, row.entityId),
            () => <SyncQueueTableData>[],
          )
          .add(row);
    }

    final List<PendingEntity> pending = <PendingEntity>[];
    for (final MapEntry<(String, String), List<SyncQueueTableData>> entry
        in grouped.entries) {
      final (String type, String id) = entry.key;
      final Map<String, dynamic>? row = await _payloadOf(type, id);
      if (row == null) continue;
      // L'état actuel fait foi : la file peut contenir suppression et retour.
      final bool deleted = row['deleted_at'] != null;
      final Map<String, dynamic> payload = <String, dynamic>{...row}
        ..remove('deleted_at');
      final Set<String> queued =
          entry.value.map((SyncQueueTableData r) => r.operation).toSet();
      pending.add(
        PendingEntity(
          entityType: type,
          entityId: id,
          queueIds: entry.value.map((SyncQueueTableData r) => r.id).toList(),
          operations: <String>[
            if (queued.contains('create'))
              'create'
            else if (!deleted)
              queued.contains('restore') ? 'restore' : 'update',
            if (deleted) 'soft_delete',
          ],
          payload: payload,
        ),
      );
    }
    return pending;
  }

  /// L'écriture est traitée : elle quitte la file.
  Future<void> completePending(PendingEntity entity) async {
    await transaction(() async {
      await (delete(syncQueueTable)..where((t) => t.id.isIn(entity.queueIds)))
          .go();
      if (await _hasPending(entity.entityType, entity.entityId)) return;
      const Value<bool> synced = Value<bool>(true);
      switch (entity.entityType) {
        case 'department':
          await (update(departmentsTable)
                ..where((t) => t.id.equals(entity.entityId)))
              .write(const DepartmentsTableCompanion(isSynced: synced));
        case 'donation':
          await (update(donationsTable)
                ..where((t) => t.id.equals(entity.entityId)))
              .write(const DonationsTableCompanion(isSynced: synced));
        case 'transaction':
          await (update(financialTransactionsTable)
                ..where((t) => t.id.equals(entity.entityId)))
              .write(
            const FinancialTransactionsTableCompanion(isSynced: synced),
          );
      }
    });
  }

  /// Refus du serveur : l'écriture reste en file avec son motif.
  Future<void> rejectPending(PendingEntity entity, String reason) {
    return (update(syncQueueTable)..where((t) => t.id.isIn(entity.queueIds)))
        .write(SyncQueueTableCompanion(lastError: Value<String?>(reason)));
  }

  /// Motifs de refus, un par fiche concernée.
  Future<List<String>> rejectionReasons() async {
    final List<SyncQueueTableData> rows = await (select(syncQueueTable)
          ..where((t) => t.lastError.isNotNull())
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    return <(String, String), String>{
      for (final SyncQueueTableData row in rows)
        (row.entityType, row.entityId): row.lastError!,
    }.values.toList(growable: false);
  }

  Future<String?> lastSyncAt(String userKey) async {
    final SyncStateTableData? row = await (select(syncStateTable)
          ..where((t) => t.userKey.equals(userKey)))
        .getSingleOrNull();
    return row?.lastSyncAt;
  }

  Future<void> saveLastSyncAt(String userKey, String serverTime) {
    return into(syncStateTable).insertOnConflictUpdate(
      SyncStateTableCompanion.insert(userKey: userKey, lastSyncAt: serverTime),
    );
  }

  /// Copie les fiches du serveur dans le cache. Une fiche encore en file garde
  /// sa version locale. Renvoie `false` si au moins une fiche a été ignorée.
  Future<bool> applyServerChanges(Map<String, dynamic> changes) {
    return transaction(() async {
      bool complete = true;
      for (final MapEntry<String, dynamic> entry in changes.entries) {
        for (final Map<String, dynamic> json
            in (entry.value as List<dynamic>).cast<Map<String, dynamic>>()) {
          if (await _hasPending(entry.key, json['id'] as String)) {
            complete = false;
            continue;
          }
          await _upsertFromServer(entry.key, json);
        }
      }
      return complete;
    });
  }

  Future<bool> _hasPending(String entityType, String entityId) async {
    final List<SyncQueueTableData> rows = await (select(syncQueueTable)
          ..where((t) =>
              t.entityType.equals(entityType) & t.entityId.equals(entityId))
          ..limit(1))
        .get();
    return rows.isNotEmpty;
  }

  Future<Map<String, dynamic>?> _payloadOf(String type, String id) async {
    switch (type) {
      case 'member':
        final MembersTableData? row = await getMemberById(id);
        if (row == null) return null;
        return <String, dynamic>{
          'family_id': row.familyId,
          'first_name': row.firstName,
          'last_name': row.lastName,
          'phone_number': row.phoneNumber,
          'email': row.email,
          'date_of_birth': _dateOnly(row.dateOfBirth),
          'marriage_date': _dateOnly(row.marriageDate),
          'status': row.status,
          'photo_url': row.photoUrl,
          'campus_id': row.campusId,
          'deleted_at': row.deletedAt,
        };
      case 'family':
        final FamiliesTableData? row = await (select(familiesTable)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (row == null) return null;
        return <String, dynamic>{
          'name': row.name,
          'head_member_id': row.headMemberId,
          'address': row.address,
          'campus_id': row.campusId,
          'deleted_at': row.deletedAt,
        };
      case 'department':
        return (await getDepartmentById(id))?.toJson();
      case 'membership':
        final MembershipsTableData? row = await (select(membershipsTable)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (row == null) return null;
        return <String, dynamic>{
          'group_id': row.departmentId,
          'member_id': row.memberId,
          'deleted_at': row.deletedAt,
        };
      case 'donation':
        final DonationModel? donation = await getDonationById(id);
        if (donation == null) return null;
        return <String, dynamic>{
          ...donation.toJson(),
          'amount': donation.amount.toStringAsFixed(2),
          'type': donation.type == DonationType.donProjet
              ? 'projet'
              : donation.type.code,
        };
      case 'transaction':
        final FinancialTransactionsTableData? row =
            await (select(financialTransactionsTable)
                  ..where((t) => t.id.equals(id)))
                .getSingleOrNull();
        if (row == null) return null;
        return <String, dynamic>{
          'direction': row.direction,
          'category': row.category,
          'amount': row.amount.toStringAsFixed(2),
          'currency': row.currency,
          'description': row.description,
          'reference': row.reference,
          'source_donation_id': row.sourceDonationId,
          'department_id': row.departmentId,
          'project_label': row.projectLabel,
          'created_at': row.createdAt.toUtc().toIso8601String(),
          'deleted_at': row.deletedAt,
        };
    }
    return null;
  }

  Future<void> _upsertFromServer(String type, Map<String, dynamic> json) async {
    final Value<String> id = Value<String>(json['id'] as String);
    final DateTime createdAt = DateTime.parse(json['created_at'] as String);
    final Value<DateTime?> updatedAt =
        Value<DateTime?>(_parseDate(json['updated_at']));
    final Value<DateTime?> deletedAt =
        Value<DateTime?>(_parseDate(json['deleted_at']));
    Value<String?> text(String key) => Value<String?>(json[key] as String?);

    switch (type) {
      case 'member':
        // `departmentId` n'existe pas côté serveur : la valeur locale est gardée.
        await into(membersTable).insertOnConflictUpdate(
          MembersTableCompanion(
            id: id,
            familyId: text('family_id'),
            firstName: Value<String>(json['first_name'] as String),
            lastName: Value<String>(json['last_name'] as String),
            phoneNumber: text('phone_number'),
            email: text('email'),
            dateOfBirth: Value<DateTime?>(_parseDate(json['date_of_birth'])),
            marriageDate: Value<DateTime?>(_parseDate(json['marriage_date'])),
            status: Value<String>(json['status'] as String),
            photoUrl: text('photo_url'),
            campusId: text('campus_id'),
            createdAt: Value<DateTime?>(createdAt),
            updatedAt: updatedAt,
            deletedAt: deletedAt,
          ),
        );
      case 'family':
        await into(familiesTable).insertOnConflictUpdate(
          FamiliesTableCompanion(
            id: id,
            name: Value<String>(json['name'] as String),
            headMemberId: text('head_member_id'),
            address: text('address'),
            campusId: text('campus_id'),
            createdAt: Value<DateTime?>(createdAt),
            updatedAt: updatedAt,
            deletedAt: deletedAt,
          ),
        );
      case 'department':
        await into(departmentsTable).insertOnConflictUpdate(
          DepartmentsTableCompanion(
            id: id,
            name: Value<String>(json['name'] as String),
            description: text('description'),
            leaderMemberId: text('leader_member_id'),
            leaderUserId: text('leader_user_id'),
            isActive: Value<bool>(json['is_active'] as bool),
            createdAt: Value<DateTime>(createdAt),
            updatedAt: updatedAt,
            deletedAt: deletedAt,
            isSynced: const Value<bool>(true),
          ),
        );
      case 'membership':
        await into(membershipsTable).insertOnConflictUpdate(
          MembershipsTableCompanion(
            id: id,
            departmentId: Value<String>(json['group_id'] as String),
            memberId: Value<String>(json['member_id'] as String),
            createdAt: Value<DateTime>(createdAt),
            deletedAt: deletedAt,
          ),
        );
      case 'donation':
        await into(donationsTable).insertOnConflictUpdate(
          DonationsTableCompanion(
            id: id,
            donorId: text('donor_id'),
            donorName: text('donor_name'),
            amount: Value<double>((json['amount'] as num).toDouble()),
            currency: Value<String>(json['currency'] as String),
            type: Value<String>(
              DonationType.fromCode(json['type'] as String).code,
            ),
            status: Value<String>(json['status'] as String),
            notes: text('notes'),
            receiptNumber: text('receipt_number'),
            paymentMethod: text('payment_method'),
            createdAt: Value<DateTime>(createdAt),
            deletedAt: deletedAt,
            isSynced: const Value<bool>(true),
          ),
        );
      case 'transaction':
        await into(financialTransactionsTable).insertOnConflictUpdate(
          FinancialTransactionsTableCompanion(
            id: id,
            direction: Value<String>(json['direction'] as String),
            category: Value<String>(json['category'] as String),
            amount: Value<double>((json['amount'] as num).toDouble()),
            currency: Value<String>(json['currency'] as String),
            description: Value<String>(json['description'] as String),
            reference: text('reference'),
            recordedByUserId:
                Value<String>(json['recorded_by_user_id'] as String),
            sourceDonationId: text('source_donation_id'),
            departmentId: text('department_id'),
            projectLabel: text('project_label'),
            createdAt: Value<DateTime>(createdAt),
            deletedAt: deletedAt,
            isSynced: const Value<bool>(true),
          ),
        );
    }
  }
}

String? _dateOnly(DateTime? value) =>
    value?.toIso8601String().split('T').first;

DateTime? _parseDate(Object? raw) =>
    raw == null ? null : DateTime.parse(raw as String);
