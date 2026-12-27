// shutter_button.dart — Camera shutter with recording state animation
// PRD.md §6.3: Large circular shutter button

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';

/// The main shutter button.
/// - Photo mode: solid white circle
/// - Video mode idle: white circle with red record icon
/// - Video mode recording: pulsing red square (stop)
/// PRD.md §6.3: "large circular shutter button"
class ShutterButton extends StatelessWidget {
  final CaptureMode mode;
  final bool isRecording;
  final VoidCallback? onTap;
  final VoidCallback? onLongPressStart;

  const ShutterButton({
    super.key,
    required this.mode,
    required this.isRecording,
    this.onTap,
    this.onLongPressStart,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('btn_shutter'),
      onTap: onTap,
      onLongPressStart: onLongPressStart != null ? (_) => onLongPressStart!() : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _buttonColor,
          boxShadow: [
            BoxShadow(
              color: _glowColor(context).withValues(alpha: 0.5),
              blurRadius: isRecording ? 24 : 12,
              spreadRadius: isRecording ? 4 : 1,
            ),
          ],
        ),
        child: Center(child: _buildIcon(context)),
      )
          .animate(target: isRecording ? 1 : 0)
          .scale(
            begin: const Offset(1, 1),
            end: const Offset(0.92, 0.92),
            duration: 200.ms,
            curve: Curves.easeInOut,
          ),
    );
  }

  Color get _buttonColor {
    if (mode == CaptureMode.video && isRecording) {
      return Colors.red.shade700;
    }
    return Colors.white;
  }

  Color _glowColor(BuildContext context) {
    if (mode == CaptureMode.video && isRecording) return Colors.red;
    return context.colors.accent;
  }

  Widget _buildIcon(BuildContext context) {
    if (mode == CaptureMode.video) {
      if (isRecording) {
        // Stop icon
        return Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
          ),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(begin: const Offset(0.85, 0.85), end: const Offset(1.0, 1.0), duration: 600.ms);
      } else {
        // Record icon
        return Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: Colors.red,
            shape: BoxShape.circle,
          ),
        );
      }
    }
    // Photo / burst: camera icon
    return Icon(
      mode == CaptureMode.burst
          ? Icons.burst_mode_outlined
          : Icons.circle,
      color: context.colors.background,
      size: mode == CaptureMode.burst ? 26 : 32,
    );
  }
}
