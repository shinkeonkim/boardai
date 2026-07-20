import 'dart:math';

import 'package:boardai_contracts/boardai_contracts.dart';

import '../../contract/splendor_move.dart';
import '../../contract/splendor_state.dart';
import '../rules/splendor_rules.dart';
import 'mcts_splendor_ai.dart';
import 'splendor_evaluator.dart';

class SplendorAiFactory
    implements AiPlayerFactory<SplendorState, SplendorMove> {
  const SplendorAiFactory({this.rules = const SplendorRules()});

  final SplendorRules rules;

  @override
  AiPlayer<SplendorState, SplendorMove> create(AiPlayerConfig config) {
    if (config.difficulty.id == Difficulty.easy.id) {
      return HeuristicSplendorAi(rules: rules, config: config);
    }
    if (config.difficulty.id == Difficulty.medium.id ||
        config.difficulty.id == Difficulty.hard.id) {
      return MctsSplendorAi(rules: rules, config: config);
    }
    return HeuristicSplendorAi(rules: rules, config: config);
  }
}

class HeuristicSplendorAi implements AiPlayer<SplendorState, SplendorMove> {
  HeuristicSplendorAi({required this.rules, required this.config})
      : _rng = Random(config.seed),
        _evaluator = SplendorEvaluator(
            weights: EvalWeights.forPersonality(config.personality));

  final SplendorRules rules;
  final AiPlayerConfig config;
  final Random _rng;
  final SplendorEvaluator _evaluator;

  @override
  Future<SplendorMove> selectMove(
    SplendorState state, {
    required Duration deadline,
  }) async {
    final legal = rules.legalMoves(state, config.seat);
    if (legal.isEmpty) {
      throw StateError('No legal moves for seat ${config.seat}');
    }
    if (legal.length == 1) return legal.first;

    var bestScore = double.negativeInfinity;
    final bestMoves = <SplendorMove>[];
    for (final move in legal) {
      final nextState = rules.apply(state, move);
      final score = _evaluator.score(nextState, config.seat);
      if (score > bestScore) {
        bestScore = score;
        bestMoves
          ..clear()
          ..add(move);
      } else if (score == bestScore) {
        bestMoves.add(move);
      }
    }
    return bestMoves[_rng.nextInt(bestMoves.length)];
  }
}
