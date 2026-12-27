// upload_service.dart — Core upload pipeline
// REQUIREMENTS.md §3.2: Upload System (UPL-01 through UPL-12)
// PRD.md §5.3: Offline → reconnect → auto-resume flow

import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../timeline/presentation/providers/timeline_provider.dart';
import '../domain/models/chunk_model.dart';
import '../domain/models/memory_model.dart';

/// State exposed by the upload service
class UploadServiceState {
  final bool isUploading;
  final bool isOffline;
  final double overallProgress;  // 0.0–1.0 for current session
  final int pendingCount;
  final String? currentMemoryId;

  const UploadServiceState({
    this.isUploading = false,
    this.isOffline = false,
    this.overallProgress = 0.0,
    this.pendingCount = 0,
    this.currentMemoryId,
  });

  UploadServiceState copyWith({
    bool? isUploading,
    bool? isOffline,
    double? overallProgress,
    int? pendingCount,
    String? currentMemoryId,
  }) {
    return UploadServiceState(
      isUploading: isUploading ?? this.isUploading,
      isOffline: isOffline ?? this.isOffline,
      overallProgress: overallProgress ?? this.overallProgress,
      pendingCount: pendingCount ?? this.pendingCount,
      currentMemoryId: currentMemoryId ?? this.currentMemoryId,
    );
  }
}

final uploadServiceProvider =
    StateNotifierProvider<UploadServiceNotifier, UploadServiceState>((ref) {
  return UploadServiceNotifier(ref);
});

class UploadServiceNotifier extends StateNotifier<UploadServiceState> {
  final Ref ref;
  UploadServiceNotifier(this.ref) : super(const UploadServiceState()) {
    _init();
  }

  final _uuid = const Uuid();
  late Box<ChunkModel> _chunkBox;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  
  int _activeUploadsCount = 0;
  final Set<String> _processingChunkIds = {};
  final Map<String, DateTime> _chunkBackoffUntil = {};

  String? _activeMemoryId;

  Future<void> _init() async {
    _chunkBox = await Hive.openBox<ChunkModel>(kChunkQueueBox);

    _connectivitySub = Connectivity()
        .onConnectivityChanged
        .listen(_onConnectivityChanged);

    final result = await Connectivity().checkConnectivity();
    final isOffline = result.contains(ConnectivityResult.none);
    state = state.copyWith(isOffline: isOffline);

    _resumePendingUploads();
    
    // Periodically process queue to handle backoffs
    Timer.periodic(const Duration(seconds: 2), (_) {
      if (!state.isOffline) _processQueue();
    });
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    final isOffline = results.isEmpty ||
        (results.length == 1 && results[0] == ConnectivityResult.none);

    state = state.copyWith(isOffline: isOffline);

    if (!isOffline) {
      debugPrint('[UploadService] Connectivity restored — resuming uploads');
      _resumePendingUploads();
    }
  }

  void startRecording({String? album}) {
    _activeMemoryId = _uuid.v4();
    state = state.copyWith(
      isUploading: true,
      overallProgress: 0,
      currentMemoryId: _activeMemoryId,
    );

    _createMemoryDocument(_activeMemoryId!, type: MemoryType.video, album: album);
    debugPrint('[UploadService] Started recording: $_activeMemoryId in $album');
  }

  Future<void> finalizeRecording(List<String> videoPaths) async {
    if (_activeMemoryId == null) return;

    final memId = _activeMemoryId!;
    try {
      int index = 0;
      for (final path in videoPaths) {
        final file = File(path);
        final fileSize = file.existsSync() ? file.lengthSync() : 0;
        
        final chunk = ChunkModel(
          id: _uuid.v4(),
          memoryId: memId,
          filePath: path,
          chunkIndex: index++,
          fileSizeBytes: fileSize,
        );
        
        _chunkBox.put(chunk.id, chunk);
      }
      
      _updateMemoryTotalChunks(memId, videoPaths.length);
      _updatePendingCount();

      if (!state.isOffline) {
        _processQueue();
      }
    } catch (e) {
      debugPrint('[UploadService] Failed to register video: $e');
    }

    debugPrint('[UploadService] Recording finalized: $_activeMemoryId');
    _activeMemoryId = null;
  }

  void enqueuePhoto(String filePath, {String? album}) {
    final memoryId = _uuid.v4();
    final chunkId = _uuid.v4();

    final chunk = ChunkModel(
      id: chunkId,
      memoryId: memoryId,
      filePath: filePath,
      chunkIndex: 0,
      fileSizeBytes: File(filePath).existsSync()
          ? File(filePath).lengthSync()
          : 0,
    );

    _createMemoryDocument(memoryId, type: MemoryType.photo, album: album);
    _updateMemoryTotalChunks(memoryId, 1);
    
    _chunkBox.put(chunk.id, chunk);
    _updatePendingCount();

    if (!state.isOffline) {
      _processQueue();
    }
  }

