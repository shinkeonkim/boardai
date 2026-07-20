import 'package:meta/meta.dart';

typedef SeatId = String;
typedef GameId = String;
typedef PlayerKind = String;

const String playerHuman = 'human';
const String playerAi = 'ai';

@immutable
class SeatAssignment {
  const SeatAssignment({
    required this.seat,
    required this.kind,
    this.personality,
    this.difficulty,
    this.displayName,
  });

  final SeatId seat;
  final PlayerKind kind;
  final String? personality;
  final String? difficulty;
  final String? displayName;

  Map<String, Object?> toJson() => <String, Object?>{
        'seat': seat,
        'kind': kind,
        if (personality != null) 'personality': personality,
        if (difficulty != null) 'difficulty': difficulty,
        if (displayName != null) 'displayName': displayName,
      };
}

@immutable
class SessionConfig {
  const SessionConfig({
    required this.gameId,
    required this.gameVersion,
    required this.seats,
    this.tutorialMode = false,
    this.seed,
  });

  final GameId gameId;
  final String gameVersion;
  final List<SeatAssignment> seats;
  final bool tutorialMode;
  final int? seed;

  Map<String, Object?> toJson() => <String, Object?>{
        'gameId': gameId,
        'gameVersion': gameVersion,
        'seats': seats.map((s) => s.toJson()).toList(),
        'tutorialMode': tutorialMode,
        if (seed != null) 'seed': seed,
      };
}
