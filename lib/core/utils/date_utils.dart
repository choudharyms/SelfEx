// date_utils.dart — Date formatting utilities
// Used by timeline and search

import 'package:intl/intl.dart';

/// Formats a [DateTime] for display in the memory card.
String formatMemoryDate(DateTime date) {
  return DateFormat('d MMM yyyy, HH:mm').format(date);
}

/// Formats a video duration for display (MM:SS or H:MM:SS).
String formatDuration(Duration d) {
  if (d.inHours > 0) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Formats a file size in bytes to a human-readable string.
String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}
