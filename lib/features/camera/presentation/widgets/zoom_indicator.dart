// zoom_indicator.dart — Interactive zoom indicator pill with persistent visibility & tap cycling
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ZoomIndicator extends StatefulWidget {
  final double zoomLevel;
  final bool visible;
  final VoidCallback? onTap;

  const ZoomIndicator({
    super.key,
    required this.zoomLevel,
    required this.visible,
    this.onTap,
  });

  @override
  State<ZoomIndicator> createState() => _ZoomIndicatorState();
}

class _ZoomIndicatorState extends State<ZoomIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: widget.visible ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(ZoomIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) {
      _fadeCtrl.forward();
    } else if (!widget.visible && oldWidget.visible) {
      _fadeCtrl.reverse();
    }
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible && _fadeCtrl.isDismissed) return const SizedBox.shrink();

    final zoomText = widget.zoomLevel < 10
        ? '${widget.zoomLevel.toStringAsFixed(1)}x'
        : '${widget.zoomLevel.toStringAsFixed(0)}x';

    return FadeTransition(
      opacity: _fadeCtrl,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap?.call();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            zoomText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}
