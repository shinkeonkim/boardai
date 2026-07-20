import 'dart:convert';

import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:drift/drift.dart';

import 'drift_session_database.dart';

class DriftSessionStore implements SessionStore {
  DriftSessionStore(this.db);

  final SessionDatabase db;

  @override
  Future<List<SessionRecord>> listActive() async {
    final rows = await (db.select(db.sessions)
          ..where((s) => s.status.isIn(<String>['active', 'paused']))
          ..orderBy(<OrderClauseGenerator<$SessionsTable>>[
            (s) => OrderingTerm.desc(s.updatedAt)
          ]))
        .get();
    final results = <SessionRecord>[];
    for (final row in rows) {
      results.add(await _hydrate(row));
    }
    return results;
  }

  @override
  Future<SessionRecord?> read(String sessionId) async {
    final row = await (db.select(db.sessions)
          ..where((s) => s.id.equals(sessionId)))
        .getSingleOrNull();
    if (row == null) return null;
    return _hydrate(row);
  }

  @override
  Future<void> upsert(SessionRecord record) async {
    await db.into(db.sessions).insertOnConflictUpdate(
          SessionsCompanion(
            id: Value(record.id),
            gameId: Value(record.config.gameId),
            gameVersion: Value(record.config.gameVersion),
            createdAt: Value(record.createdAt),
            updatedAt: Value(record.updatedAt),
            status: Value(_statusToString(record.status)),
            configJson: Value(jsonEncode(record.config.toJson())),
          ),
        );

    final snapshotJson = record.snapshotJson;
    final snapshotSeq = record.snapshotSeq;
    if (snapshotJson != null && snapshotSeq != null) {
      await db.into(db.sessionSnapshots).insertOnConflictUpdate(
            SessionSnapshotsCompanion(
              sessionId: Value(record.id),
              seq: Value(snapshotSeq),
              stateJson: Value(snapshotJson),
              updatedAt: Value(record.updatedAt),
            ),
          );
    }
  }

  @override
  Future<void> appendEvent(JournalEvent event) async {
    await db.into(db.sessionEvents).insert(
          SessionEventsCompanion(
            sessionId: Value(event.sessionId),
            seq: Value(event.seq),
            ts: Value(event.timestamp),
            type: Value(event.type),
            payloadJson: Value(jsonEncode(event.payload)),
            stateHash: Value(event.stateHash),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  @override
  Future<List<JournalEvent>> readEvents(String sessionId,
      {int fromSeq = 0}) async {
    final rows = await (db.select(db.sessionEvents)
          ..where((e) =>
              e.sessionId.equals(sessionId) &
              e.seq.isBiggerOrEqualValue(fromSeq))
          ..orderBy(<OrderClauseGenerator<$SessionEventsTable>>[
            (e) => OrderingTerm.asc(e.seq)
          ]))
        .get();
    return rows
        .map(
          (row) => JournalEvent(
            sessionId: row.sessionId,
            seq: row.seq,
            type: row.type,
            timestamp: row.ts,
            payload: jsonDecode(row.payloadJson) as Map<String, Object?>,
            stateHash: row.stateHash,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> delete(String sessionId) async {
    await (db.delete(db.sessions)..where((s) => s.id.equals(sessionId))).go();
  }

  @override
  Future<void> close() => db.close();

  Future<SessionRecord> _hydrate(Session row) async {
    final snapshot = await (db.select(db.sessionSnapshots)
          ..where((s) => s.sessionId.equals(row.id)))
        .getSingleOrNull();
    final configMap = jsonDecode(row.configJson) as Map<String, Object?>;
    final config = _sessionConfigFromJson(configMap);
    return SessionRecord(
      id: row.id,
      config: config,
      status: _statusFromString(row.status),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      snapshotJson: snapshot?.stateJson,
      snapshotSeq: snapshot?.seq,
    );
  }

  static SessionConfig _sessionConfigFromJson(Map<String, Object?> json) {
    final rawSeats =
        (json['seats'] as List<Object?>).cast<Map<String, Object?>>();
    return SessionConfig(
      gameId: json['gameId']! as String,
      gameVersion: json['gameVersion']! as String,
      tutorialMode: (json['tutorialMode'] as bool?) ?? false,
      seed: json['seed'] as int?,
      seats: rawSeats
          .map(
            (m) => SeatAssignment(
              seat: m['seat']! as String,
              kind: m['kind']! as String,
              personality: m['personality'] as String?,
              difficulty: m['difficulty'] as String?,
              displayName: m['displayName'] as String?,
            ),
          )
          .toList(growable: false),
    );
  }

  static String _statusToString(SessionStatus status) => switch (status) {
        SessionStatus.active => 'active',
        SessionStatus.paused => 'paused',
        SessionStatus.ended => 'ended',
        SessionStatus.abandoned => 'abandoned',
      };

  static SessionStatus _statusFromString(String raw) => switch (raw) {
        'active' => SessionStatus.active,
        'paused' => SessionStatus.paused,
        'ended' => SessionStatus.ended,
        _ => SessionStatus.abandoned,
      };
}
