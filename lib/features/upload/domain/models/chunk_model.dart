// chunk_model.dart — Hive-persisted chunk entity
// REQUIREMENTS.md §3.2: Upload System (UPL-01, UPL-02, UPL-04)
// PRD.md §9.2: Upload State Machine

import 'package:hive/hive.dart';

part 'chunk_model.g.dart';

/// Upload state for a chunk.
/// Matches the state machine in PRD.md §9.2
@HiveType(typeId: 1)
enum UploadState {
  @HiveField(0)
  pending,

  @HiveField(1)
  uploading,

  @HiveField(2)
  paused,

  @HiveField(3)
  failed,

  @HiveField(4)
  completed,

  @HiveField(5)
  permanentFail,
}

/// A single video chunk stored in the local Hive queue.
/// Each chunk belongs to a memory and tracks its own upload state.
@HiveType(typeId: 0)
class ChunkModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String memoryId;

  /// Absolute path to the chunk file on device storage
  @HiveField(2)
  final String filePath;

  @HiveField(3)
  UploadState state;

  /// Number of upload attempts made so far
  @HiveField(4)
  int retryCount;

  /// Sequence index within the parent memory (0-based)
  @HiveField(5)
  final int chunkIndex;

  @HiveField(6)
  final DateTime createdAt;

  /// Firebase Storage download URL after successful upload
  @HiveField(7)
  String? remoteUrl;

  /// File size in bytes (for progress tracking)
  @HiveField(8)
  final int fileSizeBytes;

  ChunkModel({
    required this.id,
    required this.memoryId,
    required this.filePath,
    required this.chunkIndex,
    required this.fileSizeBytes,
    this.state = UploadState.pending,
    this.retryCount = 0,
    DateTime? createdAt,
    this.remoteUrl,
  }) : createdAt = createdAt ?? DateTime.now();

  ChunkModel copyWith({
    UploadState? state,
    int? retryCount,
    String? remoteUrl,
  }) {
    return ChunkModel(
      id: id,
      memoryId: memoryId,
      filePath: filePath,
      chunkIndex: chunkIndex,
      fileSizeBytes: fileSizeBytes,
      state: state ?? this.state,
      retryCount: retryCount ?? this.retryCount,
      createdAt: createdAt,
      remoteUrl: remoteUrl ?? this.remoteUrl,
    );
  }

  bool get canRetry => retryCount < 3 && state == UploadState.failed;

  @override
  String toString() =>
      'ChunkModel(id: $id, memoryId: $memoryId, index: $chunkIndex, state: $state, retries: $retryCount)';
}
