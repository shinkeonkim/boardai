import 'package:boardai_contracts/boardai_contracts.dart';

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

  static const List<String> all = <String>[
    cardLevel1,
    cardLevel2,
    cardLevel3,
    cardBackLevel1,
    cardBackLevel2,
    cardBackLevel3,
    tokenWhite,
    tokenBlue,
    tokenGreen,
    tokenRed,
    tokenBlack,
    tokenGold,
    noble,
    hand,
  ];
}

class SplendorFakeRecognizer implements InferenceService {
  const SplendorFakeRecognizer();

  @override
  Future<List<Detection>> detect(FrameImage frame) async {
    return const <Detection>[
      Detection(
        klass: SplendorDetectionClasses.tokenGold,
        bbox: BoundingBox(x: 0.4, y: 0.4, w: 0.1, h: 0.1),
        confidence: 0.5,
      ),
    ];
  }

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
