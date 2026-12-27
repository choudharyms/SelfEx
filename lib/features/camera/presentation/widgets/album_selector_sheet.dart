import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../timeline/presentation/providers/album_provider.dart';

class AlbumSelectorSheet extends ConsumerStatefulWidget {
  const AlbumSelectorSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AlbumSelectorSheet(),
    );
  }

  @override
  ConsumerState<AlbumSelectorSheet> createState() => _AlbumSelectorSheetState();
}

class _AlbumSelectorSheetState extends ConsumerState<AlbumSelectorSheet> {
  final _newAlbumController = TextEditingController();
  bool _isCreatingNew = false;

  @override
  void dispose() {
    _newAlbumController.dispose();
    super.dispose();
  }

  void _selectAlbum(String albumName) {
    ref.read(cameraAlbumProvider.notifier).state = albumName;
    Navigator.of(context).pop();
  }

  Future<void> _createNewAlbum() async {
    final name = _newAlbumController.text.trim();
    if (name.isNotEmpty) {
      try {
        final uid = Supabase.instance.client.auth.currentUser?.id;
        if (uid != null) {
          await Supabase.instance.client.from('albums').insert({'uid': uid, 'name': name});
          ref.invalidate(albumListProvider);
        }
      } catch (e) {
        // Ignore errors (like duplicate album names)
      }
      _selectAlbum(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final albumsAsync = ref.watch(albumListProvider);
    final selectedAlbum = ref.watch(cameraAlbumProvider);

    return Container(
      decoration: BoxDecoration(
        color: context.colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        top: 24,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Save to Album', style: SelfexTextStyles.button(context)),
              IconButton(
                icon: Icon(Icons.close_rounded, color: context.colors.textSecondary),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isCreatingNew) ...[
            TextField(
              controller: _newAlbumController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'New album name',
                suffixIcon: IconButton(
                  icon: Icon(Icons.check_circle_rounded, color: context.colors.accent),
                  onPressed: _createNewAlbum,
                ),
              ),
              onSubmitted: (_) => _createNewAlbum(),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => setState(() => _isCreatingNew = false),
              child: Text('Cancel', style: TextStyle(color: context.colors.textSecondary)),
            ),
          ] else ...[
            albumsAsync.when(
              data: (albums) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...albums.map((album) {
                    final isSelected = album == selectedAlbum;
                    return ChoiceChip(
                      label: Text(album),
                      selected: isSelected,
                      onSelected: (_) => _selectAlbum(album),
                      selectedColor: context.colors.accent.withValues(alpha: 0.2),
                      backgroundColor: context.colors.surfaceVariant,
                      labelStyle: TextStyle(
                        color: isSelected ? context.colors.accent : context.colors.textPrimary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                      side: isSelected ? BorderSide(color: context.colors.accent) : BorderSide.none,
                    );
                  }),
                  ActionChip(
                    avatar: Icon(Icons.add_rounded, size: 16, color: context.colors.textSecondary),
                    label: Text('New Album', style: TextStyle(color: context.colors.textSecondary)),
                    backgroundColor: Colors.transparent,
                    side: BorderSide(color: context.colors.divider),
                    onPressed: () => setState(() => _isCreatingNew = true),
                  ),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Text('Error loading albums', style: TextStyle(color: context.colors.error)),
            ),
          ],
        ],
      ),
    );
  }
}
