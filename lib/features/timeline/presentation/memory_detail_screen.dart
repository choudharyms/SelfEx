// memory_detail_screen.dart — Full-screen memory detail and playback
// REQUIREMENTS.md §3.3: TML-05, TML-06
// Fixed: video streaming from Supabase chunk URLs

import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../upload/domain/models/memory_model.dart';
import '../../upload/services/upload_service.dart';
import 'providers/timeline_provider.dart';

class MemoryDetailScreen extends ConsumerStatefulWidget {
  final String memoryId;

  const MemoryDetailScreen({super.key, required this.memoryId});

  @override
  ConsumerState<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends ConsumerState<MemoryDetailScreen> {
  late PageController _pageController;
  int _currentIndex = 0;
  bool _initialized = false;

  @override
  void dispose() {
    if (_initialized) _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timelineAsync = ref.watch(timelineProvider);
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: timelineAsync.when(
        data: (memories) {
          if (!_initialized) {
            _currentIndex = memories.indexWhere((m) => m.id == widget.memoryId);
            if (_currentIndex == -1) _currentIndex = 0;
            _pageController = PageController(initialPage: _currentIndex);
            _initialized = true;
          }
          if (memories.isEmpty) {
            return Center(
              child: Text('Memory not found.',
                  style: SelfexTextStyles.body(context).copyWith(
                      color: context.colors.textSecondary)),
            );
          }

          return PageView.builder(
            controller: _pageController,
            itemCount: memories.length,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemBuilder: (context, index) {
              return _DetailContent(
                 key: ValueKey(memories[index].id),
                 memory: memories[index]
              );
            },
          );
        },
        loading: () => Center(
          child: CircularProgressIndicator(
              color: context.colors.accent, strokeWidth: 2),
        ),
        error: (e, _) => Center(
          child: Text('Error: $e',
              style: SelfexTextStyles.body(context).copyWith(
                  color: context.colors.textSecondary)),
        ),
      ),
    );
  }
}

class _DetailContent extends ConsumerStatefulWidget {
  final MemoryModel memory;
  const _DetailContent({super.key, required this.memory});

  @override
  ConsumerState<_DetailContent> createState() => _DetailContentState();
}

