import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:splendor/splendor.dart';

class PerceptionOnlyScreen extends StatefulWidget {
  const PerceptionOnlyScreen({super.key});

  @override
  State<PerceptionOnlyScreen> createState() => _PerceptionOnlyScreenState();
}

class _PerceptionOnlyScreenState extends State<PerceptionOnlyScreen> {
  CameraController? _controller;
  String _status = 'Initializing camera...';
  final SplendorFakeRecognizer _recognizer = const SplendorFakeRecognizer();
  int _detectionCount = 0;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (kIsWeb) {
      setState(() => _status = 'Web preview is not supported in this demo.');
      return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _status = 'No camera available on this device.');
        return;
      }
      final controller = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      final detections = await _recognizer.detect(
        const FakeFrame().toFrameImage(),
      );
      setState(() {
        _controller = controller;
        _detectionCount = detections.length;
        _status =
            'Camera ready. Recognizer returned ${detections.length} detection(s).';
      });
    } on CameraException catch (e) {
      setState(() => _status = 'Camera error: ${e.description ?? e.code}');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Perception-Only')),
      body: Column(
        children: <Widget>[
          Expanded(
            child: controller == null || !controller.value.isInitialized
                ? Center(child: Text(_status))
                : Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      CameraPreview(controller),
                      Align(
                        alignment: Alignment.topCenter,
                        child: _StatusBanner(
                          status:
                              'Fake recognizer active - $_detectionCount detection(s)',
                        ),
                      ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(_status, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.black.withValues(alpha: 0.5),
      padding: const EdgeInsets.all(8),
      child: Text(
        status,
        style: const TextStyle(color: Colors.white),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class FakeFrame {
  const FakeFrame();

  FrameImage toFrameImage() {
    return const FrameImage(
        bytes: <int>[], width: 0, height: 0, pixelFormat: 'yuv420');
  }
}
