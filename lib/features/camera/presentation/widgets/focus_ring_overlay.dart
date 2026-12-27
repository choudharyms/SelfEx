// focus_ring_overlay.dart — Animated focus/exposure lock indicator with live EV slider
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class FocusRingOverlay extends StatefulWidget {
  final Offset? focusPoint; // [0,1]^2 normalised coordinates
  final bool isFocusLocked;
  final bool isExposureLocked;
  final bool show;
  final double exposureOffset;
  final double minExposureOffset;
  final double maxExposureOffset;

  const FocusRingOverlay({
    super.key,
    required this.focusPoint,
    required this.isFocusLocked,
    required this.isExposureLocked,
    required this.show,
    this.exposureOffset = 0.0,
    this.minExposureOffset = -2.0,
    this.maxExposureOffset = 2.0,
  });

  @override
  State<FocusRingOverlay> createState() => _FocusRingOverlayState();
}

class _FocusRingOverlayState extends State<FocusRingOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scaleAnim = Tween<double>(begin: 1.35, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _opacityAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.4)),
    );
  }

  @override
  void didUpdateWidget(FocusRingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.show && widget.focusPoint != null && widget.focusPoint != oldWidget.focusPoint) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.show || widget.focusPoint == null) return const SizedBox.shrink();

    final size = MediaQuery.of(context).size;
    final x = (widget.focusPoint!.dx * size.width).clamp(45.0, size.width - 55.0);
    final y = (widget.focusPoint!.dy * size.height).clamp(50.0, size.height - 120.0);

    final isLocked = widget.isFocusLocked || widget.isExposureLocked;
    final ringColor = isLocked ? const Color(0xFFFFD600) : Colors.white;

    // Calculate normalized position for the sun icon along the vertical slider track
    final evRange = (widget.maxExposureOffset - widget.minExposureOffset);
    final double normEv;
    if (evRange > 0) {
      // 1.0 at max exposure (top), 0.0 at min exposure (bottom)
      normEv = ((widget.exposureOffset - widget.minExposureOffset) / evRange).clamp(0.0, 1.0);
    } else {
      normEv = 0.5;
    }

    const sliderHeight = 60.0;
    // Map normalized EV to vertical offset from bottom (0 = bottom, 1 = top)
    final sunOffsetFromTop = (1.0 - normEv) * (sliderHeight - 16.0);

    return Positioned(
      left: x - 40,
      top: y - 40,
      child: IgnorePointer(
        ignoring: true,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) {
            return Opacity(
              opacity: _opacityAnim.value,
              child: Transform.scale(scale: _scaleAnim.value, child: child),
            );
          },
          child: SizedBox(
            width: 130,
            height: 80,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Focus brackets (80x80)
                CustomPaint(
                  size: const Size(80, 80),
                  painter: _BracketPainter(color: ringColor),
                ),

                // Exposure slider track & sun icon (to the right of brackets)
                Positioned(
                  left: 88,
                  top: 10,
                  child: SizedBox(
                    width: 40,
                    height: sliderHeight,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Vertical track line
                        Positioned(
                          left: 7.5,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 1.5,
                            decoration: BoxDecoration(
                              color: ringColor.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ),
                        // Sliding Sun Icon
                        Positioned(
                          left: 0,
                          top: sunOffsetFromTop,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.wb_sunny_rounded,
                                size: 16,
                                color: ringColor,
                              ),
                              if (widget.exposureOffset.abs() > 0.1) ...[
                                const SizedBox(width: 3),
                                Text(
                                  '${widget.exposureOffset > 0 ? '+' : ''}${widget.exposureOffset.toStringAsFixed(1)}',
                                  style: TextStyle(
                                    color: ringColor,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    shadows: const [
                                      Shadow(color: Colors.black87, blurRadius: 4),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // AE/AF Lock badge
                if (isLocked)
                  Positioned(
                    bottom: -24,
                    left: 0,
                    right: 50,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD600),
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.lock_rounded, size: 9, color: Colors.black),
                            const SizedBox(width: 3),
                            Text(
                              widget.isFocusLocked && widget.isExposureLocked
                                  ? 'AE/AF LOCK'
                                  : widget.isFocusLocked
                                      ? 'AF LOCK'
                                      : 'AE LOCK',
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 180.ms).scale(begin: const Offset(0.9, 0.9)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BracketPainter extends CustomPainter {
  final Color color;
  const _BracketPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round;

    // Subtle drop shadow for brackets to stand out against bright scenes
    final shadowPaint = Paint()
      ..color = Colors.black45
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    const bracketLen = 14.0;
    final w = size.width;
    final h = size.height;

    for (final p in [shadowPaint, paint]) {
      // Top-left
      canvas.drawLine(const Offset(0, bracketLen), const Offset(0, 0), p);
      canvas.drawLine(const Offset(0, 0), const Offset(bracketLen, 0), p);
      // Top-right
      canvas.drawLine(Offset(w - bracketLen, 0), Offset(w, 0), p);
      canvas.drawLine(Offset(w, 0), Offset(w, bracketLen), p);
      // Bottom-left
      canvas.drawLine(Offset(0, h - bracketLen), Offset(0, h), p);
      canvas.drawLine(Offset(0, h), Offset(bracketLen, h), p);
      // Bottom-right
      canvas.drawLine(Offset(w - bracketLen, h), Offset(w, h), p);
      canvas.drawLine(Offset(w, h), Offset(w, h - bracketLen), p);
    }
  }

  @override
  bool shouldRepaint(_BracketPainter old) => old.color != color;
}
