// breathing_logo.dart — Selfex signature breathing cloud icon
// PRD.md §6.4: The Breathing Cloud Icon (gentle pulse animation)

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_theme.dart';

/// The Selfex signature logo — a cloud icon that "breathes" with a slow
/// scale pulse. Used on the auth screen, splash, and camera overlay.
/// PRD.md §6.4: "at rest: small, soft cloud outline icon, gently pulsing (scale 1.0→1.08, 2s loop)"
class BreathingLogo extends StatelessWidget {
  final double size;
  final Color? color;

  const BreathingLogo({
    super.key,
    this.size = 56,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? context.colors.accent;
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer glow ring
        Container(
          width: size * 1.6,
          height: size * 1.6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: iconColor.withValues(alpha: 0.06),
          ),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1.0, 1.0),
              duration: 2000.ms,
              curve: Curves.easeInOut,
            ),

        // Inner glow
        Container(
          width: size * 1.2,
          height: size * 1.2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: iconColor.withValues(alpha: 0.08),
          ),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(
              begin: const Offset(0.95, 0.95),
              end: const Offset(1.05, 1.05),
              duration: 2000.ms,
              curve: Curves.easeInOut,
            ),

        // Cloud icon
        CustomPaint(
          size: Size(size, size),
          painter: _CloudPainter(color: iconColor),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(
              begin: const Offset(1.0, 1.0),
              end: const Offset(1.08, 1.08),
              duration: 2000.ms,
              curve: Curves.easeInOut,
            ),
      ],
    );
  }
}

/// Custom cloud painter — a simple, clean cloud outline in the Selfex style.
class _CloudPainter extends CustomPainter {
  final Color color;

  _CloudPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path();

    // Cloud shape: based on three overlapping circles
    // Bottom flat base from left to right
    path.moveTo(w * 0.18, h * 0.68);
    path.lineTo(w * 0.82, h * 0.68);

    // Right arc
    path.arcToPoint(
      Offset(w * 0.75, h * 0.42),
      radius: Radius.circular(w * 0.22),
      clockwise: false,
    );

    // Top-right bump
    path.arcToPoint(
      Offset(w * 0.52, h * 0.30),
      radius: Radius.circular(w * 0.20),
      clockwise: false,
    );

    // Top-left bump
    path.arcToPoint(
      Offset(w * 0.28, h * 0.42),
      radius: Radius.circular(w * 0.18),
      clockwise: false,
    );

    // Left arc back to base
    path.arcToPoint(
      Offset(w * 0.18, h * 0.68),
      radius: Radius.circular(w * 0.20),
      clockwise: false,
    );

    canvas.drawPath(path, paint);

    // Upload arrow — small upward arrow inside the cloud
    final arrowPaint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final arrowPath = Path()
      ..moveTo(w * 0.50, h * 0.62)
      ..lineTo(w * 0.50, h * 0.42)
      ..moveTo(w * 0.38, h * 0.52)
      ..lineTo(w * 0.50, h * 0.40)
      ..lineTo(w * 0.62, h * 0.52);

    canvas.drawPath(arrowPath, arrowPaint);
  }

  @override
  bool shouldRepaint(_CloudPainter oldDelegate) => oldDelegate.color != color;
}
