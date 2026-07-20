import 'package:drift/drift.dart';

part 'drift_session_database.g.dart';

class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get gameId => text()();
  TextColumn get gameVersion => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get status => text()();
  TextColumn get configJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class SessionEvents extends Table {
  TextColumn get sessionId =>
      text().references(Sessions, #id, onDelete: KeyAction.cascade)();
  IntColumn get seq => integer()();
  DateTimeColumn get ts => dateTime()();
  TextColumn get type => text()();
  TextColumn get payloadJson => text()();
  TextColumn get stateHash => text()();

  @override
  Set<Column<Object>> get primaryKey => {sessionId, seq};
}

class SessionSnapshots extends Table {
  TextColumn get sessionId =>
      text().references(Sessions, #id, onDelete: KeyAction.cascade)();
  IntColumn get seq => integer()();
  TextColumn get stateJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {sessionId};
}

@DriftDatabase(tables: [Sessions, SessionEvents, SessionSnapshots])
class SessionDatabase extends _$SessionDatabase {
  SessionDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (_) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
