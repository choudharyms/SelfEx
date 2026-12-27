// breathing_cloud_overlay.dart — camera screen cloud icon (top-left)
// PRD.md §6.4: "breathing cloud icon" in the upper-left corner

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/widgets/breathing_logo.dart';

/// Small breathing cloud icon positioned on the camera screen.
/// Shows upload status: idle (gentle pulse), uploading (fast pulse),
/// offline (with line-through).
/// PRD.md §6.4: "The Breathing Cloud Icon"
class BreathingCloudOverlay extends StatelessWidget {
  final bool isUploading;
  final bool isOffline;

  const BreathingCloudOverlay({
    super.key,
    required this.isUploading,
    required this.isOffline,
  });

  @override
  Widget build(BuildContext context) {
    final color = isOffline
        ? context.colors.textSecondary
        : isUploading
            ? context.colors.uploadActive
            : context.colors.accent;

    return Stack(
      alignment: Alignment.center,
      children: [
        BreathingLogo(
          size: 32,
          color: color,
        ),
        if (isOffline)
          Positioned.fill(
            child: CustomPaint(
              painter: _StrikePainter(color: context.colors.textSecondary),
            ),
          ),
      ],
    );
  }
}

class _StrikePainter extends CustomPainter {
  final Color color;
  _StrikePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.2, size.height * 0.2),
      Offset(size.width * 0.8, size.height * 0.8),
      paint,
    );
  }

  @override
  bool shouldRepaint(_StrikePainter old) => old.color != color;
}
