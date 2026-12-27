// upload_progress_ring.dart — thin arc around shutter showing upload progress
// PRD.md §6.4: The Upload Progress Ring
// "A thin circular arc drawn around the shutter button; fills as chunks upload"

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_theme.dart';

/// Thin circular arc drawn around the shutter button.
/// - Transparent at idle
/// - Progress arc (0→360°) fills as chunks upload
/// - Color: accent blue at 60% opacity → green on complete
/// PRD.md §6.4
class UploadProgressRing extends StatelessWidget {
  final double progress;   // 0.0 to 1.0
  final bool isUploading;
  final double size;

  const UploadProgressRing({
    super.key,
    required this.progress,
    required this.isUploading,
    this.size = 88,
  });

  @override
  Widget build(BuildContext context) {
    if (!isUploading && progress <= 0) {
      return SizedBox(width: size, height: size);
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress,
          color: progress >= 1.0 ? context.colors.uploadActive : context.colors.uploadRing,
          strokeWidth: 2.5,
        ),
      ),
    ).animate(target: isUploading ? 1 : 0).fade(
          begin: 0,
          end: 1,
          duration: 300.ms,
        );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - strokeWidth;

    // Background ring (dim track)
    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2; // Start from top
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}