  String? getLocalPathForMemory(String memoryId) {
    try {
      final chunks = _chunkBox.values.where((c) => c.memoryId == memoryId).toList()
        ..sort((a, b) => a.chunkIndex.compareTo(b.chunkIndex));
      if (chunks.isNotEmpty && File(chunks.first.filePath).existsSync()) {
        return chunks.first.filePath;
      }
    } catch (_) {}
    return null;
  }

  void _processQueue() {
    if (state.isOffline) return;

    final now = DateTime.now();
    final availableCapacity = kMaxConcurrentUploads - _activeUploadsCount;
    if (availableCapacity <= 0) return;

    final pending = _chunkBox.values
        .where((c) =>
            !_processingChunkIds.contains(c.id) &&
            (c.state == UploadState.pending || (c.state == UploadState.failed && c.canRetry)))
        .where((c) {
          final backoff = _chunkBackoffUntil[c.id];
          return backoff == null || now.isAfter(backoff);
        })
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final chunksToProcess = pending.take(availableCapacity).toList();

    for (final chunk in chunksToProcess) {
      _activeUploadsCount++;
      _processingChunkIds.add(chunk.id);
      _uploadChunk(chunk).whenComplete(() {
        _activeUploadsCount--;
        _processingChunkIds.remove(chunk.id);
        _updatePendingCount();
        _processQueue(); // Try to process next chunk
      });
    }
  }

  Future<void> _uploadChunk(ChunkModel chunk) async {
    chunk.state = UploadState.uploading;
    await chunk.save();

    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) throw Exception('User not authenticated');

      final file = File(chunk.filePath);

      if (!await file.exists()) {
        chunk.state = UploadState.permanentFail;
        await chunk.save();
        debugPrint('[UploadService] Chunk file missing, skipping: ${chunk.id}');
        return;
      }

      final memoryRes = await Supabase.instance.client
          .from('memories')
          .select('type')
          .eq('id', chunk.memoryId)
          .maybeSingle();

      final isVideo = (memoryRes?['type'] == 'video') || chunk.filePath.toLowerCase().endsWith('.mp4');
      final contentType = isVideo ? 'video/mp4' : 'image/jpeg';
      final ext = isVideo ? 'mp4' : 'jpg';

      final storagePath = 'users/$uid/chunks/${chunk.memoryId}/${chunk.id}.$ext';
      final bucket = Supabase.instance.client.storage.from('vault');

      await bucket.uploadBinary(
        storagePath,
        file.readAsBytesSync(),
        fileOptions: FileOptions(
          contentType: contentType,
          upsert: true,
        ),
      ).timeout(const Duration(minutes: 5), onTimeout: () {
        throw TimeoutException('Supabase upload timed out after 5 minutes');
      });

      final downloadUrl = bucket.getPublicUrl(storagePath);

      chunk.state = UploadState.completed;
      chunk.remoteUrl = downloadUrl;
      await chunk.save();

      String? thumbnailUrl;
      try {
        if (isVideo && chunk.chunkIndex == 0) { // Only generate thumbnail for first chunk
          final tempDir = await getTemporaryDirectory();
          final thumbPath = await VideoThumbnail.thumbnailFile(
            video: file.path,
            thumbnailPath: tempDir.path,
            imageFormat: ImageFormat.JPEG,
            maxHeight: 400,
            quality: 75,
          ).timeout(const Duration(seconds: 15), onTimeout: () {
            throw TimeoutException('VideoThumbnail generation timed out');
          });
          
          if (thumbPath != null) {
            final thumbFile = File(thumbPath);
            final thumbStoragePath = 'users/$uid/chunks/${chunk.memoryId}/thumb.jpg';
            await bucket.uploadBinary(
              thumbStoragePath,
              thumbFile.readAsBytesSync(),
              fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
            ).timeout(const Duration(seconds: 45));
            thumbnailUrl = bucket.getPublicUrl(thumbStoragePath);
          }
        } else if (!isVideo) {
          thumbnailUrl = downloadUrl;
        }
      } catch (e) {
        debugPrint('[UploadService] Thumbnail generation failed: $e');
      }

      await _updateMemoryChunkComplete(chunk, downloadUrl, thumbnailUrl);

      // Clean up local file only after successful upload and DB update
      if (file.existsSync()) {
        file.deleteSync();
      }

