import 'dart:math' as math;

import '../contract/token_color.dart';
import 'color_swatch.dart';

class ColorSample {
  const ColorSample(
      {required this.hue, required this.saturation, required this.value});

  final int hue;
  final int saturation;
  final int value;

  factory ColorSample.fromRgb(int r, int g, int b) {
    final rf = r / 255.0;
    final gf = g / 255.0;
    final bf = b / 255.0;
    final maxV = math.max(rf, math.max(gf, bf));
    final minV = math.min(rf, math.min(gf, bf));
    final delta = maxV - minV;

    double hue;
    if (delta < 1e-6) {
      hue = 0;
    } else if (maxV == rf) {
      hue = 60 * (((gf - bf) / delta) % 6);
    } else if (maxV == gf) {
      hue = 60 * ((bf - rf) / delta + 2);
    } else {
      hue = 60 * ((rf - gf) / delta + 4);
    }
    if (hue < 0) hue += 360;

    final saturation = maxV < 1e-6 ? 0.0 : delta / maxV;
    return ColorSample(
      hue: hue.round(),
      saturation: (saturation * 100).round(),
      value: (maxV * 100).round(),
    );
  }
}

class ColorClassification {
  const ColorClassification({required this.color, required this.confidence});

  final TokenColor color;
  final double confidence;
}

class SplendorColorClassifier {
  const SplendorColorClassifier();

  ColorClassification? classify(ColorSample sample) {
    if (SplendorColorSwatches.isBlackish(sample.saturation, sample.value)) {
      return const ColorClassification(
          color: TokenColor.black, confidence: 0.75);
    }
    if (SplendorColorSwatches.isWhitish(sample.saturation, sample.value)) {
      return const ColorClassification(
          color: TokenColor.white, confidence: 0.7);
    }
    for (final swatch in SplendorColorSwatches.gems) {
      if (swatch.matches(sample.hue, sample.saturation, sample.value)) {
        return ColorClassification(color: swatch.color, confidence: 0.8);
      }
    }
    return null;
  }
}
