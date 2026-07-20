import 'package:boardai_contracts/boardai_contracts.dart';

Future<SessionStore> createSessionStore() async => _WebEphemeralStore();

class _WebEphemeralStore implements SessionStore {
  final Map<String, SessionRecord> _sessions = <String, SessionRecord>{};
  final Map<String, List<JournalEvent>> _events =
      <String, List<JournalEvent>>{};

  @override
  Future<List<SessionRecord>> listActive() async => _sessions.values
      .where((s) =>
          s.status == SessionStatus.active || s.status == SessionStatus.paused)
      .toList(growable: false);

  @override
  Future<SessionRecord?> read(String sessionId) async => _sessions[sessionId];

  @override
  Future<void> upsert(SessionRecord record) async {
    _sessions[record.id] = record;
  }

  @override
  Future<void> appendEvent(JournalEvent event) async {
    _events.putIfAbsent(event.sessionId, () => <JournalEvent>[]).add(event);
  }

  @override
  Future<List<JournalEvent>> readEvents(String sessionId,
      {int fromSeq = 0}) async {
    return (_events[sessionId] ?? const <JournalEvent>[])
        .where((e) => e.seq >= fromSeq)
        .toList(growable: false);
  }

  @override
  Future<void> delete(String sessionId) async {
    _sessions.remove(sessionId);
    _events.remove(sessionId);
  }

  @override
  Future<void> close() async {}
}