class _DetailContentState extends ConsumerState<_DetailContent>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _videoController;
  bool _videoInitialized = false;
  bool _videoError = false;
  bool _showControls = true;
  bool _isPlaying = false;
  late AnimationController _controlsFadeController;
  Timer? _hideControlsTimer;

  @override
  void initState() {
    super.initState();
    _controlsFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1.0,
    );
    _initVideo();
  }

  Future<void> _initVideo() async {
    final memory = widget.memory;
    if (memory.type == MemoryType.photo) return;

    final urls = memory.chunkUrls;
    if (urls.isEmpty) {
      // Fallback to local file
      final localPath = ref.read(uploadServiceProvider.notifier).getLocalPathForMemory(memory.id);
      if (localPath != null) {
        _loadVideoLocal(localPath);
      } else {
        setState(() => _videoError = false); // No chunks yet — still uploading
      }
      return;
    }

    _loadVideo(urls.first);
  }

  Future<void> _loadVideo(String url) async {
    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      await _initializeAndPlay(controller);
    } catch (e) {
      _handleVideoError(e);
    }
  }

  Future<void> _loadVideoLocal(String path) async {
    try {
      final controller = VideoPlayerController.file(File(path));
      await _initializeAndPlay(controller);
    } catch (e) {
      _handleVideoError(e);
    }
  }

  Future<void> _initializeAndPlay(VideoPlayerController controller) async {
    await controller.initialize();

    if (!mounted) {
      controller.dispose();
      return;
    }

    setState(() {
      _videoController?.dispose();
      _videoController = controller;
      _videoInitialized = true;
      _videoError = false;
    });

    await controller.play();
    controller.setLooping(true);
    _isPlaying = true;
    _scheduleHideControls();
  }

  void _handleVideoError(Object e) {
    if (mounted) {
      setState(() {
        _videoError = true;
        _videoInitialized = false;
      });
      debugPrint('[MemoryDetail] Video init error: $e');
    }
  }

  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _isPlaying) {
        _controlsFadeController.reverse();
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _controlsFadeController.forward();
      _scheduleHideControls();
    } else {
      _controlsFadeController.reverse();
    }
  }

  void _togglePlayback() {
    final ctrl = _videoController;
    if (ctrl == null) return;
    setState(() {
      if (ctrl.value.isPlaying) {
        ctrl.pause();
        _isPlaying = false;
        _controlsFadeController.forward();
        _showControls = true;
        _hideControlsTimer?.cancel();
      } else {
        ctrl.play();
        _isPlaying = true;
        _scheduleHideControls();
      }
    });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _controlsFadeController.dispose();
    _hideControlsTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memory = widget.memory;
    final isVideo = memory.type == MemoryType.video;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: GestureDetector(
        onTap: isVideo ? _toggleControls : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Media area ────────────────────────────────────────────────
            _buildMediaArea(context, memory, isVideo),

            // ── Video playback control (centre tap) ───────────────────────
            if (isVideo && _videoInitialized)
              AnimatedBuilder(
                animation: _controlsFadeController,
                builder: (_, child) => Opacity(
                  opacity: _controlsFadeController.value,
                  child: child,
                ),
                child: Center(
                  child: GestureDetector(
                    onTap: _togglePlayback,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: 0.5),
                      ),
                      child: Icon(
                        _videoController?.value.isPlaying == true
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                  ),
                ),
              ),

            // ── Video progress bar ─────────────────────────────────────────
            if (isVideo && _videoInitialized && _videoController != null)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: AnimatedBuilder(
                  animation: _controlsFadeController,
                  builder: (_, child) => Opacity(
                    opacity: _controlsFadeController.value,
                    child: child,
                  ),
                  child: _VideoProgressOverlay(
                      controller: _videoController!),
                ),
              ),

            // ── Bottom metadata panel ──────────────────────────────────────
            Positioned(
              bottom: isVideo && _videoInitialized ? 60 : 0,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _controlsFadeController,
                builder: (_, child) => Opacity(
                  opacity: _videoInitialized
                      ? _controlsFadeController.value
                      : 1.0,
                  child: child,
                ),
                child: _MetadataPanel(
                  memory: memory,
                  onCopy: () => _copyLink(context),
                  onShare: () => _shareMemory(context),
                  onDelete: () => _confirmDelete(context),
                ),
              ),
            ),

            // ── Back button ───────────────────────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      _GlassButton(
                        key: const Key('btn_back_from_detail'),
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => context.pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaArea(BuildContext context, MemoryModel memory, bool isVideo) {
    if (isVideo) {
      if (_videoInitialized && _videoController != null) {
        return Hero(
          tag: 'memory_${memory.id}',
          child: Container(
            color: Colors.black,
            child: Center(
              child: AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: VideoPlayer(_videoController!),
              ),
            ),
          ),
        );
      } else if (_videoError) {
        return Hero(
          tag: 'memory_${memory.id}',
          child: Container(
            color: context.colors.surface,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline_rounded,
                    size: 52, color: context.colors.error),
                const SizedBox(height: 12),
                Text('Could not play video.',
                    style: SelfexTextStyles.caption(context)),
              ],
            ),
          ),
        );
      } else {
        // Still loading / no chunks yet
        return Hero(
          tag: 'memory_${memory.id}',
          child: Container(
            color: Colors.black,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (memory.thumbnailUrl != null)
                  CachedNetworkImage(
                    imageUrl: memory.thumbnailUrl!,
                    fit: BoxFit.contain,
                  ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                        color: context.colors.accent, strokeWidth: 2),
                    const SizedBox(height: 16),
                    Text(
                      memory.chunkUrls.isEmpty
                          ? 'Uploading…'
                          : 'Preparing video…',
                      style: SelfexTextStyles.caption(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }
    }

    // Photo
    final imageUrl = memory.thumbnailUrl ?? 
        (memory.chunkUrls.isNotEmpty ? memory.chunkUrls.first : null);

    if (imageUrl != null) {
      return Hero(
        tag: 'memory_${memory.id}',
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.contain,
          placeholder: (_, __) => Center(
            child: CircularProgressIndicator(
                color: context.colors.accent, strokeWidth: 2),
          ),
          errorWidget: (_, __, ___) => _errorPlaceholder(context),
        ),
      );
    } else {
      final localPath = ref.read(uploadServiceProvider.notifier).getLocalPathForMemory(memory.id);
      if (localPath != null && File(localPath).existsSync()) {
        return Hero(
          tag: 'memory_${memory.id}',
          child: Image.file(
            File(localPath),
            fit: BoxFit.contain,
          ),
        );
      }
      return Hero(
        tag: 'memory_${memory.id}',
        child: _errorPlaceholder(context),
      );
    }
  }

  Widget _errorPlaceholder(BuildContext context) {
    return Container(
      color: context.colors.surface,
      child: Center(
        child: Icon(Icons.image_outlined,
            size: 72, color: context.colors.textHint),
      ),
    );
  }

  void _shareMemory(BuildContext context) {
    final memory = widget.memory;
    if (memory.chunkUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Media is still uploading...'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }
    final shareUrl = memory.chunkUrls.first;
    Share.share('Check out this memory: $shareUrl',
        subject: 'Shared from Selfex');
  }

  void _copyLink(BuildContext context) {
    final memory = widget.memory;
    if (memory.chunkUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Media is still uploading...'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }
    final shareUrl = memory.chunkUrls.first;
    Clipboard.setData(ClipboardData(text: shareUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Link copied to clipboard!'),
        backgroundColor: context.colors.accent,
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.colors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title:
            Text('Delete memory?', style: SelfexTextStyles.body(context)),
        content: Text(
          'This memory will be permanently deleted from the cloud.',
          style: SelfexTextStyles.caption(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: SelfexTextStyles.caption(context)
                    .copyWith(color: context.colors.textSecondary)),
          ),
          TextButton(
            key: const Key('btn_confirm_delete'),
            onPressed: () async {
              final uid = Supabase.instance.client.auth.currentUser?.id;
              if (uid != null) {
                try {
                  final folderPath = 'users/$uid/chunks/${widget.memory.id}';
                  final bucket = Supabase.instance.client.storage.from('vault');
                  final list = await bucket.list(path: folderPath);
                  if (list.isNotEmpty) {
                    final filesToRemove = list.map((x) => '$folderPath/${x.name}').toList();
                    await bucket.remove(filesToRemove);
                  }
                } catch (e) {
                  debugPrint('Storage cleanup failed: $e');
                }
              }
              await Supabase.instance.client
                  .from(kMemoriesCollection)
                  .delete().eq('id', widget.memory.id);
              if (context.mounted) {
                ref.invalidate(timelineProvider);
                Navigator.pop(context);
                context.pop();
              }
            },
            child: Text('Delete',
                style: SelfexTextStyles.caption(context)
                    .copyWith(color: context.colors.error)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _VideoProgressOverlay extends StatefulWidget {
  final VideoPlayerController controller;
  const _VideoProgressOverlay({required this.controller});

  @override
  State<_VideoProgressOverlay> createState() => _VideoProgressOverlayState();
}

class _VideoProgressOverlayState extends State<_VideoProgressOverlay> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onUpdate);
  }

  void _onUpdate() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_onUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.controller.value;
    final progress = value.duration.inMilliseconds > 0
        ? value.position.inMilliseconds / value.duration.inMilliseconds
        : 0.0;

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black.withValues(alpha: 0.7), Colors.transparent],
        ),
      ),
      child: SliderTheme(
        data: SliderThemeData(
          trackHeight: 2,
          thumbShape:
              const RoundSliderThumbShape(enabledThumbRadius: 5),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
          activeTrackColor: context.colors.accent,
          inactiveTrackColor: Colors.white24,
          thumbColor: Colors.white,
          overlayColor: context.colors.accent.withValues(alpha: 0.2),
        ),
        child: Slider(
          value: progress.clamp(0.0, 1.0),
          onChanged: (v) {
            final seek = Duration(
                milliseconds:
                    (v * value.duration.inMilliseconds).round());
            widget.controller.seekTo(seek);
          },
        ),
      ),
    );
  }
}

