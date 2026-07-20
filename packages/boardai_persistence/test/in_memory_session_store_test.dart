import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:boardai_persistence/boardai_persistence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('InMemorySessionStore appends and reads events', () async {
    final store = InMemorySessionStore();
    final now = DateTime.utc(2026, 7, 20);
    final record = SessionRecord(
      id: 's-1',
      config: const SessionConfig(
        gameId: 'splendor',
        gameVersion: '0.1.0',
        seats: [SeatAssignment(seat: 'N', kind: playerHuman)],
      ),
      status: SessionStatus.active,
      createdAt: now,
      updatedAt: now,
    );

    await store.upsert(record);
    await store.appendEvent(
      JournalEvent(
        sessionId: 's-1',
        seq: 1,
        type: EventTypes.moveApplied,
        timestamp: now,
        payload: const <String, Object?>{'op': 'noop'},
        stateHash: 'h',
      ),
    );

    final events = await store.readEvents('s-1');

    expect(events, hasLength(1));
    expect(events.first.type, EventTypes.moveApplied);
  });
}
