import 'dart:math';

import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splendor/splendor.dart';

void main() {
  const int gamesToRun = 100;
  const int maxTurnsPerGame = 400;

  group('self-play: random policy', () {
    test('games terminate within turn budget and every move is legal', () {
      const rules = SplendorRules();
      final rng = Random(1);

      var illegalCount = 0;
      var wentToTerminal = 0;
      var totalTurns = 0;

      for (var gameIndex = 0; gameIndex < gamesToRun; gameIndex++) {
        final config = SessionConfig(
          gameId: 'splendor',
          gameVersion: '0.1.0',
          seed: rng.nextInt(1 << 30),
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
            SeatAssignment(
                seat: 'S',
                kind: playerAi,
                personality: 'balanced',
                difficulty: 'easy'),
          ],
        );

        var state = rules.initial(config);
        var turns = 0;
        var terminated = false;

        while (turns < maxTurnsPerGame) {
          final terminal = rules.isTerminal(state);
          if (terminal.done) {
            terminated = true;
            break;
          }
          final legal = rules.legalMoves(state, state.activeSeat);
          if (legal.isEmpty) {
            illegalCount++;
            break;
          }
          final chosen = legal[rng.nextInt(legal.length)];
          state = rules.apply(state, chosen);
          turns++;
        }

        totalTurns += turns;
        if (terminated) wentToTerminal++;
      }

      expect(illegalCount, 0,
          reason: 'no seat should ever run out of legal moves');
      expect(wentToTerminal, greaterThan(0),
          reason: 'at least some games must reach 15 prestige');
      expect(totalTurns, lessThan(gamesToRun * maxTurnsPerGame));
    });

    test('SplendorAiFactory produces moves that are actually legal', () async {
      const rules = SplendorRules();
      const factory = SplendorAiFactory();

      const config = SessionConfig(
        gameId: 'splendor',
        gameVersion: '0.1.0',
        seed: 42,
        seats: <SeatAssignment>[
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
      final ais = <SeatId, AiPlayer<SplendorState, SplendorMove>>{
        for (final assignment in config.seats)
          assignment.seat: factory.create(AiPlayerConfig(
            seat: assignment.seat,
            personality: Personality.balanced,
            difficulty: Difficulty.easy,
            gameId: 'splendor',
            seed: 7,
          )),
      };

      String moveKey(SplendorMove m) => m.toJson().toString();

      for (var i = 0; i < 50 && !rules.isTerminal(state).done; i++) {
        final ai = ais[state.activeSeat]!;
        final move =
            await ai.selectMove(state, deadline: const Duration(seconds: 1));
        final legalKeys =
            rules.legalMoves(state, state.activeSeat).map(moveKey).toSet();
        expect(legalKeys.contains(moveKey(move)), isTrue,
            reason: 'AI move must be in legalMoves');
        state = rules.apply(state, move);
      }
    });
  });
}
