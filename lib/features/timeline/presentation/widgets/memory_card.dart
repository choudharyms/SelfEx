// memory_card.dart — Timeline memory card widget
// REQUIREMENTS.md §3.3: TML-03 (thumbnail, duration, location, date, tags)
// PRD.md §6.5: Privacy lock icon on each card

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../upload/domain/models/memory_model.dart';

class MemoryCard extends StatelessWidget {
  final MemoryModel memory;
  final VoidCallback onTap;

  const MemoryCard({
    super.key,
    required this.memory,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Thumbnail
            Hero(
              tag: 'memory_${memory.id}',
              child: _Thumbnail(memory: memory),
            ),
            const SizedBox(width: 14),

            // Metadata
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Location & date row
                    Row(
                      children: [
                        if (memory.locationLabel != null) ...[
                          Icon(
                            Icons.location_on_outlined,
                            size: 12,
                            color: context.colors.textSecondary,
                          ),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              memory.locationLabel!,
                              style: SelfexTextStyles.cardMeta(context),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          DateFormat('d MMM, HH:mm').format(memory.timestamp),
                          style: SelfexTextStyles.cardMeta(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Tags
                    if (memory.tags.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        children: memory.tags.take(3).map((tag) => _TagChip(tag: tag)).toList(),
                      ),

                    const SizedBox(height: 6),

                    // Duration (video) or type label
                    Row(
                      children: [
                        Icon(
                          memory.type == MemoryType.video
                              ? Icons.videocam_outlined
                              : Icons.photo_camera_outlined,
                          size: 13,
                          color: context.colors.textHint,
                        ),
                        const SizedBox(width: 4),
                        if (memory.duration != null)
                          Text(
                            _formatDuration(memory.duration!),
                            style: SelfexTextStyles.caption(context),
                          )
                        else
                          Text(
                            memory.type == MemoryType.video ? 'Video' : 'Photo',
                            style: SelfexTextStyles.caption(context),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Right side: upload status + privacy lock
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _UploadStatusIcon(status: memory.uploadStatus),
                  const SizedBox(height: 8),
                  // Privacy lock — PRD.md §6.5
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: context.colors.textHint,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours}:$m:$s';
    }
    return '$m:$s';
  }
}

class _Thumbnail extends StatelessWidget {
  final MemoryModel memory;

  const _Thumbnail({required this.memory});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
      child: SizedBox(
        width: 90,
        height: 80,
        child: memory.thumbnailUrl != null
            ? CachedNetworkImage(
                imageUrl: memory.thumbnailUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => const _ThumbnailPlaceholder(),
                errorWidget: (_, __, ___) => const _ThumbnailPlaceholder(),
              )
            : const _ThumbnailPlaceholder(),
      ),
    );
  }
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.surfaceVariant,
      child: Icon(
        Icons.image_outlined,
        color: context.colors.textHint,
        size: 28,
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String tag;

  const _TagChip({required this.tag});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: context.colors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '#$tag',
        style: SelfexTextStyles.caption(context).copyWith(
          color: context.colors.accent,
          fontSize: 10,
        ),
      ),
    );
  }
}

/// Upload status icon — grey cloud=queued, pulsing=uploading, solid=done
/// REQUIREMENTS.md TML-08
class _UploadStatusIcon extends StatelessWidget {
  final MemoryUploadStatus status;

  const _UploadStatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MemoryUploadStatus.pending:
        return Icon(
          Icons.cloud_outlined,
          size: 16,
          color: context.colors.textHint,
        );
      case MemoryUploadStatus.uploading:
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.5, end: 1.0),
          duration: const Duration(milliseconds: 800),
          builder: (_, v, child) => Opacity(opacity: v, child: child),
          child: Icon(
            Icons.cloud_upload_outlined,
            size: 16,
            color: context.colors.accent,
          ),
        );
      case MemoryUploadStatus.complete:
        return Icon(
          Icons.cloud_done_outlined,
          size: 16,
          color: context.colors.uploadActive,
        );
      case MemoryUploadStatus.failed:
        return Icon(
          Icons.cloud_off_outlined,
          size: 16,
          color: context.colors.error,
        );
    }
  }
}
