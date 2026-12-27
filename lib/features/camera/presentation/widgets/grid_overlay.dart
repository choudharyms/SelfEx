// grid_overlay.dart � Rule-of-thirds grid overlay
import 'package:flutter/material.dart';

class GridOverlay extends StatelessWidget {
  final bool visible;
  const GridOverlay({super.key, required this.visible});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 250),
      child: IgnorePointer(
        child: CustomPaint(
          painter: _GridPainter(),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 0.6;

    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    // Vertical thirds
    for (int i = 1; i <= 2; i++) {
      final x = size.width * i / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    // Horizontal thirds
    for (int i = 1; i <= 2; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    // Intersection dots
    for (int x = 1; x <= 2; x++) {
      for (int y = 1; y <= 2; y++) {
        canvas.drawCircle(
          Offset(size.width * x / 3, size.height * y / 3),
          2.5,
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}
