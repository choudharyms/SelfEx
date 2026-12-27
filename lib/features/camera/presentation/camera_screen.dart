// camera_screen.dart — Selfex camera with pro controls & orientation fixes
// PRD.md §5.2, §6.1 | REQUIREMENTS.md CAM-01..CAM-12

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:native_device_orientation/native_device_orientation.dart';
import 'package:permission_handler/permission_handler.dart';

import 'widgets/safe_camera_preview.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../timeline/presentation/providers/album_provider.dart';
import '../../upload/services/upload_service.dart';
import 'widgets/album_selector_sheet.dart';
import 'widgets/aspect_ratio_crop_overlay.dart';
import 'widgets/camera_controls_panel.dart';
import 'widgets/donut_upload_indicator.dart';
import 'widgets/focus_ring_overlay.dart';
import 'widgets/grid_overlay.dart';
import 'widgets/mode_switcher.dart';
import 'widgets/shutter_button.dart';
import 'widgets/timer_countdown_overlay.dart';
import 'widgets/zoom_indicator.dart';

// ─── State ────────────────────────────────────────────────────────────────────

final cameraControllerProvider =
    StateNotifierProvider<CameraScreenNotifier, CameraScreenState>((ref) {
  return CameraScreenNotifier(ref);
});

class CameraScreenState {
  final CameraController? controller;
  final bool isInitialized;
  final bool isRecording;
  final CaptureMode mode;
  final FlashMode flashMode;
  final bool isFrontCamera;
  final String? error;
  final bool showModeLabelHint;
  final Duration recordingDuration;
  final double zoomLevel;
  final double minZoom;
  final double maxZoom;
  final FocusMode focusMode;
  final ExposureMode exposureMode;
  final double exposureOffset;
  final double minExposureOffset;
  final double maxExposureOffset;
  final Offset? focusPoint;
  final bool showFocusRing;
  final bool isFocusLocked;
  final bool isExposureLocked;
  final CameraAspectRatio aspectRatio;
  final bool gridOverlay;
  final int timerSeconds;
  final bool isTimerCounting;
  final int timerCountdown;
  final int deviceAngle;
  final bool showControls;

  const CameraScreenState({
    this.controller,
    this.isInitialized = false,
    this.isRecording = false,
    this.mode = CaptureMode.video,
    this.flashMode = FlashMode.off,
    this.isFrontCamera = false,
    this.error,
    this.showModeLabelHint = true,
    this.recordingDuration = Duration.zero,
    this.zoomLevel = 1.0,
    this.minZoom = 1.0,
    this.maxZoom = 1.0,
    this.focusMode = FocusMode.auto,
    this.exposureMode = ExposureMode.auto,
    this.exposureOffset = 0.0,
    this.minExposureOffset = -2.0,
    this.maxExposureOffset = 2.0,
    this.focusPoint,
    this.showFocusRing = false,
    this.isFocusLocked = false,
    this.isExposureLocked = false,
    this.aspectRatio = CameraAspectRatio.ratio9x16,
    this.gridOverlay = false,
    this.timerSeconds = 0,
    this.isTimerCounting = false,
    this.timerCountdown = 0,
    this.deviceAngle = 0,
    this.showControls = false,
  });

  bool get isFlashOn =>
      flashMode == FlashMode.always || flashMode == FlashMode.torch;

