import 'dart:async';
import 'dart:convert';

import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:splendor/splendor.dart';

enum SeatDrive { human, ai }

class TurnHint {
  const TurnHint(
      {required this.seat,
      required this.drive,
      this.pendingAiMove,
      this.summary});

  final SeatId seat;
  final SeatDrive drive;
  final SplendorMove? pendingAiMove;
  final MoveSummary? summary;

  bool get awaitingAiAck => pendingAiMove != null;
}

class SessionCoordinator extends ChangeNotifier {
  SessionCoordinator({
    required this.plugin,
    required this.config,
    required this.store,
    required String sessionId,
    DateTime? now,
  })  : _sessionId = sessionId,
        _createdAt = now ?? DateTime.now();

  final SplendorPlugin plugin;
  final SessionConfig config;
  final SessionStore store;

  final String _sessionId;
  final DateTime _createdAt;
  int _seq = 0;

  late SplendorState _state = plugin.rules.initial(config);
  TurnHint? _pendingHint;
  bool _busyAi = false;
  bool _terminal = false;

  SplendorState get state => _state;
  TurnHint? get pendingHint => _pendingHint;
  bool get terminal => _terminal;
  String get sessionId => _sessionId;

  Map<SeatId, SeatDrive> get seatDrives => <SeatId, SeatDrive>{
        for (final s in config.seats)
          s.seat: s.kind == playerHuman ? SeatDrive.human : SeatDrive.ai,
      };

  Map<SeatId, AiPlayer<SplendorState, SplendorMove>> get _aiPlayers =>
      <SeatId, AiPlayer<SplendorState, SplendorMove>>{
        for (final s in config.seats)
          if (s.kind == playerAi)
            s.seat: plugin.aiFactory.create(AiPlayerConfig(
              seat: s.seat,
              personality: Personality(s.personality ?? 'balanced'),
              difficulty: Difficulty(s.difficulty ?? 'easy'),
              gameId: config.gameId,
              seed: config.seed,
            )),
      };

  Future<void> init() async {
    await _persist();
    _updateHint();
  }

  List<SplendorMove> legalMovesForHuman() {
    if (_pendingHint?.drive != SeatDrive.human) return const <SplendorMove>[];
    return plugin.rules.legalMoves(_state, _state.activeSeat);
  }

  Future<void> applyHumanMove(SplendorMove move) async {
    if (_pendingHint?.drive != SeatDrive.human) return;
    await _applyMove(move);
  }

  Future<void> advanceAi() async {
    if (_busyAi) return;
    if (_pendingHint?.drive != SeatDrive.ai) return;
    if (_pendingHint?.pendingAiMove != null) {
      await _applyMove(_pendingHint!.pendingAiMove!);
      return;
    }
    _busyAi = true;
    try {
      final ai = _aiPlayers[_state.activeSeat]!;
      final move =
          await ai.selectMove(_state, deadline: const Duration(seconds: 3));
      _pendingHint = TurnHint(
        seat: _state.activeSeat,
        drive: SeatDrive.ai,
        pendingAiMove: move,
        summary: plugin.rules.summarizeMove(move),
      );
      notifyListeners();
    } finally {
      _busyAi = false;
    }
  }

  Future<void> confirmAiMove() async {
    final pending = _pendingHint?.pendingAiMove;
    if (pending == null) return;
    await _applyMove(pending);
  }

  Future<void> _applyMove(SplendorMove move) async {
    _state = plugin.rules.apply(_state, move);
    _seq++;
    await store.appendEvent(JournalEvent(
      sessionId: _sessionId,
      seq: _seq,
      type: EventTypes.moveApplied,
      timestamp: DateTime.now(),
      payload: move.toJson(),
      stateHash: _seq.toString(),
    ));
    await _persist();
    _updateHint();
  }

  void _updateHint() {
    final terminalResult = plugin.rules.isTerminal(_state);
    if (terminalResult.done) {
      _terminal = true;
      _pendingHint = null;
      notifyListeners();
      return;
    }
    final drive = seatDrives[_state.activeSeat] ?? SeatDrive.human;
    _pendingHint = TurnHint(seat: _state.activeSeat, drive: drive);
    notifyListeners();
  }

  Future<void> _persist() async {
    final now = DateTime.now();
    await store.upsert(SessionRecord(
      id: _sessionId,
      config: config,
      status: _terminal ? SessionStatus.ended : SessionStatus.active,
      createdAt: _createdAt,
      updatedAt: now,
      snapshotSeq: _seq,
      snapshotJson: jsonEncode(_state.toJson()),
    ));
  }
}
