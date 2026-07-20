import 'session.dart';

abstract class GameState {
  Map<String, Object?> toJson();
}

abstract class Move {
  Map<String, Object?> toJson();
}

class MoveSummary {
  const MoveSummary({required this.headline, this.detail});

  final String headline;
  final String? detail;
}

class TerminalResult {
  const TerminalResult({
    required this.done,
    this.winners = const <SeatId>[],
    this.scores = const <SeatId, int>{},
  });

  final bool done;
  final List<SeatId> winners;
  final Map<SeatId, int> scores;
}

abstract class Rules<S extends GameState, M extends Move> {
  S initial(SessionConfig config);

  List<M> legalMoves(S state, SeatId seat);

  S apply(S state, M move);

  TerminalResult isTerminal(S state);

  M? diffToMove(S prev, S observed, SeatId seat);

  MoveSummary summarizeMove(M move);
}
