import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:boardai_perception/boardai_perception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DummyInferenceService returns empty detections', () async {
    const service = DummyInferenceService();
    const frame =
        FrameImage(bytes: <int>[], width: 0, height: 0, pixelFormat: 'yuv420');

    final detections = await service.detect(frame);
    final recognition = await service.recognize(
      frame,
      const BoundingBox(x: 0, y: 0, w: 0, h: 0),
    );

    expect(detections, isEmpty);
    expect(recognition.label, 'unknown');
    expect(recognition.confidence, 0);
  });
}
