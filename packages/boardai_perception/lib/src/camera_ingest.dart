import 'dart:async';

import 'package:camera/camera.dart';

class CameraIngest {
  CameraIngest({this.preferredResolution = ResolutionPreset.high});

  final ResolutionPreset preferredResolution;
  CameraController? _controller;

  Future<List<CameraDescription>> listCameras() => availableCameras();

  Future<CameraController> start(CameraDescription description) async {
    final controller = CameraController(
      description,
      preferredResolution,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await controller.initialize();
    _controller = controller;
    return controller;
  }

  Future<void> stop() async {
    await _controller?.dispose();
    _controller = null;
  }
}
