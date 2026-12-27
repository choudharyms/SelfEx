// camera_controls_panel.dart � Slide-in pro camera controls panel
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';

class CameraControlsPanel extends StatelessWidget {
  final bool isVisible;
  final VoidCallback onDismiss;

  // Current values
  final double zoomLevel;
  final double minZoom;
  final double maxZoom;
  final double exposureOffset;
  final double minExposureOffset;
  final double maxExposureOffset;
  final FlashMode flashMode;
  final bool gridOverlay;
  final int timerSeconds;
  final CameraAspectRatio aspectRatio;

  // Callbacks
  final ValueChanged<double> onZoomChanged;
  final ValueChanged<double> onExposureChanged;
  final ValueChanged<FlashMode> onFlashChanged;
  final ValueChanged<bool> onGridChanged;
  final ValueChanged<int> onTimerChanged;
  final ValueChanged<CameraAspectRatio> onAspectRatioChanged;

  const CameraControlsPanel({
    super.key,
    required this.isVisible,
    required this.onDismiss,
    required this.zoomLevel,
    required this.minZoom,
    required this.maxZoom,
    required this.exposureOffset,
    required this.minExposureOffset,
    required this.maxExposureOffset,
    required this.flashMode,
    required this.gridOverlay,
    required this.timerSeconds,
    required this.aspectRatio,
    required this.onZoomChanged,
    required this.onExposureChanged,
    required this.onFlashChanged,
    required this.onGridChanged,
    required this.onTimerChanged,
    required this.onAspectRatioChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: isVisible ? Offset.zero : const Offset(1, 0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: AnimatedOpacity(
        opacity: isVisible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 250),
        child: IgnorePointer(
          ignoring: !isVisible,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: onDismiss,
            child: Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () {}, // Prevent tap-through to the dismiss handler
                child: Container(
              width: 220,
              margin: const EdgeInsets.symmetric(vertical: 80),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.82),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PanelSection(
                        label: 'ZOOM',
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${minZoom.toStringAsFixed(1)}�',
                                  style: _hintStyle(context),
                                ),
                                Text(
                                  '${zoomLevel.toStringAsFixed(1)}�',
                                  style: _valueStyle(context),
                                ),
                                Text(
                                  '${maxZoom.toStringAsFixed(0)}�',
                                  style: _hintStyle(context),
                                ),
                              ],
                            ),
                            SliderTheme(
                              data: _sliderTheme(context),
                              child: Slider(
                                value: zoomLevel.clamp(minZoom, maxZoom),
                                min: minZoom,
                                max: maxZoom,
                                onChanged: onZoomChanged,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _Divider(),
                      _PanelSection(
                        label: 'EXPOSURE (EV)',
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  minExposureOffset.toStringAsFixed(1),
                                  style: _hintStyle(context),
                                ),
                                Text(
                                  _evLabel(exposureOffset),
                                  style: _valueStyle(context),
                                ),
                                Text(
                                  '+${maxExposureOffset.toStringAsFixed(1)}',
                                  style: _hintStyle(context),
                                ),
                              ],
                            ),
                            SliderTheme(
                              data: _sliderTheme(context),
                              child: Slider(
                                value: exposureOffset.clamp(
                                    minExposureOffset, maxExposureOffset),
                                min: minExposureOffset,
                                max: maxExposureOffset,
                                divisions: 40,
                                onChanged: onExposureChanged,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _Divider(),
                      _PanelSection(
                        label: 'FLASH',
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _FlashButton(
                              icon: Icons.flash_off_rounded,
                              label: 'OFF',
                              selected: flashMode == FlashMode.off,
                              onTap: () => onFlashChanged(FlashMode.off),
                            ),
                            _FlashButton(
                              icon: Icons.flash_auto_rounded,
                              label: 'AUTO',
                              selected: flashMode == FlashMode.auto,
                              onTap: () => onFlashChanged(FlashMode.auto),
                            ),
                            _FlashButton(
                              icon: Icons.flash_on_rounded,
                              label: 'ON',
                              selected: flashMode == FlashMode.always,
                              onTap: () => onFlashChanged(FlashMode.always),
                            ),
                            _FlashButton(
                              icon: Icons.highlight_rounded,
                              label: 'TORCH',
                              selected: flashMode == FlashMode.torch,
                              onTap: () => onFlashChanged(FlashMode.torch),
                            ),
                          ],
                        ),
                      ),
                      const _Divider(),
                      _PanelSection(
                        label: 'TIMER',
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: kCameraTimerOptions.map((t) {
                            final isSelected = timerSeconds == t;
                            return GestureDetector(
                              onTap: () => onTimerChanged(t),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 5),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? context.colors.accent.withValues(alpha: 0.25)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected
                                        ? context.colors.accent
                                        : Colors.white.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Text(
                                  t == 0 ? 'OFF' : '${t}s',
                                  style: TextStyle(
                                    color: isSelected
                                        ? context.colors.accent
                                        : Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const _Divider(),
                      _PanelSection(
                        label: 'RATIO',
                        child: Column(
                          children: CameraAspectRatio.values.map((r) {
                            final isSelected = aspectRatio == r;
                            return GestureDetector(
                              onTap: () => onAspectRatioChanged(r),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                margin: const EdgeInsets.only(bottom: 6),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? context.colors.accent.withValues(alpha: 0.2)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected
                                        ? context.colors.accent
                                        : Colors.white.withValues(alpha: 0.15),
                                  ),
                                ),
                                child: Text(
                                  r.label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? context.colors.accent
                                        : Colors.white70,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const _Divider(),
                      _PanelSection(
                        label: 'GRID',
                        child: GestureDetector(
                          onTap: () => onGridChanged(!gridOverlay),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: gridOverlay
                                  ? context.colors.accent.withValues(alpha: 0.2)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: gridOverlay
                                    ? context.colors.accent
                                    : Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.grid_3x3_rounded,
                                  color: gridOverlay
                                      ? context.colors.accent
                                      : Colors.white70,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  gridOverlay ? 'ON' : 'OFF',
                                  style: TextStyle(
                                    color: gridOverlay
                                        ? context.colors.accent
                                        : Colors.white70,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        ),
        ),
      ),
    );
  }

  String _evLabel(double ev) {
    if (ev == 0) return 'EV �0';
    final sign = ev > 0 ? '+' : '';
    return 'EV $sign${ev.toStringAsFixed(1)}';
  }

  TextStyle _hintStyle(BuildContext context) => TextStyle(
        color: Colors.white.withValues(alpha: 0.4),
        fontSize: 10,
        fontWeight: FontWeight.w400,
      );

  TextStyle _valueStyle(BuildContext context) => const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      );

  SliderThemeData _sliderTheme(BuildContext context) => SliderTheme.of(context).copyWith(
        activeTrackColor: context.colors.accent,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.18),
        thumbColor: Colors.white,
        overlayColor: context.colors.accent.withValues(alpha: 0.2),
        trackHeight: 2.0,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      );
}

class _PanelSection extends StatelessWidget {
  final String label;
  final Widget child;
  const _PanelSection({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.5,
      color: Colors.white.withValues(alpha: 0.12),
      margin: const EdgeInsets.symmetric(vertical: 14),
    );
  }
}

class _FlashButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FlashButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? context.colors.accentWarm.withValues(alpha: 0.25)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? context.colors.accentWarm
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected ? context.colors.accentWarm : Colors.white60,
              size: 16,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: selected ? context.colors.accentWarm : Colors.white54,
                fontSize: 8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
