import 'package:meta/meta.dart';

@immutable
class BoundingBox {
  const BoundingBox({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final double x;
  final double y;
  final double w;
  final double h;

  Map<String, Object?> toJson() => <String, Object?>{
        'x': x,
        'y': y,
        'w': w,
        'h': h,
      };
}

@immutable
class Detection {
  const Detection({
    required this.klass,
    required this.bbox,
    required this.confidence,
  });

  final String klass;
  final BoundingBox bbox;
  final double confidence;
}

@immutable
class Recognition {
  const Recognition({
    required this.label,
    required this.confidence,
    this.attributes = const <String, Object?>{},
  });

  final String label;
  final double confidence;
  final Map<String, Object?> attributes;
}

@immutable
class Observation {
  const Observation({
    required this.detections,
    required this.recognitions,
    required this.frameId,
    required this.timestamp,
  });

  final List<Detection> detections;
  final List<Recognition> recognitions;
  final String frameId;
  final DateTime timestamp;
}
