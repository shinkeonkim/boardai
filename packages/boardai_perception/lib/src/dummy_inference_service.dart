import 'package:boardai_contracts/boardai_contracts.dart';

class DummyInferenceService implements InferenceService {
  const DummyInferenceService();

  @override
  Future<List<Detection>> detect(FrameImage frame) async => const <Detection>[];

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