      debugPrint('[UploadService] ✓ Chunk ${chunk.chunkIndex} uploaded: ${chunk.id}');
    } catch (e) {
      chunk.retryCount++;
      if (chunk.retryCount >= kMaxChunkRetries) {
        chunk.state = UploadState.permanentFail;
        debugPrint('[UploadService] Chunk permanently failed: ${chunk.id}');
      } else {
        chunk.state = UploadState.failed;
        debugPrint('[UploadService] Chunk failed (attempt ${chunk.retryCount}): ${chunk.id} — $e');
        
        final delaySeconds = kRetryBaseDelaySeconds * (1 << chunk.retryCount);
        _chunkBackoffUntil[chunk.id] = DateTime.now().add(Duration(seconds: delaySeconds));
      }
      await chunk.save();
    }
  }

  Future<void> _resumePendingUploads() async {
    final pending = _chunkBox.values
        .where((c) =>
            c.state == UploadState.pending ||
            c.state == UploadState.uploading ||
            (c.state == UploadState.failed && c.canRetry))
        .toList();

    if (pending.isNotEmpty) {
      for (final chunk in pending.where((c) => c.state == UploadState.uploading)) {
        chunk.state = UploadState.pending;
        await chunk.save();
      }

      _updatePendingCount();
      debugPrint('[UploadService] Resuming ${pending.length} pending chunks');
      _processQueue();
    }
  }

  void _updatePendingCount() {
    final chunks = _chunkBox.values.toList();
    
    final pendingCount = chunks
        .where((c) =>
            c.state == UploadState.pending ||
            c.state == UploadState.uploading ||
            c.state == UploadState.failed)
        .length;
        
    final completedCount = chunks.where((c) => c.state == UploadState.completed).length;
    final totalCount = pendingCount + completedCount;
    
    double progress = 0.0;
    if (totalCount > 0) {
      // Calculate progress based on bytes if possible, but fallback to count
      final totalBytes = chunks.fold<int>(0, (sum, c) => sum + c.fileSizeBytes);
      if (totalBytes > 0) {
        final completedBytes = chunks
            .where((c) => c.state == UploadState.completed)
            .fold<int>(0, (sum, c) => sum + c.fileSizeBytes);
        
        // Add partial progress for uploading chunks (simulate 50% for active uploads)
        final uploadingBytes = chunks
            .where((c) => c.state == UploadState.uploading)
            .fold<int>(0, (sum, c) => sum + c.fileSizeBytes);
            
        progress = (completedBytes + (uploadingBytes * 0.5)) / totalBytes;
      } else {
        progress = completedCount / totalCount;
      }
    }

    state = state.copyWith(
      pendingCount: pendingCount, 
      isUploading: pendingCount > 0,
      overallProgress: progress.clamp(0.0, 1.0),
    );
  }

  Future<void> _createMemoryDocument(
    String memoryId, {
    MemoryType type = MemoryType.video,
    String? album,
  }) async {
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) return;

      final memory = MemoryModel(
        id: memoryId,
        uid: uid,
        type: type,
        timestamp: DateTime.now(),
        uploadStatus: MemoryUploadStatus.pending,
        album: album ?? kDefaultAlbum,
      );

      await Supabase.instance.client
          .from(kMemoriesCollection)
          .insert(memory.toJson());
          
      // Make it appear immediately
      ref.invalidate(timelineProvider);
    } catch (e) {
      debugPrint('[UploadService] Failed to create memory doc: $e');
    }
  }

  Future<void> _updateMemoryTotalChunks(String memoryId, int totalChunks) async {
    try {
      await Supabase.instance.client
          .from(kMemoriesCollection)
          .update({'total_chunks': totalChunks})
          .eq('id', memoryId);
    } catch (e) {
      debugPrint('[UploadService] Failed to update total chunks: $e');
    }
  }

  Future<void> _updateMemoryChunkComplete(
    ChunkModel chunk,
    String downloadUrl,
    String? thumbnailUrl,
  ) async {
    try {
      // Read current state using explicit columns
      final response = await Supabase.instance.client
          .from(kMemoriesCollection)
          .select('completed_chunks, total_chunks, chunk_urls')
          .eq('id', chunk.memoryId)
          .single();

      final chunksCount = (response['completed_chunks'] as int? ?? 0) + 1;
      final totalChunks = response['total_chunks'] as int? ?? 1;
      final urls = List<String>.from(response['chunk_urls'] ?? [])
        ..add(downloadUrl);

      final isComplete = chunksCount >= totalChunks;

      final updateData = <String, dynamic>{
        'completed_chunks': chunksCount,
        'chunk_urls': urls,
        'upload_status': isComplete ? MemoryUploadStatus.complete.name : MemoryUploadStatus.uploading.name,
      };

      if (thumbnailUrl != null) {
        updateData['thumbnail_url'] = thumbnailUrl;
      }

      await Supabase.instance.client.from(kMemoriesCollection).update(updateData).eq('id', chunk.memoryId).timeout(const Duration(seconds: 15));
      
      // Invalidate timeline so UI updates
      ref.invalidate(timelineProvider);
    } catch (e) {
      debugPrint('[UploadService] Failed to update memory doc: $e');
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
