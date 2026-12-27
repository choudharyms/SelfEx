// donut_upload_indicator.dart — Small top-center donut upload badge
// Shows upload progress as a thin donut ring with a cloud icon centre.
// Replaces the large "breathing cloud" for a cleaner, premium feel.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_theme.dart';

/// A compact donut-shaped upload indicator shown at the top of the camera.
/// Hidden when not uploading; smoothly animates in/out.
class DonutUploadIndicator extends StatefulWidget {
  final bool isUploading;
  final bool isOffline;
  final double progress; // 0.0 – 1.0
  final int pendingCount;

  const DonutUploadIndicator({
    super.key,
    required this.isUploading,
    required this.isOffline,
    required this.progress,
    required this.pendingCount,
  });

  @override
  State<DonutUploadIndicator> createState() => _DonutUploadIndicatorState();
}

class _DonutUploadIndicatorState extends State<DonutUploadIndicator> {
  bool _showPercentage = false;

  @override
  Widget build(BuildContext context) {
    final show = widget.isUploading || widget.isOffline;

    return AnimatedOpacity(
      opacity: show ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 400),
      child: show
          ? GestureDetector(
              onTap: () => setState(() => _showPercentage = !_showPercentage),
              child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.55),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.5,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Donut progress arc
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CustomPaint(
                      painter: _DonutPainter(
                        progress: widget.isOffline ? 0 : widget.progress,
                        isOffline: widget.isOffline,
                      ),
                    ),
                  ),
                  // Centre icon or text
                  _showPercentage
                      ? Text(
                          '${(widget.progress * 100).toInt()}%',
                          style: SelfexTextStyles.caption(context).copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: widget.isOffline
                                ? context.colors.error
                                : widget.progress >= 1.0
                                    ? Colors.green
                                    : Colors.blue,
                          ),
                        )
                      : Icon(
                          widget.isOffline
                              ? Icons.cloud_off_outlined
                              : widget.progress >= 1.0
                                  ? Icons.cloud_done_outlined
                                  : Icons.cloud_upload_outlined,
                          size: 14,
                          color: widget.isOffline
                              ? context.colors.error
                              : widget.progress >= 1.0
                                  ? Colors.green
                                  : Colors.blue,
                        ),
                ],
              ),
            ))
              .animate(onPlay: (c) => widget.isUploading ? c.repeat() : null)
              .then()
          : const SizedBox(width: 40, height: 40),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double progress;
  final bool isOffline;

  const _DonutPainter({required this.progress, required this.isOffline});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 2.5;
    final radius = (size.width / 2) - strokeWidth;

    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    if (isOffline) return;

    // Progress arc
    final color = progress >= 1.0 ? Colors.green : Colors.blue;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.isOffline != isOffline;
}
