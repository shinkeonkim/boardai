import 'dart:math';

import 'package:boardai_contracts/boardai_contracts.dart';

import '../../contract/splendor_catalog.dart';
import '../../contract/splendor_move.dart';
import '../../contract/splendor_state.dart';
import '../../contract/token_color.dart';

const int _prestigeToWin = 15;
const int _tokenCap = 10;
const int _reserveCap = 3;
const int _revealPerLevel = 4;

class SplendorRules implements Rules<SplendorState, SplendorMove> {
  const SplendorRules();

  @override
  SplendorState initial(SessionConfig config) {
    final seats = config.seats.map((a) => a.seat).toList(growable: false);
    final rng = Random(config.seed ?? DateTime.now().microsecondsSinceEpoch);

    final decks = <int, DeckState>{};
    for (final level in const <int>[1, 2, 3]) {
      final ids = SplendorCatalog.cardsByLevel(level).map((c) => c.id).toList();
      ids.shuffle(rng);
      final revealed = ids.take(_revealPerLevel).toList();
      final remaining = ids.skip(_revealPerLevel).toList();
      decks[level] = DeckState(remaining: remaining, revealed: revealed);
    }

    final allNobleIds = SplendorCatalog.allNobles().map((n) => n.id).toList();
    allNobleIds.shuffle(rng);
    final nobles = allNobleIds.take(seats.length + 1).toList();

    final gemPerColor = _gemsPerPlayer(seats.length);

    return SplendorState(
      seats: seats,
      activeSeat: seats.first,
      round: 0,
      decks: decks,
      nobles: nobles,
      publicTokens: <TokenColor, int>{
        for (final c in TokenColor.values)
          c: c == TokenColor.gold ? 5 : gemPerColor,
      },
      players: <SeatId, PlayerState>{
        for (final seat in seats) seat: _emptyPlayer(),
      },
    );
  }

  @override
  List<SplendorMove> legalMoves(SplendorState state, SeatId seat) {
    if (state.activeSeat != seat) return const <SplendorMove>[];
    if (isTerminal(state).done) return const <SplendorMove>[];

    final player = state.players[seat]!;
    final moves = <SplendorMove>[];

    _appendTakeMoves(state, player, moves);
    _appendReserveMoves(state, player, moves);
    _appendBuyMoves(state, player, moves);

    if (moves.isEmpty) {
      moves.add(const SplendorMove.take3(<TokenColor>[]));
    }

    return moves;
  }

  void _appendTakeMoves(
      SplendorState state, PlayerState player, List<SplendorMove> out) {
    final availableGems =
        TokenColor.gems.where((c) => (state.publicTokens[c] ?? 0) > 0).toList();

    if (availableGems.length >= 3) {
      for (var i = 0; i < availableGems.length; i++) {
        for (var j = i + 1; j < availableGems.length; j++) {
          for (var k = j + 1; k < availableGems.length; k++) {
            out.add(SplendorMove.take3(<TokenColor>[
              availableGems[i],
              availableGems[j],
              availableGems[k]
            ]));
          }
        }
      }
    } else if (availableGems.length == 2) {
      out.add(
          SplendorMove.take3(<TokenColor>[availableGems[0], availableGems[1]]));
    } else if (availableGems.length == 1) {
      out.add(SplendorMove.take3(<TokenColor>[availableGems[0]]));
    }

    for (final color in TokenColor.gems) {
      if ((state.publicTokens[color] ?? 0) >= 4) {
        out.add(SplendorMove.take2(color));
      }
    }
  }

  void _appendReserveMoves(
      SplendorState state, PlayerState player, List<SplendorMove> out) {
    if (player.reserved.length >= _reserveCap) return;

    for (final level in const <int>[1, 2, 3]) {
      final deck = state.decks[level]!;
      for (final cardId in deck.revealed) {
        out.add(SplendorMove.reserveBoard(cardId));
      }
      if (deck.remaining.isNotEmpty) {
        out.add(SplendorMove.reserveDeck(level));
      }
    }
  }

  void _appendBuyMoves(
      SplendorState state, PlayerState player, List<SplendorMove> out) {
    for (final level in const <int>[1, 2, 3]) {
      for (final cardId in state.decks[level]!.revealed) {
        final payment =
            _tryComputePayment(player, SplendorCatalog.cardById(cardId));
        if (payment != null) {
          out.add(SplendorMove.buy(
              cardId: cardId, source: 'board', payment: payment));
        }
      }
    }
    for (final cardId in player.reserved) {
      final payment =
          _tryComputePayment(player, SplendorCatalog.cardById(cardId));
      if (payment != null) {
        out.add(SplendorMove.buy(
            cardId: cardId, source: 'reserved', payment: payment));
      }
    }
  }

