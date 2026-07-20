import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:meta/meta.dart';

import 'token_color.dart';

enum MoveKind { take3, take2, reserve, buy, returnTokens }

@immutable
class SplendorMove implements Move {
  const SplendorMove._({
    required this.kind,
    this.colors = const <TokenColor>[],
    this.color,
    this.cardId,
    this.source,
    this.level,
    this.payment = const <TokenColor, int>{},
    this.returned = const <TokenColor, int>{},
  });

  const SplendorMove.take3(List<TokenColor> colors)
      : this._(kind: MoveKind.take3, colors: colors);

  const SplendorMove.take2(TokenColor color)
      : this._(kind: MoveKind.take2, color: color);

  const SplendorMove.reserveBoard(String cardId)
      : this._(kind: MoveKind.reserve, cardId: cardId, source: 'board');

  const SplendorMove.reserveDeck(int level)
      : this._(kind: MoveKind.reserve, level: level, source: 'deck');

  const SplendorMove.buy({
    required String cardId,
    required String source,
    required Map<TokenColor, int> payment,
  }) : this._(
            kind: MoveKind.buy,
            cardId: cardId,
            source: source,
            payment: payment);

  const SplendorMove.returnTokens(Map<TokenColor, int> returned)
      : this._(kind: MoveKind.returnTokens, returned: returned);

  final MoveKind kind;
  final List<TokenColor> colors;
  final TokenColor? color;
  final String? cardId;
  final String? source;
  final int? level;
  final Map<TokenColor, int> payment;
  final Map<TokenColor, int> returned;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'kind': kind.name,
        if (colors.isNotEmpty) 'colors': colors.map((c) => c.name).toList(),
        if (color != null) 'color': color!.name,
        if (cardId != null) 'cardId': cardId,
        if (source != null) 'source': source,
        if (level != null) 'level': level,
        if (payment.isNotEmpty)
          'payment': payment.map((k, v) => MapEntry(k.name, v)),
        if (returned.isNotEmpty)
          'returned': returned.map((k, v) => MapEntry(k.name, v)),
      };
}
