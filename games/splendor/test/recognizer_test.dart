import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:splendor/splendor.dart';

RegionSample _token({required int r, required int g, required int b}) =>
    RegionSample(
      bbox: const BoundingBox(x: 0, y: 0, w: 0.05, h: 0.05),
      averageColor: ColorSample.fromRgb(r, g, b),
      aspectRatio: 1.0,
      relativeArea: 0.005,
    );

RegionSample _card() => RegionSample(
      bbox: const BoundingBox(x: 0.2, y: 0.2, w: 0.15, h: 0.22),
      averageColor: ColorSample.fromRgb(200, 200, 200),
      aspectRatio: 0.68,
      relativeArea: 0.033,
    );

RegionSample _noble() => RegionSample(
      bbox: const BoundingBox(x: 0.3, y: 0.3, w: 0.18, h: 0.19),
      averageColor: ColorSample.fromRgb(120, 90, 60),
      aspectRatio: 0.95,
      relativeArea: 0.034,
    );

void main() {
  const recognizer = SplendorHeuristicRecognizer();

  test('classifies primary gem tokens by average color', () {
    expect(recognizer.classifyRegion(_token(r: 220, g: 30, b: 30)).label,
        SplendorDetectionClasses.tokenRed);
    expect(recognizer.classifyRegion(_token(r: 30, g: 200, b: 60)).label,
        SplendorDetectionClasses.tokenGreen);
    expect(recognizer.classifyRegion(_token(r: 30, g: 60, b: 220)).label,
        SplendorDetectionClasses.tokenBlue);
    expect(recognizer.classifyRegion(_token(r: 20, g: 20, b: 20)).label,
        SplendorDetectionClasses.tokenBlack);
    expect(recognizer.classifyRegion(_token(r: 240, g: 240, b: 240)).label,
        SplendorDetectionClasses.tokenWhite);
    expect(recognizer.classifyRegion(_token(r: 220, g: 180, b: 40)).label,
        SplendorDetectionClasses.tokenGold);
  });

  test(
      'distinguishes card-shaped (portrait rectangle) from square-shaped regions',
      () {
    expect(recognizer.classifyRegion(_card()).attributes['kind'], 'card');
    expect(recognizer.classifyRegion(_noble()).attributes['kind'], 'noble');
  });

  test('ColorSample.fromRgb computes HSV consistently', () {
    final red = ColorSample.fromRgb(255, 0, 0);
    final green = ColorSample.fromRgb(0, 255, 0);
    final blue = ColorSample.fromRgb(0, 0, 255);

    expect(red.hue, inInclusiveRange(0, 5));
    expect(green.hue, inInclusiveRange(115, 125));
    expect(blue.hue, inInclusiveRange(235, 245));
  });
}