  CameraScreenState copyWith({
    CameraController? controller,
    bool? isInitialized,
    bool? isRecording,
    CaptureMode? mode,
    FlashMode? flashMode,
    bool? isFrontCamera,
    String? error,
    bool? showModeLabelHint,
    Duration? recordingDuration,
    double? zoomLevel,
    double? minZoom,
    double? maxZoom,
    FocusMode? focusMode,
    ExposureMode? exposureMode,
    double? exposureOffset,
    double? minExposureOffset,
    double? maxExposureOffset,
    Offset? focusPoint,
    bool? showFocusRing,
    bool? isFocusLocked,
    bool? isExposureLocked,
    CameraAspectRatio? aspectRatio,
    bool? gridOverlay,
    int? timerSeconds,
    bool? isTimerCounting,
    int? timerCountdown,
    int? deviceAngle,
    bool? showControls,
    bool clearFocusPoint = false,
    bool clearError = false,
  }) {
    return CameraScreenState(
      controller: controller ?? this.controller,
      isInitialized: isInitialized ?? this.isInitialized,
      isRecording: isRecording ?? this.isRecording,
      mode: mode ?? this.mode,
      flashMode: flashMode ?? this.flashMode,
      isFrontCamera: isFrontCamera ?? this.isFrontCamera,
      error: clearError ? null : (error ?? this.error),
      showModeLabelHint: showModeLabelHint ?? this.showModeLabelHint,
      recordingDuration: recordingDuration ?? this.recordingDuration,
      zoomLevel: zoomLevel ?? this.zoomLevel,
      minZoom: minZoom ?? this.minZoom,
      maxZoom: maxZoom ?? this.maxZoom,
      focusMode: focusMode ?? this.focusMode,
      exposureMode: exposureMode ?? this.exposureMode,
      exposureOffset: exposureOffset ?? this.exposureOffset,
      minExposureOffset: minExposureOffset ?? this.minExposureOffset,
      maxExposureOffset: maxExposureOffset ?? this.maxExposureOffset,
      focusPoint: clearFocusPoint ? null : (focusPoint ?? this.focusPoint),
      showFocusRing: showFocusRing ?? this.showFocusRing,
      isFocusLocked: isFocusLocked ?? this.isFocusLocked,
      isExposureLocked: isExposureLocked ?? this.isExposureLocked,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      gridOverlay: gridOverlay ?? this.gridOverlay,
      timerSeconds: timerSeconds ?? this.timerSeconds,
      isTimerCounting: isTimerCounting ?? this.isTimerCounting,
      timerCountdown: timerCountdown ?? this.timerCountdown,
      deviceAngle: deviceAngle ?? this.deviceAngle,
      showControls: showControls ?? this.showControls,
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class CameraScreenNotifier extends StateNotifier<CameraScreenState> {
  final Ref _ref;
  List<CameraDescription> _cameras = [];
  static const _channel = MethodChannel('com.example.selfex/camera');

  Timer? _durationTimer;
  Timer? _segmentTimer;
  Timer? _focusRingTimer;
  Timer? _timerCountdownTimer;
  StreamSubscription<NativeDeviceOrientation>? _orientationSub;
  final List<String> _videoSegments = [];
  double _baseZoom = 1.0;

  CameraScreenNotifier(this._ref) : super(const CameraScreenState()) {
    _initCamera();
    _listenOrientation();
  }

  void _listenOrientation() {
    _orientationSub = NativeDeviceOrientationCommunicator()
        .onOrientationChanged(useSensor: true)
        .listen((orientation) {
      if (!mounted) return;
      state = state.copyWith(deviceAngle: _orientationToAngle(orientation));
    });
  }

  int _orientationToAngle(NativeDeviceOrientation o) {
    switch (o) {
      case NativeDeviceOrientation.landscapeLeft:
        return 90;
      case NativeDeviceOrientation.landscapeRight:
        return 270;
      case NativeDeviceOrientation.portraitDown:
        return 180;
      default:
        return 0;
    }
  }

  Future<void> _initCamera() async {
    final cameraStatus = await Permission.camera.request();
    final micStatus = await Permission.microphone.request();
    if (!cameraStatus.isGranted || !micStatus.isGranted) {
      state = state.copyWith(error: 'Camera and microphone permissions are required.');
      return;
    }
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        state = state.copyWith(error: 'No cameras found on this device.');
        return;
      }
      await _setupCamera(_cameras[0]);
    } catch (e) {
      state = state.copyWith(error: 'Failed to initialize camera: $e');
    }
  }

  Future<void> _setupCamera(CameraDescription camera) async {
    await state.controller?.dispose();
    final controller = CameraController(
      camera,
      ResolutionPreset.veryHigh, // 1080p (16:9) for BOTH photo and video
      enableAudio: true,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
      double minZ = 1.0, maxZ = 1.0, minEV = -2.0, maxEV = 2.0;
      try {
        minZ = await controller.getMinZoomLevel();
        maxZ = await controller.getMaxZoomLevel();
        minEV = await controller.getMinExposureOffset();
        maxEV = await controller.getMaxExposureOffset();
        await controller.setExposureMode(ExposureMode.auto);
        await controller.setFocusMode(FocusMode.auto);
      } catch (_) {}
      state = state.copyWith(
        controller: controller,
        isInitialized: true,
        clearError: true,
        minZoom: minZ,
        maxZoom: maxZ,
        zoomLevel: minZ.clamp(1.0, maxZ),
        minExposureOffset: minEV,
        maxExposureOffset: maxEV,
        exposureOffset: 0.0,
        isFocusLocked: false,
        isExposureLocked: false,
      );
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) state = state.copyWith(showModeLabelHint: false);
      });
    } catch (e) {
      state = state.copyWith(error: 'Camera init error: $e');
    }
  }

  Future<void> toggleCamera() async {
    if (_cameras.length < 2) return;
    final nextIndex = state.isFrontCamera ? 0 : 1;
    await _setupCamera(_cameras[nextIndex]);
    state = state.copyWith(isFrontCamera: !state.isFrontCamera);
  }

  Future<void> setFlashMode(FlashMode mode) async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized) return;
    try {
      await controller.setFlashMode(mode);
      state = state.copyWith(flashMode: mode);
    } catch (_) {}
  }

  void setMode(CaptureMode mode) {
    if (state.isRecording) return;
    state = state.copyWith(mode: mode, showModeLabelHint: true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) state = state.copyWith(showModeLabelHint: false);
    });
  }

  Future<void> setZoom(double level) async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized) return;
    final clamped = level.clamp(state.minZoom, state.maxZoom);
    if ((clamped - state.zoomLevel).abs() < 0.005) return;

    // Trigger subtle haptic tick when crossing integer zoom stops or reaching limits
    final oldStep = state.zoomLevel.floor();
    final newStep = clamped.floor();
    if (oldStep != newStep || clamped == state.minZoom || clamped == state.maxZoom) {
      HapticFeedback.selectionClick();
    }

    state = state.copyWith(zoomLevel: clamped);
    try {
      await controller.setZoomLevel(clamped);
    } catch (_) {}
  }

  void onPinchScaleDelta(double scaleDelta) {
    final newZoom = (state.zoomLevel * scaleDelta).clamp(state.minZoom, state.maxZoom);
    setZoom(newZoom);
  }

  void onPinchStart() { _baseZoom = state.zoomLevel; }
  void onPinchUpdate(double scale) { setZoom(_baseZoom * scale); }

  Future<void> cycleZoomPreset() async {
    HapticFeedback.selectionClick();
    final cur = state.zoomLevel;
    final minZ = state.minZoom;
    final maxZ = state.maxZoom;
    double next;
    if (minZ < 0.9 && cur >= 1.8) {
      next = minZ; // Cycle back to ultra-wide
    } else if (cur < 1.4) {
      next = 2.0.clamp(minZ, maxZ);
    } else if (cur < 2.8 && maxZ >= 3.0) {
      next = 3.0.clamp(minZ, maxZ);
    } else {
      next = 1.0.clamp(minZ, maxZ);
    }
    await setZoom(next);
  }

  Future<void> toggleDoubleTabZoom() async => toggleDoubleTapZoom();

  Future<void> toggleDoubleTapZoom() async {
    HapticFeedback.selectionClick();
    final target = state.zoomLevel > 1.4
        ? state.minZoom
        : 2.0.clamp(state.minZoom, state.maxZoom);
    await setZoom(target);
  }

  void _resetFocusRingTimer() {
    _focusRingTimer?.cancel();
    _focusRingTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && !state.isFocusLocked && !state.isExposureLocked) {
        state = state.copyWith(showFocusRing: false);
      }
    });
  }

  Future<void> tapToFocus(Offset pt) async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized) return;
    try {
      await controller.setFocusMode(FocusMode.auto);
      await controller.setExposureMode(ExposureMode.auto);
      await controller.setFocusPoint(pt);
      await controller.setExposurePoint(pt);
    } catch (_) {}
    state = state.copyWith(
      focusPoint: pt,
      showFocusRing: true,
      isFocusLocked: false,
      isExposureLocked: false,
    );
    _resetFocusRingTimer();
  }

  Future<void> lockFocusExposure(Offset pt) async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized) return;
    try {
      await controller.setFocusPoint(pt);
      await controller.setExposurePoint(pt);
      await controller.setFocusMode(FocusMode.locked);
      await controller.setExposureMode(ExposureMode.locked);
    } catch (_) {}
    _focusRingTimer?.cancel(); // Locked indicator stays visible
    state = state.copyWith(
      focusPoint: pt,
      showFocusRing: true,
      isFocusLocked: true,
      isExposureLocked: true,
    );
  }

  Future<void> unlockFocusExposure() async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized) return;
    try {
      await controller.setFocusMode(FocusMode.auto);
      await controller.setExposureMode(ExposureMode.auto);
    } catch (_) {}
    state = state.copyWith(
      showFocusRing: false,
      isFocusLocked: false,
      isExposureLocked: false,
      clearFocusPoint: true,
    );
  }

  Future<void> setExposureOffset(double ev) async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized) return;
    final clamped = ev.clamp(state.minExposureOffset, state.maxExposureOffset);
    state = state.copyWith(exposureOffset: clamped);
    try {
      await controller.setExposureOffset(clamped);
    } catch (_) {}
  }

  void onExposureDragDelta(double dyDelta) {
    final range = state.maxExposureOffset - state.minExposureOffset;
    if (range <= 0) return;
    // Dragging up (negative dy) increases EV; dragging down decreases EV
    final evDelta = (-dyDelta / 120.0) * (range / 3.0);
    final newEv = (state.exposureOffset + evDelta).clamp(
      state.minExposureOffset,
      state.maxExposureOffset,
    );
    setExposureOffset(newEv);
    _resetFocusRingTimer();
  }

  void setGridOverlay(bool on) => state = state.copyWith(gridOverlay: on);
  void toggleControls() => state = state.copyWith(showControls: !state.showControls);
  void dismissControls() => state = state.copyWith(showControls: false);
  void setAspectRatio(CameraAspectRatio ratio) =>
      state = state.copyWith(aspectRatio: ratio, showControls: false);
  void setTimerSeconds(int seconds) => state = state.copyWith(timerSeconds: seconds);

  Future<void> startTimerThenFire(VoidCallback action) async {
    if (state.timerSeconds == 0) { action(); return; }
    int count = state.timerSeconds;
    state = state.copyWith(isTimerCounting: true, timerCountdown: count);
    _timerCountdownTimer?.cancel();
    _timerCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      count--;
      if (count <= 0) {
        timer.cancel();
        state = state.copyWith(isTimerCounting: false, timerCountdown: 0);
        HapticFeedback.heavyImpact();
        action();
      } else {
        HapticFeedback.lightImpact();
        state = state.copyWith(timerCountdown: count);
      }
    });
  }

  void cancelTimer() {
    _timerCountdownTimer?.cancel();
    state = state.copyWith(isTimerCounting: false, timerCountdown: 0);
  }

  Future<void> capturePhoto() async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized || state.isRecording) return;
    try {
      try { await _channel.invokeMethod('playShutterSound'); }
      catch (e) { SystemSound.play(SystemSoundType.click); }
      final file = await controller.takePicture();
      final album = _ref.read(cameraAlbumProvider);
      _ref.read(uploadServiceProvider.notifier).enqueuePhoto(file.path, album: album);
    } catch (e) { debugPrint('Photo capture error: $e'); }
  }

  Future<void> startRecording() async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized || state.isRecording) return;
    try {
      try { await _channel.invokeMethod('playStartRecordSound'); }
      catch (e) { SystemSound.play(SystemSoundType.click); }
      await controller.startVideoRecording();
      state = state.copyWith(isRecording: true, recordingDuration: Duration.zero);
      _videoSegments.clear();
      final album = _ref.read(cameraAlbumProvider);
      _ref.read(uploadServiceProvider.notifier).startRecording(album: album);
      _durationTimer?.cancel();
      var elapsed = Duration.zero;
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        elapsed += const Duration(seconds: 1);
        state = state.copyWith(recordingDuration: elapsed);
      });
      _segmentTimer?.cancel();
      _segmentTimer = Timer.periodic(
          const Duration(seconds: kVideoSegmentDurationSeconds),
          (_) { _rotateSegment(); });
    } catch (e) { debugPrint('Start recording error: $e'); }
  }

  Future<void> _rotateSegment() async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized || !state.isRecording) return;
    try {
      final file = await controller.stopVideoRecording();
      _videoSegments.add(file.path);
      await controller.startVideoRecording();
    } catch (e) { debugPrint('Rotate segment error: $e'); }
  }

  Future<void> stopRecording() async {
    final controller = state.controller;
    if (controller == null || !state.isInitialized || !state.isRecording) return;
    try {
      try { await _channel.invokeMethod('playStopRecordSound'); }
      catch (e) { SystemSound.play(SystemSoundType.click); }
      _durationTimer?.cancel(); _durationTimer = null;
      _segmentTimer?.cancel(); _segmentTimer = null;
      final file = await controller.stopVideoRecording();
      _videoSegments.add(file.path);
      state = state.copyWith(isRecording: false, recordingDuration: Duration.zero);
      _ref.read(uploadServiceProvider.notifier).finalizeRecording(List.from(_videoSegments));
      _videoSegments.clear();
    } catch (e) { debugPrint('Stop recording error: $e'); }
  }

  @override
  void dispose() {
    _durationTimer?.cancel(); _segmentTimer?.cancel();
    _focusRingTimer?.cancel(); _timerCountdownTimer?.cancel();
    _orientationSub?.cancel();
    state.controller?.dispose();
    super.dispose();
  }
}