  /// Returns the minimum-gold payment map for [card] given [player] state, or
  /// null if the card cannot be afforded. Uses each color's own tokens first,
  /// then fills the remaining deficit with gold tokens.
  Map<TokenColor, int>? _tryComputePayment(PlayerState player, CardInfo card) {
    final payment = <TokenColor, int>{};
    var goldNeeded = 0;
    for (final entry in card.cost.entries) {
      final color = entry.key;
      final rawNeed = entry.value - (player.bonuses[color] ?? 0);
      final need = rawNeed < 0 ? 0 : rawNeed;
      if (need == 0) continue;
      final ownTokens = player.tokens[color] ?? 0;
      final fromColor = need <= ownTokens ? need : ownTokens;
      if (fromColor > 0) payment[color] = fromColor;
      goldNeeded += need - fromColor;
    }
    final gold = player.tokens[TokenColor.gold] ?? 0;
    if (goldNeeded > gold) return null;
    if (goldNeeded > 0) payment[TokenColor.gold] = goldNeeded;
    return payment;
  }

  @override
  SplendorState apply(SplendorState state, SplendorMove move) {
    final seat = state.activeSeat;
    final player = state.players[seat]!;

    SplendorState afterAction;
    switch (move.kind) {
      case MoveKind.take3:
        afterAction = _applyTake3(state, seat, player, move.colors);
      case MoveKind.take2:
        afterAction = _applyTake2(state, seat, player, move.color!);
      case MoveKind.reserve:
        afterAction = _applyReserve(state, seat, player, move);
      case MoveKind.buy:
        afterAction = _applyBuy(state, seat, player, move);
      case MoveKind.returnTokens:
        afterAction = _applyReturnTokens(state, seat, player, move.returned);
    }

    final afterCap = _enforceTokenCap(afterAction, seat);
    final afterNoble = _tryClaimNoble(afterCap, seat);
    return _advanceTurn(afterNoble, seat);
  }

  SplendorState _applyTake3(
    SplendorState state,
    SeatId seat,
    PlayerState player,
    List<TokenColor> colors,
  ) {
    final newSupply = Map<TokenColor, int>.from(state.publicTokens);
    final newPlayerTokens = Map<TokenColor, int>.from(player.tokens);
    for (final color in colors) {
      newSupply[color] = (newSupply[color] ?? 0) - 1;
      newPlayerTokens[color] = (newPlayerTokens[color] ?? 0) + 1;
    }
    return state.copyWith(
      publicTokens: newSupply,
      players: {
        ...state.players,
        seat: player.copyWith(tokens: newPlayerTokens)
      },
    );
  }

  SplendorState _applyTake2(
    SplendorState state,
    SeatId seat,
    PlayerState player,
    TokenColor color,
  ) {
    final newSupply = Map<TokenColor, int>.from(state.publicTokens);
    final newPlayerTokens = Map<TokenColor, int>.from(player.tokens);
    newSupply[color] = (newSupply[color] ?? 0) - 2;
    newPlayerTokens[color] = (newPlayerTokens[color] ?? 0) + 2;
    return state.copyWith(
      publicTokens: newSupply,
      players: {
        ...state.players,
        seat: player.copyWith(tokens: newPlayerTokens)
      },
    );
  }

  SplendorState _applyReserve(
    SplendorState state,
    SeatId seat,
    PlayerState player,
    SplendorMove move,
  ) {
    late final CardId reservedId;
    final newDecks = Map<int, DeckState>.from(state.decks);
    if (move.source == 'board') {
      reservedId = move.cardId!;
      final level = SplendorCatalog.cardById(reservedId).level;
      newDecks[level] = _replaceRevealed(newDecks[level]!, reservedId);
    } else {
      final level = move.level!;
      final deck = newDecks[level]!;
      reservedId = deck.remaining.first;
      newDecks[level] = deck.copyWith(remaining: deck.remaining.sublist(1));
    }

    final newSupply = Map<TokenColor, int>.from(state.publicTokens);
    final newPlayerTokens = Map<TokenColor, int>.from(player.tokens);
    if ((newSupply[TokenColor.gold] ?? 0) > 0) {
      newSupply[TokenColor.gold] = newSupply[TokenColor.gold]! - 1;
      newPlayerTokens[TokenColor.gold] =
          (newPlayerTokens[TokenColor.gold] ?? 0) + 1;
    }

    final newReserved = <CardId>[...player.reserved, reservedId];
    return state.copyWith(
      decks: newDecks,
      publicTokens: newSupply,
      players: {
        ...state.players,
        seat: player.copyWith(tokens: newPlayerTokens, reserved: newReserved),
      },
    );
  }

