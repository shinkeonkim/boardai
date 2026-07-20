import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter/material.dart';
import 'package:splendor/splendor.dart';

import '../game/session_coordinator.dart';

class InGameScreen extends StatefulWidget {
  const InGameScreen({required this.coordinator, super.key});

  final SessionCoordinator coordinator;

  @override
  State<InGameScreen> createState() => _InGameScreenState();
}

class _InGameScreenState extends State<InGameScreen> {
  @override
  void initState() {
    super.initState();
    widget.coordinator.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAdvanceAi());
  }

  @override
  void dispose() {
    widget.coordinator.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    _maybeAdvanceAi();
  }

  Future<void> _maybeAdvanceAi() async {
    final hint = widget.coordinator.pendingHint;
    if (hint == null || hint.drive != SeatDrive.ai || hint.awaitingAiAck) {
      return;
    }
    await widget.coordinator.advanceAi();
  }

  @override
  Widget build(BuildContext context) {
    final coord = widget.coordinator;
    final state = coord.state;
    final hint = coord.pendingHint;
    return Scaffold(
      appBar: AppBar(
        title: Text(
            '${coord.plugin.manifest.localizedName('ko')} · R${state.round}'),
      ),
      body: Column(
        children: <Widget>[
          SplendorBoardView(state: state),
          _ScoreRow(state: state, seatDrives: coord.seatDrives),
          const Divider(height: 1),
          Expanded(child: _TurnPanel(coord: coord, hint: hint)),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({required this.state, required this.seatDrives});

  final SplendorState state;
  final Map<SeatId, SeatDrive> seatDrives;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: <Widget>[
          for (final seat in state.seats)
            Chip(
              avatar: Icon(
                seatDrives[seat] == SeatDrive.human
                    ? Icons.person
                    : Icons.smart_toy,
                size: 16,
              ),
              label: Text('$seat · ${state.players[seat]!.prestige}점'),
              backgroundColor: seat == state.activeSeat
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
            ),
        ],
      ),
    );
  }
}

class _TurnPanel extends StatelessWidget {
  const _TurnPanel({required this.coord, required this.hint});

  final SessionCoordinator coord;
  final TurnHint? hint;

  @override
  Widget build(BuildContext context) {
    if (coord.terminal) {
      final result = coord.plugin.rules.isTerminal(coord.state);
      return _TerminalPanel(winners: result.winners, scores: result.scores);
    }
    if (hint == null) return const SizedBox.shrink();
    if (hint!.drive == SeatDrive.ai) {
      return _AiTurnPanel(coord: coord, hint: hint!);
    }
    return _HumanTurnPanel(coord: coord);
  }
}

class _AiTurnPanel extends StatelessWidget {
  const _AiTurnPanel({required this.coord, required this.hint});

  final SessionCoordinator coord;
  final TurnHint hint;

  @override
  Widget build(BuildContext context) {
    if (hint.pendingAiMove == null) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
    }
    final summary = hint.summary!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('${hint.seat} 자리 AI 진행',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(summary.headline,
                      style: Theme.of(context).textTheme.titleLarge),
                  if (summary.detail != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(summary.detail!),
                  ],
                ],
              ),
            ),
          ),
          const Spacer(),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('완료 · 다음 자리'),
            onPressed: coord.confirmAiMove,
          ),
        ],
      ),
    );
  }
}

class _HumanTurnPanel extends StatelessWidget {
  const _HumanTurnPanel({required this.coord});

  final SessionCoordinator coord;

  @override
  Widget build(BuildContext context) {
    final moves = coord.legalMovesForHuman();
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: moves.length,
      itemBuilder: (context, index) {
        final move = moves[index];
        final summary = coord.plugin.rules.summarizeMove(move);
        return Card(
          child: ListTile(
            title: Text(summary.headline),
            subtitle: summary.detail == null ? null : Text(summary.detail!),
            onTap: () => coord.applyHumanMove(move),
          ),
        );
      },
    );
  }
}

class _TerminalPanel extends StatelessWidget {
  const _TerminalPanel({required this.winners, required this.scores});

  final List<SeatId> winners;
  final Map<SeatId, int> scores;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text('게임 종료', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text('승자: ${winners.join(", ")}'),
          const SizedBox(height: 8),
          for (final entry in scores.entries)
            Text('${entry.key}: ${entry.value}점'),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('홈으로'),
          ),
        ],
      ),
    );
  }
}
