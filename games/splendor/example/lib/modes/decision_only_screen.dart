import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter/material.dart';
import 'package:splendor/splendor.dart';

class DecisionOnlyScreen extends StatefulWidget {
  const DecisionOnlyScreen({super.key});

  @override
  State<DecisionOnlyScreen> createState() => _DecisionOnlyScreenState();
}

class _DecisionOnlyScreenState extends State<DecisionOnlyScreen> {
  final SplendorRules _rules = const SplendorRules();
  final SplendorAiFactory _aiFactory = const SplendorAiFactory();
  final List<String> _log = <String>[];
  bool _running = false;

  Future<void> _runSelfPlay() async {
    setState(() {
      _log.clear();
      _running = true;
    });

    const config = SessionConfig(
      gameId: 'splendor',
      gameVersion: '0.1.0',
      seed: 7,
      seats: [
        SeatAssignment(
            seat: 'N',
            kind: playerAi,
            personality: 'aggressive',
            difficulty: 'easy'),
        SeatAssignment(
            seat: 'E',
            kind: playerAi,
            personality: 'balanced',
            difficulty: 'easy'),
        SeatAssignment(
            seat: 'S',
            kind: playerAi,
            personality: 'economic',
            difficulty: 'easy'),
      ],
    );

    var state = _rules.initial(config);
    final ais = <SeatId, AiPlayer<SplendorState, SplendorMove>>{
      for (final assignment in config.seats)
        assignment.seat: _aiFactory.create(
          AiPlayerConfig(
            seat: assignment.seat,
            personality: Personality(assignment.personality!),
            difficulty: Difficulty(assignment.difficulty!),
            gameId: 'splendor',
            seed: 42 + assignment.seat.hashCode,
          ),
        ),
    };

    _appendLog('Seed=${config.seed}, ${config.seats.length} seats');

    var turns = 0;
    while (!_rules.isTerminal(state).done && turns < 300) {
      final seat = state.activeSeat;
      final move = await ais[seat]!
          .selectMove(state, deadline: const Duration(seconds: 1));
      final summary = _rules.summarizeMove(move);
      state = _rules.apply(state, move);
      turns++;
      if (turns % 10 == 0 || turns < 6) {
        _appendLog(
          'T$turns · $seat · ${summary.headline} → prestige ${state.players[seat]!.prestige}',
        );
      }
    }

    final terminal = _rules.isTerminal(state);
    if (terminal.done) {
      _appendLog(
          'DONE in $turns turns. winner=${terminal.winners.join(",")} scores=${terminal.scores}');
    } else {
      _appendLog('Turn cap reached ($turns). scores=${{
        for (final e in state.players.entries) e.key: e.value.prestige,
      }}');
    }

    if (mounted) setState(() => _running = false);
  }

  void _appendLog(String line) {
    setState(() => _log.add(line));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Decision-Only · Self-play')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: _running ? null : _runSelfPlay,
              child: Text(_running ? 'Running...' : 'Run 3-AI self-play'),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _log.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: SelectableText(_log[index],
                    style: const TextStyle(fontFamily: 'monospace')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
