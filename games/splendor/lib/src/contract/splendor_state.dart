import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:meta/meta.dart';

import 'token_color.dart';

typedef CardId = String;
typedef NobleId = String;

@immutable
class CardInfo {
  const CardInfo({
    required this.id,
    required this.level,
    required this.prestige,
    required this.cost,
    required this.bonus,
  });

  final CardId id;
  final int level;
  final int prestige;
  final Map<TokenColor, int> cost;
  final TokenColor bonus;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'level': level,
        'prestige': prestige,
        'cost': cost.map((k, v) => MapEntry(k.name, v)),
        'bonus': bonus.name,
      };
}

@immutable
class NobleInfo {
  const NobleInfo({
    required this.id,
    required this.prestige,
    required this.requirement,
  });

  final NobleId id;
  final int prestige;
  final Map<TokenColor, int> requirement;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'prestige': prestige,
        'requirement': requirement.map((k, v) => MapEntry(k.name, v)),
      };
}

@immutable
class DeckState {
  const DeckState({required this.remaining, required this.revealed});

  final List<CardId> remaining;
  final List<CardId> revealed;

  DeckState copyWith({List<CardId>? remaining, List<CardId>? revealed}) =>
      DeckState(
          remaining: remaining ?? this.remaining,
          revealed: revealed ?? this.revealed);
}

@immutable
class PlayerState {
  const PlayerState({
    required this.tokens,
    required this.bonuses,
    required this.reserved,
    required this.owned,
    required this.nobles,
    required this.prestige,
  });

  final Map<TokenColor, int> tokens;
  final Map<TokenColor, int> bonuses;
  final List<CardId> reserved;
  final List<CardId> owned;
  final List<NobleId> nobles;
  final int prestige;

  int totalTokens() => tokens.values.fold<int>(0, (a, b) => a + b);

  PlayerState copyWith({
    Map<TokenColor, int>? tokens,
    Map<TokenColor, int>? bonuses,
    List<CardId>? reserved,
    List<CardId>? owned,
    List<NobleId>? nobles,
    int? prestige,
  }) =>
      PlayerState(
        tokens: tokens ?? this.tokens,
        bonuses: bonuses ?? this.bonuses,
        reserved: reserved ?? this.reserved,
        owned: owned ?? this.owned,
        nobles: nobles ?? this.nobles,
        prestige: prestige ?? this.prestige,
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'tokens': tokens.map((k, v) => MapEntry(k.name, v)),
        'bonuses': bonuses.map((k, v) => MapEntry(k.name, v)),
        'reserved': reserved,
        'owned': owned,
        'nobles': nobles,
        'prestige': prestige,
      };
}

@immutable
class SplendorState implements GameState {
  const SplendorState({
    required this.seats,
    required this.activeSeat,
    required this.round,
    required this.decks,
    required this.nobles,
    required this.publicTokens,
    required this.players,
    this.endTriggeredBySeat,
  });

  final List<SeatId> seats;
  final SeatId activeSeat;
  final int round;
  final Map<int, DeckState> decks;
  final List<NobleId> nobles;
  final Map<TokenColor, int> publicTokens;
  final Map<SeatId, PlayerState> players;

  final SeatId? endTriggeredBySeat;

  SplendorState copyWith({
    SeatId? activeSeat,
    int? round,
    Map<int, DeckState>? decks,
    List<NobleId>? nobles,
    Map<TokenColor, int>? publicTokens,
    Map<SeatId, PlayerState>? players,
    SeatId? endTriggeredBySeat,
    bool clearEndTrigger = false,
  }) =>
      SplendorState(
        seats: seats,
        activeSeat: activeSeat ?? this.activeSeat,
        round: round ?? this.round,
        decks: decks ?? this.decks,
        nobles: nobles ?? this.nobles,
        publicTokens: publicTokens ?? this.publicTokens,
        players: players ?? this.players,
        endTriggeredBySeat: clearEndTrigger
            ? null
            : (endTriggeredBySeat ?? this.endTriggeredBySeat),
      );

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'seats': seats,
        'activeSeat': activeSeat,
        'round': round,
        'decks': decks.map(
          (k, v) => MapEntry(k.toString(), <String, Object?>{
            'remaining': v.remaining,
            'revealed': v.revealed,
          }),
        ),
        'nobles': nobles,
        'publicTokens': publicTokens.map((k, v) => MapEntry(k.name, v)),
        'players': players.map((k, v) => MapEntry(k, v.toJson())),
        if (endTriggeredBySeat != null)
          'endTriggeredBySeat': endTriggeredBySeat,
      };
}
