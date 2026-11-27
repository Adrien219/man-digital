import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

@DriftDatabase(tables: [MembersTable, FamiliesTable, SyncQueueTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'man_digital_local'));

  @override
  int get schemaVersion => 1;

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
      await into(syncQueueTable).insert(
        SyncQueueTableCompanion.insert(
          entityType: 'member',
          entityId: member.id.value,
          operation: operation,
          payloadJson: payloadJson,
        ),
      );
    });
  }

  Future<int> pendingSyncCount() async {
    final rows = await select(syncQueueTable).get();
    return rows.length;
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});