import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splendor/splendor.dart';

SessionConfig _configFor(List<String> seats) => SessionConfig(
      gameId: 'splendor',
      gameVersion: '0.1.0',
      seed: 1,
      seats: [
        for (final s in seats)
          SeatAssignment(
              seat: s,
              kind: playerAi,
              personality: 'balanced',
              difficulty: 'easy'),
      ],
    );

void main() {
  const rules = SplendorRules();

  group('initial state', () {
    test('seats, decks, tokens, nobles are configured for 3 players', () {
      final state = rules.initial(_configFor(['N', 'E', 'S']));

      expect(state.seats, <String>['N', 'E', 'S']);
      expect(state.activeSeat, 'N');
      expect(state.round, 0);
      expect(state.decks[1]!.revealed, hasLength(4));
      expect(state.decks[2]!.revealed, hasLength(4));
      expect(state.decks[3]!.revealed, hasLength(4));
      expect(state.decks[1]!.remaining,
          hasLength(SplendorCatalog.cardsByLevel(1).length - 4));
      expect(state.nobles, hasLength(4));
      expect(state.publicTokens[TokenColor.white], 5);
      expect(state.publicTokens[TokenColor.gold], 5);
      expect(state.endTriggeredBySeat, isNull);
    });

    test('token supply scales with player count', () {
      final twoPlayers = rules.initial(_configFor(['N', 'E']));
      final fourPlayers = rules.initial(_configFor(['N', 'E', 'S', 'W']));

      expect(twoPlayers.publicTokens[TokenColor.blue], 4);
      expect(fourPlayers.publicTokens[TokenColor.blue], 7);
    });
  });

  group('legal moves', () {
    test('opening turn allows take3 and take2 (10 + 5 = 15) and reserves', () {
      final state = rules.initial(_configFor(['N', 'E']));
      final legal = rules.legalMoves(state, 'N');

      final take3 = legal.where((m) => m.kind == MoveKind.take3);
      final take2 = legal.where((m) => m.kind == MoveKind.take2);
      final reserves = legal.where((m) => m.kind == MoveKind.reserve);

      expect(take3.length, 10);
      expect(take2.length, 5);
      expect(reserves.length, greaterThanOrEqualTo(4 * 3));
    });

    test('legalMoves returns empty for non-active seat', () {
      final state = rules.initial(_configFor(['N', 'E']));

      expect(rules.legalMoves(state, 'E'), isEmpty);
    });
  });

  group('apply take3', () {
    test('transfers 3 tokens from supply to active player and advances turn',
        () {
      final state = rules.initial(_configFor(['N', 'E']));
      const move = SplendorMove.take3(<TokenColor>[
        TokenColor.white,
        TokenColor.blue,
        TokenColor.green,
      ]);

      final next = rules.apply(state, move);

      expect(next.activeSeat, 'E');
      expect(next.publicTokens[TokenColor.white], 3);
      expect(next.players['N']!.tokens[TokenColor.white], 1);
      expect(next.players['N']!.tokens[TokenColor.blue], 1);
      expect(next.players['N']!.tokens[TokenColor.green], 1);
      expect(next.players['N']!.totalTokens(), 3);
    });
  });

  group('token cap enforcement', () {
    test('excess tokens are returned to supply when player would exceed 10',
        () {
      final baseState = rules.initial(_configFor(['N', 'E']));
      final loadedPlayer = baseState.players['N']!.copyWith(
        tokens: const <TokenColor, int>{
          TokenColor.white: 3,
          TokenColor.blue: 3,
          TokenColor.red: 3,
        },
      );
      final loadedState = baseState.copyWith(
        players: <SeatId, PlayerState>{...baseState.players, 'N': loadedPlayer},
      );

      const take3 = SplendorMove.take3(<TokenColor>[
        TokenColor.green,
        TokenColor.black,
        TokenColor.white,
      ]);
      final result = rules.apply(loadedState, take3);

      expect(result.players['N']!.totalTokens(), lessThanOrEqualTo(10));
    });
  });

  group('terminal', () {
    test(
        'game keeps going after 15 prestige until the trigger seat plays again',
        () {
      final base = rules.initial(_configFor(['N', 'E']));
      final winningPlayer = base.players['N']!.copyWith(prestige: 15);
      final triggered = base.copyWith(players: <SeatId, PlayerState>{
        ...base.players,
        'N': winningPlayer
      }).copyWith(endTriggeredBySeat: 'N', activeSeat: 'E');

      expect(rules.isTerminal(triggered).done, isFalse);

      final wrapAround = triggered.copyWith(activeSeat: 'N');
      final terminal = rules.isTerminal(wrapAround);

      expect(terminal.done, isTrue);
      expect(terminal.winners, <String>['N']);
      expect(terminal.scores['N'], 15);
    });

    test('empty state (no trigger) is not terminal', () {
      final state = rules.initial(_configFor(['N', 'E']));
      expect(rules.isTerminal(state).done, isFalse);
    });
  });

  group('summarizeMove', () {
    test('produces human-readable headlines for every move kind', () {
      expect(
        rules
            .summarizeMove(
                const SplendorMove.take3(<TokenColor>[TokenColor.white]))
            .headline,
        contains('토큰'),
      );
      expect(
        rules.summarizeMove(const SplendorMove.take2(TokenColor.blue)).headline,
        contains('blue'),
      );
      expect(
        rules.summarizeMove(const SplendorMove.reserveDeck(2)).headline,
        contains('예약'),
      );
    });
  });
}
