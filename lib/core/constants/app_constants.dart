// app_constants.dart — Selfex global constants
// REQUIREMENTS.md §3.2: Upload System
// REQUIREMENTS.md §3.7: Storage Quality Tiers


/// Maximum retry attempts for a failed chunk upload.
/// REQUIREMENTS.md UPL-05
const int kMaxChunkRetries = 3;

/// Exponential backoff base delay in seconds for retries.
const int kRetryBaseDelaySeconds = 2;

/// Max concurrent chunk uploads
const int kMaxConcurrentUploads = 4;

/// Video segment duration for chunking during recording
const int kVideoSegmentDurationSeconds = 30;

/// Default album name
const String kDefaultAlbum = 'Camera Roll';

/// Hive box names
const String kChunkQueueBox = 'chunk_queue';
const String kMemoryMetaBox = 'memory_meta';
const String kSettingsBox = 'settings';

/// Firestore collection names
const String kMemoriesCollection = 'memories';

/// Firebase Storage path template
/// /users/{uid}/chunks/{memoryId}/{chunkId}.mp4
const String kStoragePath = 'users';

/// Offline chunk cache warning threshold (bytes) — 500 MB
const int kOfflineCacheWarnBytes = 500 * 1024 * 1024;

/// Low battery threshold — pause uploads below this percentage
const int kLowBatteryThreshold = 15;

/// Timeline page size — Supabase pagination
const int kTimelinePageSize = 50;

/// Storage quality tier identifiers
enum StorageQuality {
  original,
  highQuality,
  storageSaver,
}

extension StorageQualityExtension on StorageQuality {
  String get label {
    switch (this) {
      case StorageQuality.original:
        return 'Original';
      case StorageQuality.highQuality:
        return 'High Quality';
      case StorageQuality.storageSaver:
        return 'Storage Saver';
    }
  }

  String get description {
    switch (this) {
      case StorageQuality.original:
        return 'No compression. Full original quality.';
      case StorageQuality.highQuality:
        return 'Slight compression, imperceptible quality loss (~60% size).';
      case StorageQuality.storageSaver:
        return 'Significant compression, smaller files for mobile viewing.';
    }
  }

  /// FFmpeg CRF value (video quality factor — lower = better quality)
  int? get ffmpegCrf {
    switch (this) {
      case StorageQuality.original:
        return null; // No transcoding
      case StorageQuality.highQuality:
        return 23;   // Visually lossless
      case StorageQuality.storageSaver:
        return 35;   // Noticeable but acceptable
    }
  }
}

/// Capture modes available on the camera screen.
/// REQUIREMENTS.md CAM-02
enum CaptureMode { photo, video, burst }

extension CaptureModeExtension on CaptureMode {
  String get label {
    switch (this) {
      case CaptureMode.photo:
        return 'PHOTO';
      case CaptureMode.video:
        return 'VIDEO';
      case CaptureMode.burst:
        return 'BURST';
    }
  }
}

/// Aspect ratio options for camera capture.
enum CameraAspectRatio { ratio9x16, ratio16x9, ratio1x1, ratio4x3 }

extension CameraAspectRatioExtension on CameraAspectRatio {
  String get label {
    switch (this) {
      case CameraAspectRatio.ratio9x16:
        return '9:16';
      case CameraAspectRatio.ratio16x9:
        return '16:9';
      case CameraAspectRatio.ratio1x1:
        return '1:1';
      case CameraAspectRatio.ratio4x3:
        return '4:3';
    }
  }

  double get aspectValue {
    switch (this) {
      case CameraAspectRatio.ratio9x16:
        return 9 / 16;
      case CameraAspectRatio.ratio16x9:
        return 16 / 9;
      case CameraAspectRatio.ratio1x1:
        return 1.0;
      case CameraAspectRatio.ratio4x3:
        return 4 / 3;
    }
  }
}

/// Camera timer options in seconds. 0 means no timer.
const List<int> kCameraTimerOptions = [0, 3, 5, 10];

