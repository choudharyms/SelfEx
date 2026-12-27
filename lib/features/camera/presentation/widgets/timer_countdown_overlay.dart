// timer_countdown_overlay.dart � Full-screen countdown timer overlay
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class TimerCountdownOverlay extends StatelessWidget {
  final int countdown; // 0 means not counting
  final bool isActive;

  const TimerCountdownOverlay({
    super.key,
    required this.countdown,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    if (!isActive || countdown <= 0) return const SizedBox.shrink();

    return IgnorePointer(
      child: Container(
        color: Colors.black.withValues(alpha: 0.35),
        alignment: Alignment.center,
        child: Text(
          '$countdown',
          key: ValueKey(countdown),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 120,
            fontWeight: FontWeight.w300,
            height: 1.0,
          ),
        )
            .animate()
            .fadeIn(duration: 200.ms)
            .scale(begin: const Offset(1.3, 1.3), end: const Offset(1.0, 1.0), duration: 400.ms, curve: Curves.easeOut)
            .then()
            .fadeOut(delay: 600.ms, duration: 200.ms),
      ),
    );
  }
}
