import '../contract/token_color.dart';

class HsvSwatch {
  const HsvSwatch({
    required this.color,
    required this.hueLow,
    required this.hueHigh,
    required this.saturationMin,
    required this.valueMin,
  });

  final TokenColor color;
  final int hueLow;
  final int hueHigh;
  final int saturationMin;
  final int valueMin;

  bool matches(int h, int s, int v) {
    if (s < saturationMin || v < valueMin) return false;
    if (hueLow <= hueHigh) return h >= hueLow && h <= hueHigh;
    return h >= hueLow || h <= hueHigh;
  }
}

class SplendorColorSwatches {
  const SplendorColorSwatches._();

  static const List<HsvSwatch> gems = <HsvSwatch>[
    HsvSwatch(
        color: TokenColor.red,
        hueLow: 340,
        hueHigh: 20,
        saturationMin: 40,
        valueMin: 40),
    HsvSwatch(
        color: TokenColor.green,
        hueLow: 80,
        hueHigh: 170,
        saturationMin: 30,
        valueMin: 30),
    HsvSwatch(
        color: TokenColor.blue,
        hueLow: 190,
        hueHigh: 260,
        saturationMin: 35,
        valueMin: 30),
    HsvSwatch(
        color: TokenColor.gold,
        hueLow: 30,
        hueHigh: 60,
        saturationMin: 45,
        valueMin: 55),
  ];

  static const HsvSwatch whiteSwatch = HsvSwatch(
    color: TokenColor.white,
    hueLow: 0,
    hueHigh: 359,
    saturationMin: 0,
    valueMin: 78,
  );

  static const HsvSwatch blackSwatch = HsvSwatch(
    color: TokenColor.black,
    hueLow: 0,
    hueHigh: 359,
    saturationMin: 0,
    valueMin: 0,
  );

  static bool isBlackish(int s, int v) => v <= 30 && s <= 45;

  static bool isWhitish(int s, int v) => v >= 75 && s <= 25;
}
