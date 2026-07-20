import 'dart:math';

import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splendor/splendor.dart';

class _RandomAi implements AiPlayer<SplendorState, SplendorMove> {
  _RandomAi({required this.rules, required this.seat, int? seed})
      : _rng = Random(seed);
  final SplendorRules rules;
  final SeatId seat;
  final Random _rng;

  @override
  Future<SplendorMove> selectMove(SplendorState state,
      {required Duration deadline}) async {
    final legal = rules.legalMoves(state, seat);
    return legal[_rng.nextInt(legal.length)];
  }
}

Future<int> _playMatch({
  required SplendorRules rules,
  required AiPlayer<SplendorState, SplendorMove> aiN,
  required AiPlayer<SplendorState, SplendorMove> aiE,
  required int seed,
  int turnCap = 300,
}) async {
  final config = SessionConfig(
    gameId: 'splendor',
    gameVersion: '0.1.0',
    seed: seed,
    seats: const <SeatAssignment>[
      SeatAssignment(
          seat: 'N',
          kind: playerAi,
          personality: 'balanced',
          difficulty: 'easy'),
      SeatAssignment(
          seat: 'E',
          kind: playerAi,
          personality: 'balanced',
          difficulty: 'easy'),
    ],
  );

  var state = rules.initial(config);
  var turns = 0;
  while (!rules.isTerminal(state).done && turns < turnCap) {
    final ai = state.activeSeat == 'N' ? aiN : aiE;
    final move =
        await ai.selectMove(state, deadline: const Duration(seconds: 1));
    state = rules.apply(state, move);
    turns++;
  }
  final scoreN = state.players['N']!.prestige;
  final scoreE = state.players['E']!.prestige;
  if (scoreN > scoreE) return 1;
  if (scoreE > scoreN) return -1;
  return 0;
}

void main() {
  const rules = SplendorRules();
  const games = 20;

  test('heuristic AI beats random AI in majority of matches', () async {
    var heuristicWins = 0;
    var draws = 0;
    for (var i = 0; i < games; i++) {
      final heuristic = HeuristicSplendorAi(
        rules: rules,
        config: AiPlayerConfig(
          seat: 'N',
          personality: Personality.balanced,
          difficulty: Difficulty.easy,
          gameId: 'splendor',
          seed: 100 + i,
        ),
      );
      final random = _RandomAi(rules: rules, seat: 'E', seed: 200 + i);
      final result = await _playMatch(
          rules: rules, aiN: heuristic, aiE: random, seed: 300 + i);
      if (result > 0) heuristicWins++;
      if (result == 0) draws++;
    }
    expect(
      heuristicWins,
      greaterThanOrEqualTo((games / 2).ceil()),
      reason:
          'heuristic must win at least half of matches vs random (wins=$heuristicWins, draws=$draws)',
    );
  });

  test('MCTS AI matches or beats heuristic AI on a small budget', () async {
    var mctsWins = 0;
    var heuristicWins = 0;
    const matches = 6;
    for (var i = 0; i < matches; i++) {
      final mcts = MctsSplendorAi(
        rules: rules,
        config: AiPlayerConfig(
          seat: 'N',
          personality: Personality.balanced,
          difficulty: Difficulty.medium,
          gameId: 'splendor',
          seed: 500 + i,
        ),
      );
      final heuristic = HeuristicSplendorAi(
        rules: rules,
        config: AiPlayerConfig(
          seat: 'E',
          personality: Personality.balanced,
          difficulty: Difficulty.easy,
          gameId: 'splendor',
          seed: 600 + i,
        ),
      );
      final result = await _playMatch(
          rules: rules, aiN: mcts, aiE: heuristic, seed: 700 + i);
      if (result > 0) mctsWins++;
      if (result < 0) heuristicWins++;
    }
    expect(
      mctsWins,
      greaterThanOrEqualTo(heuristicWins),
      reason:
          'MCTS should be at least as strong as heuristic on this budget (mcts=$mctsWins, heur=$heuristicWins)',
    );
  }, timeout: const Timeout(Duration(minutes: 3)));
}
