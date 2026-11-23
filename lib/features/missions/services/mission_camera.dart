import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// The camera refused access (permission denied or restricted).
class CameraAccessDenied implements Exception {
  const CameraAccessDenied(this.code);
  final String code;
}

/// The camera could not start (busy, missing, hardware error).
class CameraStartFailed implements Exception {
  const CameraStartFailed(this.message);
  final String message;
}

/// Live camera used by missions. Capture only: there is no gallery API.
abstract interface class MissionCamera {
  Future<void> initialize();
  bool get isReady;
  Widget preview();

  /// Takes a new photo and returns the path of the temporary JPEG.
  Future<String> takePicture();
  Future<void> dispose();
}

typedef MissionCameraFactory = MissionCamera Function();

/// Rear camera via the official `camera` plugin, photo only (no audio,
/// so no microphone permission is ever requested).
class PluginMissionCamera implements MissionCamera {
  CameraController? _controller;

  static MissionCameraFactory factory = PluginMissionCamera.new;

  static bool _isPermission(String code) {
    final c = code.toLowerCase();
    return c.contains('denied') || c.contains('restricted') || c.contains('permission');
  }

  @override
  Future<void> initialize() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw const CameraStartFailed('no_camera');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _controller = controller;
      await controller.initialize();
      try {
        await controller.setFlashMode(FlashMode.off);
      } on CameraException {
        // Some devices have no flash; not a problem for missions.
      }
    } on CameraException catch (e) {
      if (_isPermission(e.code)) throw CameraAccessDenied(e.code);
      throw CameraStartFailed('${e.code}: ${e.description}');
    }
  }

  @override
  bool get isReady => _controller?.value.isInitialized ?? false;

  @override
  Widget preview() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return const SizedBox.shrink();
    final size = c.value.previewSize;
    // previewSize is reported in landscape; the screen is portrait.
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size?.height ?? 1080,
          height: size?.width ?? 1920,
          child: CameraPreview(c),
        ),
      ),
    );
  }

  @override
  Future<String> takePicture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) throw const CameraStartFailed('not_ready');
    if (c.value.isTakingPicture) throw const CameraStartFailed('busy');
    try {
      final file = await c.takePicture();
      return file.path;
    } on CameraException catch (e) {
      throw CameraStartFailed('${e.code}: ${e.description}');
    }
  }

  @override
  Future<void> dispose() async {
    final c = _controller;
    _controller = null;
    await c?.dispose();
  }
}
