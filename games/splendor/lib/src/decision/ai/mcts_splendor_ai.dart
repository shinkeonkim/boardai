import 'dart:math';

import 'package:boardai_contracts/boardai_contracts.dart';

import '../../contract/splendor_move.dart';
import '../../contract/splendor_state.dart';
import '../rules/splendor_rules.dart';
import 'splendor_evaluator.dart';

class MctsTuning {
  const MctsTuning({
    required this.iterations,
    required this.rolloutDepth,
    required this.cPuct,
    required this.exploreEpsilon,
  });

  final int iterations;
  final int rolloutDepth;
  final double cPuct;
  final double exploreEpsilon;

  static MctsTuning forDifficulty(
      Difficulty difficulty, Personality personality) {
    final base = _byDifficulty(difficulty);
    final scale = _personalityScale(personality);
    return MctsTuning(
      iterations: (base.iterations * scale).round(),
      rolloutDepth: base.rolloutDepth,
      cPuct: base.cPuct,
      exploreEpsilon: base.exploreEpsilon,
    );
  }

  static MctsTuning _byDifficulty(Difficulty difficulty) {
    if (difficulty.id == Difficulty.hard.id) {
      return const MctsTuning(
          iterations: 800, rolloutDepth: 30, cPuct: 1.6, exploreEpsilon: 0.1);
    }
    if (difficulty.id == Difficulty.expert.id) {
      return const MctsTuning(
          iterations: 2000, rolloutDepth: 40, cPuct: 1.8, exploreEpsilon: 0.05);
    }
    return const MctsTuning(
        iterations: 300, rolloutDepth: 20, cPuct: 1.4, exploreEpsilon: 0.15);
  }

  static double _personalityScale(Personality p) {
    if (p.id == Personality.aggressive.id) return 0.9;
    if (p.id == Personality.economic.id) return 1.1;
    return 1.0;
  }
}

class MctsSplendorAi implements AiPlayer<SplendorState, SplendorMove> {
  MctsSplendorAi({required this.rules, required this.config})
      : _rng = Random(config.seed),
        _tuning =
            MctsTuning.forDifficulty(config.difficulty, config.personality),
        _evaluator = SplendorEvaluator(
            weights: EvalWeights.forPersonality(config.personality));

  final SplendorRules rules;
  final AiPlayerConfig config;
  final Random _rng;
  final MctsTuning _tuning;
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

    final root = _Node(state: state, moveFromParent: null, parent: null);
    root.untried = List<SplendorMove>.from(legal);

    final stopAt = DateTime.now().add(deadline);
    var iteration = 0;
    while (iteration < _tuning.iterations && DateTime.now().isBefore(stopAt)) {
      var node = root;
      var current = state;

      while (node.untried.isEmpty && node.children.isNotEmpty) {
        node = _selectChild(node);
        current = rules.apply(current, node.moveFromParent!);
      }

      if (node.untried.isNotEmpty) {
        final move = node.untried.removeAt(_rng.nextInt(node.untried.length));
        current = rules.apply(current, move);
        final child = _Node(state: current, moveFromParent: move, parent: node);
        if (!rules.isTerminal(current).done) {
          child.untried = List<SplendorMove>.from(
              rules.legalMoves(current, current.activeSeat));
        }
        node.children.add(child);
        node = child;
      }

      final reward = _rollout(current);
      _Node? climber = node;
      while (climber != null) {
        climber.visits++;
        climber.wins += reward;
        climber = climber.parent;
      }
      iteration++;
    }

    _Node? best;
    for (final child in root.children) {
      if (best == null || child.visits > best.visits) best = child;
    }
    return best?.moveFromParent ?? legal[_rng.nextInt(legal.length)];
  }

  _Node _selectChild(_Node parent) {
    final logParent = log(parent.visits + 1);
    _Node? best;
    var bestScore = double.negativeInfinity;
    for (final child in parent.children) {
      final exploit = child.visits == 0 ? 0.0 : child.wins / child.visits;
      final explore = child.visits == 0
          ? 1e6
          : _tuning.cPuct * sqrt(logParent / child.visits);
      final score = exploit + explore;
      if (score > bestScore) {
        bestScore = score;
        best = child;
      }
    }
    return best!;
  }

  double _rollout(SplendorState startState) {
    var state = startState;
    var depth = 0;
    while (depth < _tuning.rolloutDepth && !rules.isTerminal(state).done) {
      final legal = rules.legalMoves(state, state.activeSeat);
      if (legal.isEmpty) break;
      SplendorMove chosen;
      if (_rng.nextDouble() < _tuning.exploreEpsilon) {
        chosen = legal[_rng.nextInt(legal.length)];
      } else {
        chosen = _greedyPick(state, legal);
      }
      state = rules.apply(state, chosen);
      depth++;
    }

    final myScore = _evaluator.score(state, config.seat);
    var opponentMax = double.negativeInfinity;
    for (final entry in state.players.entries) {
      if (entry.key == config.seat) continue;
      final s = _evaluator.score(state, entry.key);
      if (s > opponentMax) opponentMax = s;
    }
    if (opponentMax == double.negativeInfinity) opponentMax = 0;
    final normalized = 1.0 / (1.0 + exp(-(myScore - opponentMax) / 10));
    return normalized;
  }

  SplendorMove _greedyPick(SplendorState state, List<SplendorMove> legal) {
    var bestScore = double.negativeInfinity;
    var best = legal.first;
    for (final move in legal) {
      final next = rules.apply(state, move);
      final s = _evaluator.score(next, state.activeSeat);
      if (s > bestScore) {
        bestScore = s;
        best = move;
      }
    }
    return best;
  }
}

class _Node {
  _Node(
      {required this.state,
      required this.moveFromParent,
      required this.parent});

  final SplendorState state;
  final SplendorMove? moveFromParent;
  final _Node? parent;
  final List<_Node> children = <_Node>[];
  List<SplendorMove> untried = <SplendorMove>[];
  int visits = 0;
  double wins = 0;
}
