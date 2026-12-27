// aspect_ratio_crop_overlay.dart — Semi-opaque crop bars for non-9:16 modes
import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';

class AspectRatioCropOverlay extends StatelessWidget {
  final CameraAspectRatio aspectRatio;

  const AspectRatioCropOverlay({super.key, required this.aspectRatio});

  @override
  Widget build(BuildContext context) {
    if (aspectRatio == CameraAspectRatio.ratio9x16) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = constraints.maxWidth;
        final screenH = constraints.maxHeight;

        // In a portrait-locked app, Orientation.landscape might never happen,
        // so we should rely on the aspect ratio logic: 
        // A physical phone screen is typically 9:16.
        // If the user wants 16:9, but holds the phone sideways, they want full screen.
        // We need to know the deviceAngle from the camera provider, but we don't have it here.
        // Actually, the simplest fix is to realize that CameraAspectRatio.ratio16x9 
        // means "use the full sensor width". In a portrait-locked app, the full screen IS 9:16.
        // If they rotate the phone, the physical screen is still 9:16 but sideways.
        // So they NEVER want crop bars for 16:9 video because the screen is already 16:9 (sideways) or 9:16 (upright).
        final double cropH;
        switch (aspectRatio) {
          case CameraAspectRatio.ratio16x9:
            // 16:9 on a mobile phone means full screen, whether held portrait (9:16) or landscape (16:9).
            // So NO crop bars.
            return const SizedBox.shrink();
          case CameraAspectRatio.ratio1x1:
            cropH = screenW;
          case CameraAspectRatio.ratio4x3:
            cropH = screenW * (3 / 4);
          case CameraAspectRatio.ratio9x16:
            // 9:16 on a mobile phone means full screen.
            return const SizedBox.shrink();
        }

        final verticalBar = ((screenH - cropH) / 2).clamp(0.0, screenH);
        if (verticalBar <= 0) return const SizedBox.shrink();

        return Stack(
          children: [
            Positioned(
              top: 0, left: 0, right: 0, height: verticalBar,
              child: Container(color: Colors.black.withValues(alpha: 0.55)),
            ),
            Positioned(
              bottom: 0, left: 0, right: 0, height: verticalBar,
              child: Container(color: Colors.black.withValues(alpha: 0.55)),
            ),
          ],
        );
      },
    );
  }
}