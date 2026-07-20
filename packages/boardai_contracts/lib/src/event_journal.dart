import 'package:meta/meta.dart';

@immutable
class JournalEvent {
  const JournalEvent({
    required this.sessionId,
    required this.seq,
    required this.type,
    required this.timestamp,
    required this.payload,
    required this.stateHash,
  });

  final String sessionId;
  final int seq;
  final String type;
  final DateTime timestamp;
  final Map<String, Object?> payload;
  final String stateHash;

  Map<String, Object?> toJson() => <String, Object?>{
        'sessionId': sessionId,
        'seq': seq,
        'type': type,
        'timestamp': timestamp.toIso8601String(),
        'payload': payload,
        'stateHash': stateHash,
      };
}

class EventTypes {
  const EventTypes._();

  static const String perceptionFrame = 'PerceptionFrame';
  static const String moveProposed = 'MoveProposed';
  static const String moveApplied = 'MoveApplied';
  static const String moveRejected = 'MoveRejected';
  static const String userAck = 'UserAck';
  static const String warning = 'Warning';
  static const String observation = 'Observation';
}
