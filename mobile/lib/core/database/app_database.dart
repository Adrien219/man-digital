import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
}

/// Dons (dîmes, offrandes, dons projet).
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

  DateTimeColumn get createdAt => dateTime()();

  /// Suppression logique — aucune suppression physique n'est autorisée.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Opérations de trésorerie (entrées / sorties de caisse ou de banque).
class FinancialTransactionsTable extends Table {
  TextColumn get id => text()();
  TextColumn get direction => text()();
  TextColumn get category => text()();
  RealColumn get amount => real()();
  TextColumn get currency => text()();
  TextColumn get description => text()();
  TextColumn get reference => text().nullable()();
  TextColumn get recordedByUserId => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: <Type>[
    MembersTable,
    FamiliesTable,
    SyncQueueTable,
    DonationsTable,
    FinancialTransactionsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'man_digital_local'));

  @override
  int get schemaVersion => 2;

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
        },
      );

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
  }) async {
    await transaction(() async {
      await into(membersTable).insertOnConflictUpdate(member);
      await _enqueue(
        entityType: 'member',
        entityId: member.id.value,
        operation: operation,
        payloadJson: payloadJson,
      );
    });
  }

  Future<int> pendingSyncCount() async {
    final rows = await select(syncQueueTable).get();
    return rows.length;
  }

  // ---------------------------------------------------------------------------
  // Dons — lecture des enregistrements actifs (deletedAt == null)
  // ---------------------------------------------------------------------------

  Future<List<DonationModel>> getActiveDonations({String? donorId}) async {
    final query = select(donationsTable)
      ..where((t) => t.deletedAt.isNull());
    if (donorId != null) {
      query.where((t) => t.donorId.equals(donorId));
    }
    query.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(_toDonationModel).toList(growable: false);
  }

  Future<DonationModel?> getDonationById(String donationId) async {
    final row = await (select(donationsTable)
          ..where((t) => t.id.equals(donationId)))
        .getSingleOrNull();
    return row == null ? null : _toDonationModel(row);
  }

  /// Enregistre un don hors ligne puis l'ajoute à la file de synchronisation.
  ///
  /// Le statut est **toujours** forcé à `initie` : `confirme` est réservé aux
  /// webhooks serveur, aucune soumission client ne peut l'obtenir.
  Future<DonationModel> saveDonationOffline(DonationModel donation) {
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
      return queued;
    });
  }

  /// Marque un don comme accepté par le serveur (numéro de reçu éventuel)
  /// et purge l'entrée correspondante de la file de synchronisation.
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

  /// ⚠️ Pipeline serveur uniquement (webhook de confirmation de paiement).
  /// C'est le seul point d'entrée autorisé vers le statut `confirme`.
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
    });
  }

  /// Suppression **logique** d'un don : `UPDATE deleted_at`, jamais de `DELETE`.
  Future<int> softDeleteDonation(String donationId, {DateTime? at}) {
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
      }
      return affected;
    });
  }

  // ---------------------------------------------------------------------------
  // Opérations de trésorerie
  // ---------------------------------------------------------------------------

  Future<List<FinancialTransactionModel>> getActiveTransactions() async {
    final query = select(financialTransactionsTable)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(_toTransactionModel).toList(growable: false);
  }

  Future<FinancialTransactionModel> saveTransactionOffline(
    FinancialTransactionModel entry,
  ) {
    return transaction(() async {
      await into(financialTransactionsTable)
          .insertOnConflictUpdate(_transactionCompanion(entry));
      await _enqueue(
        entityType: 'transaction',
        entityId: entry.id,
        operation: 'create',
        payloadJson: jsonEncode(entry.toJson()),
      );
      return entry;
    });
  }

  Future<void> markTransactionSynced(String transactionId) async {
    await transaction(() async {
      await (update(financialTransactionsTable)
            ..where((t) => t.id.equals(transactionId)))
          .write(
        FinancialTransactionsTableCompanion(
          isSynced: const Value<bool>(true),
        ),
      );
      await _dequeue(
        entityType: 'transaction',
        entityId: transactionId,
        operation: 'create',
      );
    });
  }

  /// Suppression **logique** d'une opération comptable.
  Future<int> softDeleteTransaction(
    String transactionId, {
    DateTime? at,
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
  /// aucune donnée financière n'est supprimée ici).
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
    recordedByUserId: Value<String>(entry.recordedByUserId),
    createdAt: Value<DateTime>(entry.createdAt),
    deletedAt: Value<DateTime?>(entry.deletedAt),
    isSynced: Value<bool>(entry.isSynced),
  );
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