  SplendorState _applyBuy(
    SplendorState state,
    SeatId seat,
    PlayerState player,
    SplendorMove move,
  ) {
    final cardId = move.cardId!;
    final card = SplendorCatalog.cardById(cardId);

    final newSupply = Map<TokenColor, int>.from(state.publicTokens);
    final newPlayerTokens = Map<TokenColor, int>.from(player.tokens);
    for (final entry in move.payment.entries) {
      newPlayerTokens[entry.key] =
          (newPlayerTokens[entry.key] ?? 0) - entry.value;
      newSupply[entry.key] = (newSupply[entry.key] ?? 0) + entry.value;
    }

    final newBonuses = Map<TokenColor, int>.from(player.bonuses);
    newBonuses[card.bonus] = (newBonuses[card.bonus] ?? 0) + 1;

    List<CardId> newReserved = player.reserved;
    Map<int, DeckState> newDecks = state.decks;
    if (move.source == 'reserved') {
      newReserved = List<CardId>.from(player.reserved)..remove(cardId);
    } else {
      newDecks = Map<int, DeckState>.from(state.decks);
      newDecks[card.level] = _replaceRevealed(newDecks[card.level]!, cardId);
    }

    return state.copyWith(
      decks: newDecks,
      publicTokens: newSupply,
      players: {
        ...state.players,
        seat: player.copyWith(
          tokens: newPlayerTokens,
          bonuses: newBonuses,
          reserved: newReserved,
          owned: <CardId>[...player.owned, cardId],
          prestige: player.prestige + card.prestige,
        ),
      },
    );
  }

  SplendorState _applyReturnTokens(
    SplendorState state,
    SeatId seat,
    PlayerState player,
    Map<TokenColor, int> returned,
  ) {
    final newSupply = Map<TokenColor, int>.from(state.publicTokens);
    final newPlayerTokens = Map<TokenColor, int>.from(player.tokens);
    for (final entry in returned.entries) {
      newPlayerTokens[entry.key] =
          (newPlayerTokens[entry.key] ?? 0) - entry.value;
      newSupply[entry.key] = (newSupply[entry.key] ?? 0) + entry.value;
    }
    return state.copyWith(
      publicTokens: newSupply,
      players: {
        ...state.players,
        seat: player.copyWith(tokens: newPlayerTokens)
      },
    );
  }

  DeckState _replaceRevealed(DeckState deck, CardId removedCardId) {
    final newRevealed = List<CardId>.from(deck.revealed)..remove(removedCardId);
    List<CardId> newRemaining = deck.remaining;
    if (deck.remaining.isNotEmpty) {
      newRevealed.add(deck.remaining.first);
      newRemaining = deck.remaining.sublist(1);
    }
    return DeckState(remaining: newRemaining, revealed: newRevealed);
  }

  /// Return excess tokens deterministically (gems first, alphabetical) so
  /// self-play never leaves the player above [_tokenCap] at end of turn.
  SplendorState _enforceTokenCap(SplendorState state, SeatId seat) {
    final player = state.players[seat]!;
    var total = player.totalTokens();
    if (total <= _tokenCap) return state;

    final newSupply = Map<TokenColor, int>.from(state.publicTokens);
    final newPlayerTokens = Map<TokenColor, int>.from(player.tokens);
    for (final color in [...TokenColor.gems, TokenColor.gold]) {
      while (total > _tokenCap && (newPlayerTokens[color] ?? 0) > 0) {
        newPlayerTokens[color] = newPlayerTokens[color]! - 1;
        newSupply[color] = (newSupply[color] ?? 0) + 1;
        total--;
      }
      if (total <= _tokenCap) break;
    }
    return state.copyWith(
      publicTokens: newSupply,
      players: {
        ...state.players,
        seat: player.copyWith(tokens: newPlayerTokens)
      },
    );
  }

