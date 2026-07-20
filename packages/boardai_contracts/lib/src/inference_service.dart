import 'perception.dart';

class FrameImage {
  const FrameImage({
    required this.bytes,
    required this.width,
    required this.height,
    required this.pixelFormat,
  });

  final List<int> bytes;
  final int width;
  final int height;
  final String pixelFormat;
}

class RecognitionHint {
  const RecognitionHint({this.expectedClasses = const <String>[]});

  final List<String> expectedClasses;
}

abstract class InferenceService {
  Future<List<Detection>> detect(FrameImage frame);

  Future<Recognition> recognize(
    FrameImage image,
    BoundingBox bbox, {
    RecognitionHint hint = const RecognitionHint(),
  });

  Future<void> dispose();
}
