import 'package:boardai_contracts/boardai_contracts.dart';

import '../contract/token_color.dart';
import 'color_classifier.dart';

enum SplendorComponentKind { card, noble, token, hand, unknown }

class SplendorDetectionClasses {
  const SplendorDetectionClasses._();

  static const String cardLevel1 = 'card_l1';
  static const String cardLevel2 = 'card_l2';
  static const String cardLevel3 = 'card_l3';
  static const String cardBackLevel1 = 'card_back_l1';
  static const String cardBackLevel2 = 'card_back_l2';
  static const String cardBackLevel3 = 'card_back_l3';
  static const String tokenWhite = 'token_white';
  static const String tokenBlue = 'token_blue';
  static const String tokenGreen = 'token_green';
  static const String tokenRed = 'token_red';
  static const String tokenBlack = 'token_black';
  static const String tokenGold = 'token_gold';
  static const String noble = 'noble_tile';
  static const String hand = 'hand';

  static String tokenClass(TokenColor color) => switch (color) {
        TokenColor.white => tokenWhite,
        TokenColor.blue => tokenBlue,
        TokenColor.green => tokenGreen,
        TokenColor.red => tokenRed,
        TokenColor.black => tokenBlack,
        TokenColor.gold => tokenGold,
      };
}

class RegionSample {
  const RegionSample({
    required this.bbox,
    required this.averageColor,
    required this.aspectRatio,
    required this.relativeArea,
  });

  final BoundingBox bbox;
  final ColorSample averageColor;
  final double aspectRatio;
  final double relativeArea;
}

class SplendorShapeClassifier {
  const SplendorShapeClassifier();

  SplendorComponentKind classify(RegionSample region) {
    final ar = region.aspectRatio;
    if (ar >= 0.55 && ar <= 0.85 && region.relativeArea >= 0.02) {
      return SplendorComponentKind.card;
    }
    if (ar >= 0.85 &&
        ar <= 1.15 &&
        region.relativeArea >= 0.02 &&
        region.relativeArea < 0.15) {
      return SplendorComponentKind.noble;
    }
    if (ar >= 0.85 && ar <= 1.15 && region.relativeArea < 0.02) {
      return SplendorComponentKind.token;
    }
    return SplendorComponentKind.unknown;
  }
}

class SplendorHeuristicRecognizer {
  const SplendorHeuristicRecognizer({
    this.colorClassifier = const SplendorColorClassifier(),
    this.shapeClassifier = const SplendorShapeClassifier(),
  });

  final SplendorColorClassifier colorClassifier;
  final SplendorShapeClassifier shapeClassifier;

  Recognition classifyRegion(RegionSample region) {
    final kind = shapeClassifier.classify(region);
    final color = colorClassifier.classify(region.averageColor);

    switch (kind) {
      case SplendorComponentKind.token:
        if (color != null) {
          return Recognition(
            label: SplendorDetectionClasses.tokenClass(color.color),
            confidence: color.confidence,
            attributes: <String, Object?>{
              'kind': 'token',
              'color': color.color.name
            },
          );
        }
        return const Recognition(
          label: 'token_unknown',
          confidence: 0.3,
          attributes: <String, Object?>{'kind': 'token'},
        );
      case SplendorComponentKind.card:
        return const Recognition(
          label: SplendorDetectionClasses.cardLevel1,
          confidence: 0.4,
          attributes: <String, Object?>{
            'kind': 'card',
            'note':
                'level-detection needs backside catalog (real scans pending)',
          },
        );
      case SplendorComponentKind.noble:
        return const Recognition(
          label: SplendorDetectionClasses.noble,
          confidence: 0.55,
          attributes: <String, Object?>{'kind': 'noble'},
        );
      case SplendorComponentKind.hand:
        return const Recognition(
          label: SplendorDetectionClasses.hand,
          confidence: 0.9,
          attributes: <String, Object?>{'kind': 'hand'},
        );
      case SplendorComponentKind.unknown:
        return const Recognition(
          label: 'unknown',
          confidence: 0.1,
          attributes: <String, Object?>{'kind': 'unknown'},
        );
    }
  }
}

class SplendorFakeRecognizer implements InferenceService {
  const SplendorFakeRecognizer();

  @override
  Future<List<Detection>> detect(FrameImage frame) async => const <Detection>[
        Detection(
          klass: SplendorDetectionClasses.tokenGold,
          bbox: BoundingBox(x: 0.4, y: 0.4, w: 0.1, h: 0.1),
          confidence: 0.5,
        ),
      ];

  @override
  Future<Recognition> recognize(
    FrameImage image,
    BoundingBox bbox, {
    RecognitionHint hint = const RecognitionHint(),
  }) async {
    return const Recognition(label: 'unknown', confidence: 0);
  }

  @override
  Future<void> dispose() async {}
}
