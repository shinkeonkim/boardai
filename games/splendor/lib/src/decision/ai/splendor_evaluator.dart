import 'package:boardai_contracts/boardai_contracts.dart';

import '../../contract/splendor_catalog.dart';
import '../../contract/splendor_state.dart';
import '../../contract/token_color.dart';

class EvalWeights {
  const EvalWeights({
    required this.prestige,
    required this.totalBonuses,
    required this.distinctBonusTypes,
    required this.nobleProximity,
    required this.cardEfficiency,
    required this.deckAwareness,
    required this.tokenOverstockPenalty,
    required this.opponentProximity,
  });

  final double prestige;
  final double totalBonuses;
  final double distinctBonusTypes;
  final double nobleProximity;
  final double cardEfficiency;
  final double deckAwareness;
  final double tokenOverstockPenalty;
  final double opponentProximity;

  static const EvalWeights aggressive = EvalWeights(
    prestige: 1.4,
    totalBonuses: 0.9,
    distinctBonusTypes: 1.1,
    nobleProximity: 1.3,
    cardEfficiency: 1.0,
    deckAwareness: 1.0,
    tokenOverstockPenalty: 0.25,
    opponentProximity: 0.5,
  );

  static const EvalWeights balanced = EvalWeights(
    prestige: 1.0,
    totalBonuses: 1.0,
    distinctBonusTypes: 1.0,
    nobleProximity: 1.0,
    cardEfficiency: 1.0,
    deckAwareness: 0.7,
    tokenOverstockPenalty: 0.3,
    opponentProximity: 0.3,
  );

  static const EvalWeights economic = EvalWeights(
    prestige: 0.8,
    totalBonuses: 1.4,
    distinctBonusTypes: 1.3,
    nobleProximity: 0.9,
    cardEfficiency: 1.2,
    deckAwareness: 1.1,
    tokenOverstockPenalty: 0.15,
    opponentProximity: 0.2,
  );

  static EvalWeights forPersonality(Personality p) {
    if (p.id == Personality.aggressive.id) return aggressive;
    if (p.id == Personality.economic.id) return economic;
    return balanced;
  }
}

class SplendorEvaluator {
  const SplendorEvaluator({this.weights = EvalWeights.balanced});

  final EvalWeights weights;

  double score(SplendorState state, SeatId seat) {
    final player = state.players[seat]!;

    final prestigeTerm = weights.prestige * player.prestige;

    final totalBonuses = player.bonuses.values.fold<int>(0, (a, b) => a + b);
    final bonusTerm = weights.totalBonuses * totalBonuses;

    final distinctBonuses =
        player.bonuses.entries.where((e) => e.value > 0).length;
    final diversityTerm = weights.distinctBonusTypes * distinctBonuses;

    final cardEff =
        player.owned.isEmpty ? 0.0 : player.prestige / player.owned.length;
    final cardEffTerm = weights.cardEfficiency * cardEff;

    final nobleTerm = weights.nobleProximity * _nobleProximity(state, player);
    final deckTerm = weights.deckAwareness * _deckAwareness(state, player);
    final overstockTerm =
        weights.tokenOverstockPenalty * _overstockPenalty(player);
    final opponentTerm =
        weights.opponentProximity * _opponentThreat(state, seat);

    return prestigeTerm +
        bonusTerm +
        diversityTerm +
        cardEffTerm +
        nobleTerm +
        deckTerm -
        overstockTerm -
        opponentTerm;
  }

  double _nobleProximity(SplendorState state, PlayerState player) {
    if (state.nobles.isEmpty) return 0;
    var best = 0.0;
    for (final nobleId in state.nobles) {
      final noble = SplendorCatalog.nobleById(nobleId);
      var need = 0;
      var have = 0;
      for (final entry in noble.requirement.entries) {
        need += entry.value;
        final owned = player.bonuses[entry.key] ?? 0;
        have += owned >= entry.value ? entry.value : owned;
      }
      final ratio = need == 0 ? 0.0 : have / need;
      if (ratio > best) best = ratio;
    }
    return best * 3;
  }

  double _deckAwareness(SplendorState state, PlayerState player) {
    var reach = 0.0;
    for (final level in const <int>[1, 2, 3]) {
      for (final cardId in state.decks[level]!.revealed) {
        final card = SplendorCatalog.cardById(cardId);
        final deficit = _paymentDeficit(player, card);
        if (deficit == 0) {
          reach += level.toDouble();
        } else if (deficit <= 2) {
          reach += level.toDouble() / (deficit + 1);
        }
      }
    }
    return reach;
  }

  int _paymentDeficit(PlayerState player, CardInfo card) {
    var deficit = 0;
    for (final entry in card.cost.entries) {
      final raw = entry.value - (player.bonuses[entry.key] ?? 0);
      if (raw <= 0) continue;
      final own = player.tokens[entry.key] ?? 0;
      if (raw > own) deficit += raw - own;
    }
    final gold = player.tokens[TokenColor.gold] ?? 0;
    return deficit > gold ? deficit - gold : 0;
  }

  double _overstockPenalty(PlayerState player) {
    final total = player.totalTokens();
    return total > 8 ? (total - 8).toDouble() : 0;
  }

  double _opponentThreat(SplendorState state, SeatId self) {
    var max = 0;
    for (final entry in state.players.entries) {
      if (entry.key == self) continue;
      if (entry.value.prestige > max) max = entry.value.prestige;
    }
    return max.toDouble();
  }
}
