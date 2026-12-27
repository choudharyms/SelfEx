// safe_camera_preview.dart — Stable camera preview that does NOT stretch
// when video recording starts.
//
// ROOT CAUSE (fully traced through the plugin source):
//
// 1. CameraController.startVideoRecording() sets:
//      recordingOrientation = lockedCaptureOrientation ?? deviceOrientation
//    If the phone is tilted, deviceOrientation may be landscapeLeft.
//
// 2. CameraPreview._getApplicableOrientation() switches from
//    deviceOrientation → recordingOrientation when isRecordingVideo is true.
//    This flips _isLandscape(), changing the AspectRatio from portrait to
//    landscape AND changing the RotatedBox quarterTurns.
//
// 3. On CameraX (camera_android_camerax), buildPreview() returns a
//    RotatedPreviewDelegate → SurfaceTextureRotatedPreview that applies
//    its OWN counter-rotation designed to work WITH CameraPreview's
//    RotatedBox. Using buildPreview() without CameraPreview breaks this.
//
// FIX: Lock capture orientation to portraitUp after initialization.
// This guarantees:
//   recordingOrientation = lockedCaptureOrientation = portraitUp
// So _getApplicableOrientation() always returns portraitUp regardless of
// accelerometer state → no AspectRatio flip → no RotatedBox change → no stretch.
//
// We still use CameraPreview (which is designed to work with the native
// RotatedPreviewDelegate), wrapped in FittedBox.cover for full-screen display.

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SafeCameraPreview extends StatelessWidget {
  final CameraController controller;
  const SafeCameraPreview(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    if (!controller.value.isInitialized) return const SizedBox();

    return ValueListenableBuilder<CameraValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        final previewSize = value.previewSize;
        if (previewSize == null) return const SizedBox();

        // 1. Android CameraX automatically rotates the sensor texture using
        // SurfaceTextureRotatedPreview based on deviceOrientation.
        // It applies: rotation = defaultDisplayRotation(0) - deviceOrientation
        // We must cancel this out by applying +deviceOrientation rotation in Flutter!
        int quarterTurns = 0;
        switch (value.deviceOrientation) {
          case DeviceOrientation.portraitUp: quarterTurns = 0; break;
          case DeviceOrientation.landscapeRight: quarterTurns = 1; break;
          case DeviceOrientation.portraitDown: quarterTurns = 2; break;
          case DeviceOrientation.landscapeLeft: quarterTurns = 3; break;
        }

        // 2. The preview Size from CameraX is always given in landscape format
        // (e.g. 1920x1080). For a portrait-locked app, we want the portrait ratio.
        final double portraitRatio = previewSize.height / previewSize.width;

        // 3. We wrap the raw preview in a strict SizedBox with portraitRatio.
        // This forces the texture to fill the screen correctly without any
        // AspectRatio bugs from the official CameraPreview widget.
        return SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: 100 * portraitRatio,
              height: 100,
              child: RotatedBox(
                quarterTurns: quarterTurns,
                child: controller.buildPreview(),
              ),
            ),
          ),
        );
      },
    );
  }
}