  SplendorState _tryClaimNoble(SplendorState state, SeatId seat) {
    final player = state.players[seat]!;
    for (final nobleId in state.nobles) {
      final noble = SplendorCatalog.nobleById(nobleId);
      if (_qualifiesForNoble(player, noble)) {
        final newNobles = List<NobleId>.from(state.nobles)..remove(nobleId);
        return state.copyWith(
          nobles: newNobles,
          players: {
            ...state.players,
            seat: player.copyWith(
              nobles: <NobleId>[...player.nobles, nobleId],
              prestige: player.prestige + noble.prestige,
            ),
          },
        );
      }
    }
    return state;
  }

  bool _qualifiesForNoble(PlayerState player, NobleInfo noble) {
    for (final entry in noble.requirement.entries) {
      if ((player.bonuses[entry.key] ?? 0) < entry.value) return false;
    }
    return true;
  }

  SplendorState _advanceTurn(SplendorState state, SeatId seat) {
    final player = state.players[seat]!;
    final endTriggered = state.endTriggeredBySeat ??
        (player.prestige >= _prestigeToWin ? seat : null);

    final currentIndex = state.seats.indexOf(seat);
    final nextIndex = (currentIndex + 1) % state.seats.length;
    final nextSeat = state.seats[nextIndex];
    final newRound = nextIndex == 0 ? state.round + 1 : state.round;

    return state.copyWith(
      activeSeat: nextSeat,
      round: newRound,
      endTriggeredBySeat: endTriggered,
    );
  }

  @override
  TerminalResult isTerminal(SplendorState state) {
    final trigger = state.endTriggeredBySeat;
    if (trigger == null) return const TerminalResult(done: false);
    if (state.activeSeat != trigger) return const TerminalResult(done: false);

    final scores = <SeatId, int>{
      for (final entry in state.players.entries)
        entry.key: entry.value.prestige,
    };
    final maxScore = scores.values.reduce(max);
    final tied = scores.entries.where((e) => e.value == maxScore).toList();
    List<SeatId> winners;
    if (tied.length == 1) {
      winners = <SeatId>[tied.first.key];
    } else {
      var minCards = 1 << 30;
      for (final entry in tied) {
        final count = state.players[entry.key]!.owned.length;
        if (count < minCards) minCards = count;
      }
      winners = tied
          .where((e) => state.players[e.key]!.owned.length == minCards)
          .map((e) => e.key)
          .toList();
    }
    return TerminalResult(done: true, winners: winners, scores: scores);
  }

  @override
  SplendorMove? diffToMove(
      SplendorState prev, SplendorState observed, SeatId seat) {
    return null;
  }

  @override
  MoveSummary summarizeMove(SplendorMove move) {
    switch (move.kind) {
      case MoveKind.take3:
        return MoveSummary(
          headline: '토큰 ${move.colors.length}색 획득',
          detail: move.colors.map((c) => c.name).join(', '),
        );
      case MoveKind.take2:
        return MoveSummary(
          headline: '${move.color!.name} 토큰 2개 획득',
        );
      case MoveKind.reserve:
        final where =
            move.source == 'board' ? '공개 카드' : '레벨 ${move.level} 덱 상단';
        return MoveSummary(
          headline: '$where 예약 (+ 황금 1)',
          detail: move.cardId ?? '레벨 ${move.level} 최상단',
        );
      case MoveKind.buy:
        return MoveSummary(
          headline: '카드 구매: ${move.cardId}',
          detail: move.payment.entries
              .map((e) => '${e.key.name}×${e.value}')
              .join(', '),
        );
      case MoveKind.returnTokens:
        return MoveSummary(
          headline: '토큰 반환 (상한 초과)',
          detail: move.returned.entries
              .map((e) => '${e.key.name}×${e.value}')
              .join(', '),
        );
    }
  }

  int _gemsPerPlayer(int seats) {
    switch (seats) {
      case 2:
        return 4;
      case 3:
        return 5;
      case 4:
        return 7;
      default:
        return 7;
    }
  }

  PlayerState _emptyPlayer() => const PlayerState(
        tokens: <TokenColor, int>{},
        bonuses: <TokenColor, int>{},
        reserved: <CardId>[],
        owned: <CardId>[],
        nobles: <NobleId>[],
        prestige: 0,
      );
}
