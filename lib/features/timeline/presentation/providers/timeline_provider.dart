// timeline_provider.dart — Supabase memory query with real-time updates
// REQUIREMENTS.md §3.3: Timeline (TML-01, TML-09)

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../upload/domain/models/memory_model.dart';
import 'album_provider.dart';

/// Tracks IDs of selected memories for batch operations
final selectedMemoriesProvider = StateProvider<Set<String>>((ref) => {});

/// Streams the timeline for the current user, ordered newest-first.
/// Uses Supabase real-time updates so new recordings appear automatically.
/// Includes error handling and fallback to REST query if realtime fails.
final timelineProvider = StreamProvider<List<MemoryModel>>((ref) {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return const Stream.empty();

  final selectedAlbum = ref.watch(selectedAlbumProvider);

  List<MemoryModel> filterMemories(List<Map<String, dynamic>> data) {
    final memories = data.map(MemoryModel.fromJson).toList();
    return memories.where((m) {
      if (m.uid != user.id || m.isDeleted) return false;
      if (m.album != selectedAlbum) return false;
      return true;
    }).toList();
  }

  // Create the realtime stream with error recovery.
  // Supabase .stream() can throw RealtimeSubscribeException when the
  // WebSocket connection drops (common on mobile networks).
  // We handle this by:
  // 1. Catching errors from the realtime stream
  // 2. Falling back to a one-time REST query so the UI still shows data
  // 3. Retrying the realtime stream after a delay

  final controller = StreamController<List<MemoryModel>>();

  StreamSubscription<List<Map<String, dynamic>>>? realtimeSub;
  Timer? retryTimer;

  void startRealtimeStream() {
    realtimeSub?.cancel();
    try {
      final stream = Supabase.instance.client
          .from(kMemoriesCollection)
          .stream(primaryKey: ['id'])
          .order('timestamp', ascending: false)
          .limit(kTimelinePageSize);

      realtimeSub = stream.listen(
        (data) {
          if (!controller.isClosed) {
            controller.add(filterMemories(data));
          }
        },
        onError: (Object error) async {
          debugPrint('Supabase realtime error: $error');
          // Fallback: do a one-time REST query so the UI has data
          try {
            final fallbackData = await Supabase.instance.client
                .from(kMemoriesCollection)
                .select()
                .eq('uid', user.id)
                .eq('is_deleted', false)
                .order('timestamp', ascending: false)
                .limit(kTimelinePageSize);
            if (!controller.isClosed) {
              controller.add(filterMemories(List<Map<String, dynamic>>.from(fallbackData)));
            }
          } catch (fallbackError) {
            debugPrint('Supabase fallback query error: $fallbackError');
            if (!controller.isClosed) {
              controller.addError(fallbackError);
            }
          }
          // Retry realtime connection after 5 seconds
          retryTimer?.cancel();
          retryTimer = Timer(const Duration(seconds: 5), () {
            if (!controller.isClosed) {
              startRealtimeStream();
            }
          });
        },
      );
    } catch (e) {
      debugPrint('Failed to start realtime stream: $e');
      if (!controller.isClosed) {
        controller.addError(e);
      }
    }
  }

  startRealtimeStream();

  ref.onDispose(() {
    realtimeSub?.cancel();
    retryTimer?.cancel();
    controller.close();
  });

  return controller.stream;
});

/// Search query results
final searchProvider =
    StreamProvider.family<List<MemoryModel>, SearchQuery>((ref, query) {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return const Stream.empty();

  var q = Supabase.instance.client
      .from(kMemoriesCollection)
      .select()
      .eq('uid', user.id)
      .eq('is_deleted', false);

  // Text search: matches tag or location_label
  if (query.textSearch != null && query.textSearch!.isNotEmpty) {
    q = q.or('tags.cs.{${query.textSearch}},location_label.ilike.%${query.textSearch}%');
  }

  // Date range filter
  if (query.startDate != null) {
    q = q.gte('timestamp', query.startDate!.toUtc().toIso8601String());
  }
  if (query.endDate != null) {
    q = q.lte('timestamp', query.endDate!.toUtc().toIso8601String());
  }

  return q
      .order('timestamp', ascending: false)
      .asStream()
      .map((data) => (data as List).map((e) => MemoryModel.fromJson(e)).toList());
});

class SearchQuery {
  final String? textSearch;
  final DateTime? startDate;
  final DateTime? endDate;

  const SearchQuery({
    this.textSearch,
    this.startDate,
    this.endDate,
  });

  @override
  bool operator ==(Object other) =>
      other is SearchQuery &&
      other.textSearch == textSearch &&
      other.startDate == startDate &&
      other.endDate == endDate;

  @override
  int get hashCode => Object.hash(textSearch, startDate, endDate);
}
