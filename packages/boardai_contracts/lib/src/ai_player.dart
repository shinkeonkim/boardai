import 'game_rules.dart';
import 'session.dart';

class Personality {
  const Personality(this.id);
  final String id;

  static const Personality aggressive = Personality('aggressive');
  static const Personality balanced = Personality('balanced');
  static const Personality economic = Personality('economic');
}

class Difficulty {
  const Difficulty(this.id);
  final String id;

  static const Difficulty easy = Difficulty('easy');
  static const Difficulty medium = Difficulty('medium');
  static const Difficulty hard = Difficulty('hard');
  static const Difficulty expert = Difficulty('expert');
}

class AiPlayerConfig {
  const AiPlayerConfig({
    required this.seat,
    required this.personality,
    required this.difficulty,
    required this.gameId,
    this.seed,
  });

  final SeatId seat;
  final Personality personality;
  final Difficulty difficulty;
  final GameId gameId;
  final int? seed;
}

abstract class AiPlayer<S extends GameState, M extends Move> {
  Future<M> selectMove(S state, {required Duration deadline});
}

abstract class AiPlayerFactory<S extends GameState, M extends Move> {
  AiPlayer<S, M> create(AiPlayerConfig config);
}