// ─── Camera Screen Widget ─────────────────────────────────────────────────────

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _flashController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void dispose() {
    _flashController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    final cameraState = ref.read(cameraControllerProvider);
    final controller = cameraState.controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (lifecycleState == AppLifecycleState.inactive) {
      controller.dispose();
    } else if (lifecycleState == AppLifecycleState.resumed) {
      ref.read(cameraControllerProvider.notifier)._initCamera();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraState = ref.watch(cameraControllerProvider);
    final uploadState = ref.watch(uploadServiceProvider);
    return Scaffold(
      backgroundColor: Colors.black,
      body: _buildBody(cameraState, uploadState),
    );
  }

  Widget _buildBody(CameraScreenState cameraState, UploadServiceState uploadState) {
    if (cameraState.error != null) return _buildErrorScreen(cameraState.error!);
    if (!cameraState.isInitialized || cameraState.controller == null) {
      return const _CameraLoadingScreen();
    }

    final notifier = ref.read(cameraControllerProvider.notifier);
    final rotationTurns = cameraState.deviceAngle / 360.0;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return GestureDetector(
      onTap: () { if (cameraState.showControls) notifier.dismissControls(); },
      child: Stack(
        fit: StackFit.expand,
        children: [
          SafeCameraPreview(cameraState.controller!),
          GridOverlay(visible: cameraState.gridOverlay),
          AspectRatioCropOverlay(aspectRatio: cameraState.aspectRatio),
          Positioned.fill(
            child: _GestureLayer(
              showControls: cameraState.showControls,
              onDismissControls: notifier.dismissControls,
              onTapFocus: (pt) => notifier.tapToFocus(pt),
              onLongPressFocus: (pt) => notifier.lockFocusExposure(pt),
              onDoubleTap: () => notifier.toggleDoubleTapZoom(),
              onPinchScaleDelta: (delta) => notifier.onPinchScaleDelta(delta),
              onSwipeUp: () => context.push('/camera/timeline'),
              onSwipeLeft: () {
                final currentMode = cameraState.mode;
                final next = CaptureMode.values[
                    (currentMode.index + 1).clamp(0, CaptureMode.values.length - 1)];
                notifier.setMode(next);
              },
              onSwipeRight: () {
                final currentMode = cameraState.mode;
                final prev = CaptureMode.values[
                    (currentMode.index - 1).clamp(0, CaptureMode.values.length - 1)];
                notifier.setMode(prev);
              },
              isFocusRingActive: cameraState.showFocusRing,
              onExposureDrag: (dy) => notifier.onExposureDragDelta(dy),
            ),
          ),
          FocusRingOverlay(
            focusPoint: cameraState.focusPoint,
            isFocusLocked: cameraState.isFocusLocked,
            isExposureLocked: cameraState.isExposureLocked,
            show: cameraState.showFocusRing,
            exposureOffset: cameraState.exposureOffset,
            minExposureOffset: cameraState.minExposureOffset,
            maxExposureOffset: cameraState.maxExposureOffset,
          ),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _flashController,
              builder: (context, child) => Container(
                color: Colors.white.withValues(alpha: _flashController.value),
              ),
            ),
          ),
          Positioned(
            top: 0, left: 0, right: 0, height: 160,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withValues(alpha: 0.55), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0, left: 0, right: 0, height: 260,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black.withValues(alpha: 0.80), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
          // Top bar
          Positioned(
            top: 0, left: 0, right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  children: [
                    _RotatingWidget(
                      turns: rotationTurns,
                      child: GestureDetector(
                        onTap: notifier.toggleControls,
                        onLongPress: () => context.push('/settings'),
                        child: _CamIconButton(
                          id: 'btn_controls',
                          icon: Icons.tune_rounded,
                          active: cameraState.showControls,
                          onTap: null,
                        ),
                      ),
                    ),
                    const Spacer(),
                    DonutUploadIndicator(
                      isUploading: uploadState.isUploading,
                      isOffline: uploadState.isOffline,
                      progress: uploadState.overallProgress,
                      pendingCount: uploadState.pendingCount,
                    ),
                    const Spacer(),
                    _RotatingWidget(
                      turns: rotationTurns,
                      child: _AspectRatioBadge(
                        ratio: cameraState.aspectRatio,
                        deviceAngle: cameraState.deviceAngle,
                        onTap: () {
                          const values = CameraAspectRatio.values;
                          final next = values[(cameraState.aspectRatio.index + 1) % values.length];
                          notifier.setAspectRatio(next);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (cameraState.isRecording)
                      _RotatingWidget(
                        turns: rotationTurns,
                        child: _RecordingBadge(duration: cameraState.recordingDuration)
                            .animate(onPlay: (c) => c.repeat(reverse: true))
                            .fade(begin: 1, end: 0.5, duration: 800.ms),
                      )
                    else
                      const SizedBox(width: 44),
                  ],
                ),
              ),
            ),
          ),
          // Album label
          Positioned(
            bottom: bottomInset + 225, left: 0, right: 0,
            child: Center(
              child: _RotatingWidget(
                turns: rotationTurns,
                child: GestureDetector(
                  onTap: () => AlbumSelectorSheet.show(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.folder_outlined, size: 14, color: context.colors.textSecondary),
                        const SizedBox(width: 6),
                        Consumer(
                          builder: (context, ref, _) {
                            final selectedAlbum = ref.watch(cameraAlbumProvider);
                            return Text(
                              selectedAlbum,
                              style: SelfexTextStyles.modeLabel(context)
                                  .copyWith(fontSize: 12, color: context.colors.textSecondary),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Zoom indicator (placed cleanly above mode switcher & shutter)
          Positioned(
            bottom: bottomInset + 175, left: 0, right: 0,
            child: Center(
              child: _RotatingWidget(
                turns: rotationTurns,
                child: ZoomIndicator(
                  zoomLevel: cameraState.zoomLevel,
                  visible: cameraState.isInitialized,
                  onTap: notifier.cycleZoomPreset,
                ),
              ),
            ),
          ),
          // Mode label
          Positioned(
            bottom: bottomInset + 130, left: 0, right: 0,
            child: AnimatedOpacity(
              opacity: cameraState.showModeLabelHint ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 400),
              child: ModeSwitcher(
                mode: cameraState.mode,
                onModeChanged: notifier.setMode,
              ),
            ),
          ),
          // Bottom controls
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24, left: 32, right: 32, top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _RotatingWidget(
                      turns: rotationTurns,
                      child: _FlashCycleButton(
                        flashMode: cameraState.flashMode,
                        onTap: () {
                          final modes = [
                            FlashMode.off, FlashMode.auto,
                            FlashMode.always, FlashMode.torch,
                          ];
                          final next = modes[
                              (modes.indexOf(cameraState.flashMode) + 1) % modes.length];
                          notifier.setFlashMode(next);
                        },
                      ),
                    ),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 92, height: 92,
                          child: uploadState.isUploading
                              ? TweenAnimationBuilder<double>(
                                  tween: Tween(
                                      begin: uploadState.overallProgress,
                                      end: uploadState.overallProgress),
                                  duration: const Duration(milliseconds: 600),
                                  builder: (_, v, __) => CustomPaint(
                                    painter: _ThinRingPainter(
                                        progress: v,
                                        activeColor: context.colors.uploadActive,
                                        defaultColor: context.colors.accent),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        ShutterButton(
                          mode: cameraState.mode,
                          isRecording: cameraState.isRecording,
                          onTap: () => _handleShutter(cameraState),
                          onLongPressStart: cameraState.mode == CaptureMode.burst
                              ? () => _handleShutter(cameraState)
                              : null,
                        ),
                      ],
                    ),
                    _RotatingWidget(
                      turns: rotationTurns,
                      child: _CamIconButton(
                        id: 'btn_flip_camera',
                        icon: Icons.flip_camera_ios_outlined,
                        onTap: notifier.toggleCamera,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Gallery shortcut
          Positioned(
            bottom: bottomInset + 124, left: 32,
            child: _RotatingWidget(
              turns: rotationTurns,
              child: GestureDetector(
                key: const Key('btn_open_timeline'),
                onTap: () => context.go('/camera/timeline'),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1),
                  ),
                  child: const Icon(Icons.photo_library_outlined, color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
          // Controls panel (always in widget tree so AnimatedSlide works)
          CameraControlsPanel(
            isVisible: cameraState.showControls,
            onDismiss: notifier.dismissControls,
            zoomLevel: cameraState.zoomLevel,
            minZoom: cameraState.minZoom,
            maxZoom: cameraState.maxZoom,
            exposureOffset: cameraState.exposureOffset,
            minExposureOffset: cameraState.minExposureOffset,
            maxExposureOffset: cameraState.maxExposureOffset,
            flashMode: cameraState.flashMode,
            gridOverlay: cameraState.gridOverlay,
            timerSeconds: cameraState.timerSeconds,
            aspectRatio: cameraState.aspectRatio,
            onZoomChanged: notifier.setZoom,
            onExposureChanged: notifier.setExposureOffset,
            onFlashChanged: notifier.setFlashMode,
            onGridChanged: notifier.setGridOverlay,
            onTimerChanged: notifier.setTimerSeconds,
            onAspectRatioChanged: notifier.setAspectRatio,
          ),
          TimerCountdownOverlay(
            countdown: cameraState.timerCountdown,
            isActive: cameraState.isTimerCounting,
          ),
        ],
      ),
    );
  }

  void _triggerFlash() {
    _flashController.forward(from: 0.0).then((_) => _flashController.reverse());
  }

  void _handleShutter(CameraScreenState cameraState) {
    if (cameraState.isTimerCounting) {
      ref.read(cameraControllerProvider.notifier).cancelTimer();
      return;
    }
    final notifier = ref.read(cameraControllerProvider.notifier);
    HapticFeedback.heavyImpact();
    switch (cameraState.mode) {
      case CaptureMode.photo:
        notifier.startTimerThenFire(() { _triggerFlash(); notifier.capturePhoto(); });
      case CaptureMode.video:
        if (cameraState.isRecording) {
          notifier.stopRecording();
        } else {
          notifier.startTimerThenFire(() { _triggerFlash(); notifier.startRecording(); });
        }
      case CaptureMode.burst:
        notifier.startTimerThenFire(() { _triggerFlash(); notifier.capturePhoto(); });
    }
  }

  Widget _buildErrorScreen(String error) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.camera_alt_outlined, size: 64, color: context.colors.textSecondary),
              const SizedBox(height: 24),
              Text(error,
                  style: SelfexTextStyles.body(context)
                      .copyWith(color: context.colors.textSecondary),
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),
              // ignore: prefer_const_constructors
              // ignore: prefer_const_constructors
              ElevatedButton(
                  onPressed: openAppSettings, child: const Text('Open Settings')),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

// ------------------------------------------------------------------------------------------------

class _GestureLayer extends StatefulWidget {
  final bool showControls;
  final VoidCallback onDismissControls;
  final void Function(Offset) onTapFocus;
  final void Function(Offset) onLongPressFocus;
  final VoidCallback onDoubleTap;
  final void Function(double scaleDelta) onPinchScaleDelta;
  final VoidCallback onSwipeUp;
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;
  final bool isFocusRingActive;
  final void Function(double dyDelta)? onExposureDrag;

  const _GestureLayer({
    required this.showControls,
    required this.onDismissControls,
    required this.onTapFocus,
    required this.onLongPressFocus,
    required this.onDoubleTap,
    required this.onPinchScaleDelta,
    required this.onSwipeUp,
    required this.onSwipeLeft,
    required this.onSwipeRight,
    required this.isFocusRingActive,
    this.onExposureDrag,
  });

  @override
  State<_GestureLayer> createState() => _GestureLayerState();
}

class _GestureLayerState extends State<_GestureLayer> {
  double _lastScale = 1.0;
  Offset _panTotal = Offset.zero;
  bool _isPinching = false;
  bool _isExposureDragging = false;

  Offset _normalize(Offset global, BuildContext ctx) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null) return Offset.zero;
    final local = box.globalToLocal(global);
    return Offset(
      (local.dx / box.size.width).clamp(0.0, 1.0),
      (local.dy / box.size.height).clamp(0.0, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapUp: (details) {
        if (widget.showControls) {
          widget.onDismissControls();
        } else {
          widget.onTapFocus(_normalize(details.globalPosition, context));
        }
      },
      onDoubleTap: widget.onDoubleTap,
      onLongPressStart: (details) {
        if (!widget.showControls) {
          HapticFeedback.heavyImpact();
          widget.onLongPressFocus(_normalize(details.globalPosition, context));
        }
      },
      onScaleStart: (details) {
        _lastScale = 1.0;
        _panTotal = Offset.zero;
        _isPinching = details.pointerCount >= 2;
        _isExposureDragging = details.pointerCount == 1 && widget.isFocusRingActive;
      },
      onScaleUpdate: (details) {
        if (details.pointerCount >= 2) {
          _isPinching = true;
          _isExposureDragging = false;
          final scaleDelta = details.scale / _lastScale;
          _lastScale = details.scale;
          widget.onPinchScaleDelta(scaleDelta);
        } else if (!_isPinching) {
          _panTotal += details.focalPointDelta;
          if (_isExposureDragging && widget.onExposureDrag != null) {
            widget.onExposureDrag!(details.focalPointDelta.dy);
          }
        }
      },
      onScaleEnd: (details) {
        if (!_isPinching && !_isExposureDragging) {
          final velocity = details.velocity.pixelsPerSecond;
          // Vertical swipe up -> open timeline
          if (velocity.dy < -300 || _panTotal.dy < -90) {
            if (_panTotal.dy.abs() > _panTotal.dx.abs()) {
              HapticFeedback.lightImpact();
              widget.onSwipeUp();
              _panTotal = Offset.zero;
              return;
            }
          }
          // Horizontal swipe -> mode switch
          if (velocity.dx > 200 || _panTotal.dx > 60) {
            if (_panTotal.dx.abs() > _panTotal.dy.abs()) {
              HapticFeedback.selectionClick();
              widget.onSwipeRight();
              _panTotal = Offset.zero;
              return;
            }
          } else if (velocity.dx < -200 || _panTotal.dx < -60) {
            if (_panTotal.dx.abs() > _panTotal.dy.abs()) {
              HapticFeedback.selectionClick();
              widget.onSwipeLeft();
              _panTotal = Offset.zero;
              return;
            }
          }
        }
        _isPinching = false;
        _isExposureDragging = false;
        _panTotal = Offset.zero;
      },
    );
  }
}

class _RotatingWidget extends StatelessWidget {
  final double turns;
  final Widget child;
  const _RotatingWidget({required this.turns, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: turns,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: child,
    );
  }
}

class _CameraLoadingScreen extends StatelessWidget {
  const _CameraLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(color: context.colors.accent, strokeWidth: 2),
    );
  }
}

class _CamIconButton extends StatelessWidget {
  final String id;
  final IconData icon;
  final VoidCallback? onTap;
  final bool active;

  const _CamIconButton({
    required this.id,
    required this.icon,
    this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key(id),
      onTap: onTap,
      child: Container(
        width: 48, height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? context.colors.accentWarm.withValues(alpha: 0.25)
              : Colors.black.withValues(alpha: 0.45),
          border: Border.all(
            color: active
                ? context.colors.accentWarm.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Icon(icon, color: active ? context.colors.accentWarm : Colors.white, size: 22),
      ),
    );
  }
}

class _FlashCycleButton extends StatelessWidget {
  final FlashMode flashMode;
  final VoidCallback onTap;
  const _FlashCycleButton({required this.flashMode, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    final Color color;
    switch (flashMode) {
      case FlashMode.off:
        icon = Icons.flash_off_rounded; color = Colors.white;
      case FlashMode.auto:
        icon = Icons.flash_auto_rounded; color = context.colors.accentWarm;
      case FlashMode.always:
        icon = Icons.flash_on_rounded; color = const Color(0xFFFFD600);
      case FlashMode.torch:
        icon = Icons.highlight_rounded; color = const Color(0xFFFFD600);
    }
    return GestureDetector(
      key: const Key('btn_flash'),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48, height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: flashMode == FlashMode.off
              ? Colors.black.withValues(alpha: 0.45)
              : color.withValues(alpha: 0.18),
          border: Border.all(
            color: flashMode == FlashMode.off
                ? Colors.white.withValues(alpha: 0.15)
                : color.withValues(alpha: 0.6),
            width: 1,
          ),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }
}

class _AspectRatioBadge extends StatelessWidget {
  final CameraAspectRatio ratio;
  final int deviceAngle;
  final VoidCallback onTap;
  const _AspectRatioBadge(
      {required this.ratio, required this.deviceAngle, required this.onTap});

  String get _displayLabel {
    final isLandscape = deviceAngle == 90 || deviceAngle == 270;
    if (isLandscape) {
      if (ratio == CameraAspectRatio.ratio9x16) return '16:9';
      if (ratio == CameraAspectRatio.ratio16x9) return '9:16';
    }
    return ratio.label;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Text(
          _displayLabel,
          style: const TextStyle(
            color: Colors.white, fontSize: 11,
            fontWeight: FontWeight.w600, letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

class _RecordingBadge extends StatelessWidget {
  final Duration duration;
  const _RecordingBadge({required this.duration});

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6, height: 6,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
          ),
          const SizedBox(width: 5),
          Text(
            'REC  ${_fmt(duration)}',
            style: SelfexTextStyles.modeLabel(context)
                .copyWith(fontSize: 11, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _ThinRingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color defaultColor;
  const _ThinRingPainter(
      {required this.progress, required this.activeColor, required this.defaultColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 2.0;
    final radius = (size.width / 2) - strokeWidth;

    canvas.drawCircle(center, radius,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth);

    final color = progress >= 1.0 ? activeColor : defaultColor;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2,
      2 * 3.14159 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ThinRingPainter old) => old.progress != progress;
}
