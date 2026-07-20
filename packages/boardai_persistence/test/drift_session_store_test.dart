import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:boardai_persistence/boardai_persistence.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

SessionDatabase _memoryDb() => SessionDatabase(NativeDatabase.memory());

void main() {
  test('DriftSessionStore round-trips sessions, snapshots, and events',
      () async {
    final db = _memoryDb();
    final store = DriftSessionStore(db);
    final now = DateTime.utc(2026, 7, 20, 10);
    final record = SessionRecord(
      id: 's-1',
      config: const SessionConfig(
        gameId: 'splendor',
        gameVersion: '0.1.0',
        seats: [
          SeatAssignment(seat: 'N', kind: playerHuman),
          SeatAssignment(
              seat: 'E',
              kind: playerAi,
              personality: 'balanced',
              difficulty: 'medium'),
        ],
      ),
      status: SessionStatus.active,
      createdAt: now,
      updatedAt: now,
      snapshotSeq: 1,
      snapshotJson: '{"round":1}',
    );

    await store.upsert(record);
    await store.appendEvent(
      JournalEvent(
        sessionId: 's-1',
        seq: 1,
        type: EventTypes.moveApplied,
        timestamp: now,
        payload: const <String, Object?>{'op': 'take3'},
        stateHash: 'h1',
      ),
    );

    final reloaded = await store.read('s-1');
    final events = await store.readEvents('s-1');
    final active = await store.listActive();

    expect(reloaded, isNotNull);
    expect(reloaded!.config.gameId, 'splendor');
    expect(reloaded.config.seats, hasLength(2));
    expect(reloaded.snapshotSeq, 1);
    expect(reloaded.snapshotJson, contains('round'));
    expect(events.single.type, EventTypes.moveApplied);
    expect(active.single.id, 's-1');

    await store.delete('s-1');
    expect(await store.read('s-1'), isNull);
    expect(await store.readEvents('s-1'), isEmpty);

    await store.close();
  });
}
