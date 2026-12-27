// memory_grid_tile.dart — Premium square grid thumbnail tile
// Replaces the old horizontal list card for the grid view.

import 'dart:io';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_thumbnail/video_thumbnail.dart';


import '../../../../core/theme/app_theme.dart';
import '../../../upload/domain/models/memory_model.dart';
import '../../../upload/services/upload_service.dart';
import '../providers/timeline_provider.dart';

class MemoryGridTile extends ConsumerWidget {
  final MemoryModel memory;
  final VoidCallback onTap;

  const MemoryGridTile({
    super.key,
    required this.memory,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedMemoriesProvider);
    final isSelected = selected.contains(memory.id);
    final isSelectionMode = selected.isNotEmpty;

    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Thumbnail ─────────────────────────────────────────────────
              Hero(
                tag: 'memory_${memory.id}',
                child: _thumbnail(context, ref),
              ),

              // ── Bottom gradient overlay ───────────────────────────────────
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 48,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.72),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // ── Video duration badge ──────────────────────────────────────
              if (memory.type == MemoryType.video)
                Positioned(
                  bottom: 5,
                  left: 6,
                  child: Row(
                    children: [
                      const Icon(Icons.videocam_rounded,
                          size: 10, color: Colors.white70),
                      const SizedBox(width: 2),
                      Text(
                        memory.duration != null
                            ? _fmtDuration(memory.duration!)
                            : 'Video',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),

              // ── Upload status badge (top-right) ───────────────────────────
              Positioned(
                top: 5,
                right: 5,
                child: _uploadBadge(context),
              ),

              // ── Pressed ripple / scale effect ─────────────────────────────
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    if (isSelectionMode) {
                      final next = Set<String>.from(selected);
                      if (isSelected) { next.remove(memory.id); } else { next.add(memory.id); }
                      ref.read(selectedMemoriesProvider.notifier).state = next;
                    } else {
                      onTap();
                    }
                  },
                  onLongPress: () {
                    final next = Set<String>.from(selected)..add(memory.id);
                    ref.read(selectedMemoriesProvider.notifier).state = next;
                  },
                  splashColor: Colors.white.withValues(alpha: 0.08),
                  highlightColor: Colors.transparent,
                ),
              ),

              // ── Selection Overlay ─────────────────────────────────────────
              if (isSelected)
                Container(
                  color: context.colors.accent.withValues(alpha: 0.3),
                  alignment: Alignment.topLeft,
                  padding: const EdgeInsets.all(6),
                  child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                ),
            ],
          ),
        ),
      )
        .animate()
        .fadeIn(duration: const Duration(milliseconds: 250))
        .scale(begin: const Offset(0.96, 0.96), duration: const Duration(milliseconds: 250));
  }

  Widget _thumbnail(BuildContext context, WidgetRef ref) {
    final imageUrl = memory.thumbnailUrl ?? 
        (memory.type == MemoryType.photo && memory.chunkUrls.isNotEmpty ? memory.chunkUrls.first : null);

    if (imageUrl != null) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        memCacheWidth: 250, // Added to significantly speed up decoding
        placeholder: (_, __) => _shimmerPlaceholder(context),
        errorWidget: (_, __, ___) => _iconPlaceholder(context),
      );
    }
    
    // Fallback to local file if not uploaded yet
    final uploadService = ref.read(uploadServiceProvider.notifier);
    final localPath = uploadService.getLocalPathForMemory(memory.id);
    
    if (localPath != null) {
      if (memory.type == MemoryType.photo) {
        return Image.file(
          File(localPath),
          fit: BoxFit.cover,
        );
      } else if (memory.type == MemoryType.video) {
        return FutureBuilder<Uint8List?>(
          future: VideoThumbnail.thumbnailData(
            video: localPath,
            imageFormat: ImageFormat.JPEG,
            maxHeight: 250,
            quality: 75,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _shimmerPlaceholder(context);
            }
            if (snapshot.hasData && snapshot.data != null) {
              return Image.memory(
                snapshot.data!,
                fit: BoxFit.cover,
              );
            }
            return _iconPlaceholder(context);
          },
        );
      }
    }

    // If local file is missing and it's an uploaded video without a thumb URL (should be rare)
    if (memory.type == MemoryType.video && memory.chunkUrls.isNotEmpty) {
      return FutureBuilder<Uint8List?>(
        future: VideoThumbnail.thumbnailData(
          video: memory.chunkUrls.first,
          imageFormat: ImageFormat.JPEG,
          maxHeight: 250,
          quality: 75,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _shimmerPlaceholder(context);
          }
          if (snapshot.hasData && snapshot.data != null) {
            return Image.memory(
              snapshot.data!,
              fit: BoxFit.cover,
            );
          }
          return _iconPlaceholder(context);
        },
      );
    }

    return _iconPlaceholder(context);
  }

  Widget _shimmerPlaceholder(BuildContext context) {
    return Container(color: context.colors.surfaceVariant)
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .shimmer(
          duration: 1200.ms,
          color: context.colors.shimmerHighlight,
        );
  }

  Widget _iconPlaceholder(BuildContext context) {
    return Container(
      color: context.colors.surfaceVariant,
      child: Icon(
        memory.type == MemoryType.video
            ? Icons.videocam_outlined
            : Icons.image_outlined,
        color: context.colors.textHint,
        size: 26,
      ),
    );
  }

  Widget _uploadBadge(BuildContext context) {
    switch (memory.uploadStatus) {
      case MemoryUploadStatus.pending:
        return const _SmallIcon(
            icon: Icons.cloud_queue_outlined, color: Colors.white54);
      case MemoryUploadStatus.uploading:
        return _SmallIcon(
            icon: Icons.cloud_upload_outlined,
            color: context.colors.accent)
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .fade(begin: 0.5, end: 1.0, duration: 700.ms);
      case MemoryUploadStatus.complete:
        return _SmallIcon(
            icon: Icons.cloud_done_outlined,
            color: context.colors.uploadActive);
      case MemoryUploadStatus.failed:
        return _SmallIcon(
            icon: Icons.cloud_off_outlined, color: context.colors.error);
    }
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

class _SmallIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _SmallIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 10, color: color),
    );
  }
}
