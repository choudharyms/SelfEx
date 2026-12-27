// mode_switcher.dart — Camera mode label overlay with interactive tap switching
// PRD.md §6.3: "Small text label above shutter (VIDEO/PHOTO/BURST) — fades in on swipe, fades out after 2s"

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';

class ModeSwitcher extends StatelessWidget {
  final CaptureMode mode;
  final ValueChanged<CaptureMode>? onModeChanged;

  const ModeSwitcher({
    super.key,
    required this.mode,
    this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Mode indicators row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: CaptureMode.values.map((m) {
            final isSelected = m == mode;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (!isSelected) {
                  HapticFeedback.selectionClick();
                  onModeChanged?.call(m);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Text(
                  m.label,
                  style: SelfexTextStyles.modeLabel(context).copyWith(
                    color: isSelected
                        ? context.colors.textPrimary
                        : context.colors.textHint,
                    fontSize: isSelected ? 13 : 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        // Selection indicator pill
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: CaptureMode.values.map((m) {
            final isSelected = m == mode;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              width: isSelected ? 20 : 4,
              height: 2.5,
              decoration: BoxDecoration(
                color: isSelected ? context.colors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(1.5),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
