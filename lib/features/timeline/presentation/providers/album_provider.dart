import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';

/// Fetches distinct album names from the user's memories
final albumListProvider = FutureProvider.autoDispose<List<String>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [kDefaultAlbum];

  try {
    final response = await Supabase.instance.client
        .from('albums')
        .select('name')
        .eq('uid', user.id);
        
    final Set<String> albums = {kDefaultAlbum}; // Always include default
    
    for (final row in response) {
      if (row['name'] != null && row['name'].toString().isNotEmpty) {
        albums.add(row['name'].toString());
      }
    }
    
    final list = albums.toList()..sort();
    // Ensure default album is first
    list.remove(kDefaultAlbum);
    list.insert(0, kDefaultAlbum);
    
    return list;
  } catch (e) {
    return [kDefaultAlbum];
  }
});

/// The currently selected album in the timeline
final selectedAlbumProvider = StateProvider<String>((ref) => kDefaultAlbum);

/// The currently selected album in the camera screen for new memories
final cameraAlbumProvider = StateProvider<String>((ref) => kDefaultAlbum);
