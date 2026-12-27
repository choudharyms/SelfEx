// upload_repository.dart — Upload domain interface
// REQUIREMENTS.md §3.2: Upload System

import 'models/chunk_model.dart';

abstract class UploadRepository {
  /// Persist a chunk to the local queue
  Future<void> enqueueChunk(ChunkModel chunk);

  /// Get all chunks that need to be uploaded
  Future<List<ChunkModel>> getPendingChunks();

  /// Update chunk state in local store
  Future<void> updateChunkState(String chunkId, UploadState state, {String? remoteUrl, int? retryCount});

  /// Upload a chunk to remote storage and return download URL
  Future<String> uploadChunk(ChunkModel chunk);

  /// Delete a completed chunk's local file to free storage
  Future<void> deleteLocalChunkFile(String chunkId);
}