class _MetadataPanel extends StatelessWidget {
  final MemoryModel memory;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  const _MetadataPanel({
    required this.memory,
    required this.onCopy,
    required this.onShare,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withValues(alpha: 0.90),
            Colors.transparent,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 11, color: context.colors.textHint),
              const SizedBox(width: 4),
              Text('Private', style: SelfexTextStyles.caption(context)),
              const SizedBox(width: 8),
              Text(
                DateFormat('d MMM yyyy, HH:mm').format(memory.timestamp),
                style: SelfexTextStyles.caption(context),
              ),
              const Spacer(),
              _ActionBtn(
                  icon: Icons.copy_rounded, onTap: onCopy),
              const SizedBox(width: 4),
              _ActionBtn(
                  icon: Icons.ios_share_rounded, onTap: onShare),
              const SizedBox(width: 4),
              _ActionBtn(
                  icon: Icons.delete_outline_rounded,
                  color: context.colors.error,
                  onTap: onDelete),
            ],
          ),
          if (memory.locationLabel != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 13, color: context.colors.textSecondary),
                const SizedBox(width: 4),
                Text(memory.locationLabel!,
                    style: SelfexTextStyles.cardMeta(context)),
              ],
            ),
          ],
          if (memory.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: memory.tags
                  .map((t) => _Tag(tag: t))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String tag;
  const _Tag({required this.tag});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: context.colors.accent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: context.colors.accent.withValues(alpha: 0.3), width: 0.5),
      ),
      child: Text(
        '#$tag',
        style: SelfexTextStyles.caption(context).copyWith(
          color: context.colors.accent,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    this.color = Colors.white,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.1),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GlassButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.45),
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.2), width: 0.8),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}

