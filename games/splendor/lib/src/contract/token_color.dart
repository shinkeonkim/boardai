enum TokenColor {
  white,
  blue,
  green,
  red,
  black,
  gold;

  static const List<TokenColor> gems = <TokenColor>[
    TokenColor.white,
    TokenColor.blue,
    TokenColor.green,
    TokenColor.red,
    TokenColor.black,
  ];

  bool get isGem => this != TokenColor.gold;
}
