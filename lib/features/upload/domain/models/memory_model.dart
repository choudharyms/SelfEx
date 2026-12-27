// memory_model.dart — Firestore memory document model
// REQUIREMENTS.md §3.3: Memory Timeline & Organization
// REQUIREMENTS.md §3.4: Search (tags, location)

// (No Firestore needed)

/// Upload status of a complete memory (aggregate of its chunks).
enum MemoryUploadStatus {
  pending,    // Not yet uploaded
  uploading,  // Some chunks uploading
  complete,   // All chunks uploaded
  failed,     // One or more chunks permanently failed
}

/// Media type
enum MemoryType { photo, video }

/// A memory document stored in Supabase.
/// Path: /memories/{memoryId}
/// REQUIREMENTS.md §3.3, §3.6 (Supabase metadata)
class MemoryModel {
  final String id;
  final String uid;                    // Owner's Firebase Auth UID
  final MemoryType type;
  final DateTime timestamp;
  final String? locationLabel;         // Human-readable place name
  final double? latitude;
  final double? longitude;
  final List<String> tags;
  final String? thumbnailUrl;          // Firebase Storage URL
  final List<String> chunkUrls;        // Ordered chunk URLs (post-upload)
  final MemoryUploadStatus uploadStatus;
  final int totalChunks;
  final int completedChunks;
  final Duration? duration;            // Video duration
  final int fileSizeBytes;
  final bool isDeleted;
  final String? album;

  const MemoryModel({
    required this.id,
    required this.uid,
    required this.type,
    required this.timestamp,
    this.locationLabel,
    this.latitude,
    this.longitude,
    this.tags = const [],
    this.thumbnailUrl,
    this.chunkUrls = const [],
    this.uploadStatus = MemoryUploadStatus.pending,
    this.totalChunks = 0,
    this.completedChunks = 0,
    this.duration,
    this.fileSizeBytes = 0,
    this.isDeleted = false,
    this.album = 'Camera Roll',
  });

  /// Upload progress as a fraction [0.0 – 1.0]
  double get uploadProgress {
    if (totalChunks == 0) return 0.0;
    return completedChunks / totalChunks;
  }

  factory MemoryModel.fromJson(Map<String, dynamic> data) {
    return MemoryModel(
      id: data['id'] as String,
      uid: data['uid'] as String,
      type: MemoryType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => MemoryType.video,
      ),
      timestamp: DateTime.parse(data['timestamp'] as String).toLocal(),
      locationLabel: data['location_label'] as String?,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      tags: List<String>.from(data['tags'] ?? []),
      thumbnailUrl: data['thumbnail_url'] as String?,
      chunkUrls: List<String>.from(data['chunk_urls'] ?? []),
      uploadStatus: MemoryUploadStatus.values.firstWhere(
        (e) => e.name == data['upload_status'],
        orElse: () => MemoryUploadStatus.pending,
      ),
      totalChunks: data['total_chunks'] as int? ?? 0,
      completedChunks: data['completed_chunks'] as int? ?? 0,
      duration: data['duration_seconds'] != null
          ? Duration(seconds: data['duration_seconds'] as int)
          : null,
      fileSizeBytes: data['file_size_bytes'] is String
          ? int.tryParse(data['file_size_bytes']) ?? 0
          : (data['file_size_bytes'] as num?)?.toInt() ?? 0,
      isDeleted: data['is_deleted'] as bool? ?? false,
      album: data['album'] as String? ?? 'Camera Roll',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uid': uid,
      'type': type.name,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'location_label': locationLabel,
      'latitude': latitude,
      'longitude': longitude,
      'tags': tags,
      'thumbnail_url': thumbnailUrl,
      'chunk_urls': chunkUrls,
      'upload_status': uploadStatus.name,
      'total_chunks': totalChunks,
      'completed_chunks': completedChunks,
      'duration_seconds': duration?.inSeconds,
      'file_size_bytes': fileSizeBytes,
      'is_deleted': isDeleted,
      'album': album,
    };
  }

  MemoryModel copyWith({
    String? locationLabel,
    List<String>? tags,
    String? thumbnailUrl,
    List<String>? chunkUrls,
    MemoryUploadStatus? uploadStatus,
    int? totalChunks,
    int? completedChunks,
    Duration? duration,
    int? fileSizeBytes,
    bool? isDeleted,
    String? album,
  }) {
    return MemoryModel(
      id: id,
      uid: uid,
      type: type,
      timestamp: timestamp,
      locationLabel: locationLabel ?? this.locationLabel,
      latitude: latitude,
      longitude: longitude,
      tags: tags ?? this.tags,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      chunkUrls: chunkUrls ?? this.chunkUrls,
      uploadStatus: uploadStatus ?? this.uploadStatus,
      totalChunks: totalChunks ?? this.totalChunks,
      completedChunks: completedChunks ?? this.completedChunks,
      duration: duration ?? this.duration,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      isDeleted: isDeleted ?? this.isDeleted,
      album: album ?? this.album,
    );
  }
}
