import 'event_journal.dart';
import 'session.dart';

enum SessionStatus { active, paused, ended, abandoned }

class SessionRecord {
  const SessionRecord({
    required this.id,
    required this.config,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.snapshotJson,
    this.snapshotSeq,
  });

  final String id;
  final SessionConfig config;
  final SessionStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? snapshotJson;
  final int? snapshotSeq;
}

abstract class SessionStore {
  Future<List<SessionRecord>> listActive();

  Future<SessionRecord?> read(String sessionId);

  Future<void> upsert(SessionRecord record);

  Future<void> appendEvent(JournalEvent event);

  Future<List<JournalEvent>> readEvents(String sessionId, {int fromSeq = 0});

  Future<void> delete(String sessionId);

  Future<void> close();
}
