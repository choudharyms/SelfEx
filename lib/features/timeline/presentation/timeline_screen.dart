// timeline_screen.dart — Premium memories grid view
// REQUIREMENTS.md §3.3: Memory Timeline & Organization (TML-01 through TML-09)

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_theme.dart';
import '../../upload/domain/models/memory_model.dart';
import 'providers/timeline_provider.dart';
import 'widgets/memory_grid_tile.dart';
import 'providers/album_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';

class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timelineAsync = ref.watch(timelineProvider);

    return Scaffold(
      backgroundColor: context.colors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(context, ref),
          timelineAsync.when(
            data: (memories) => _buildContent(context, memories),
            loading: () => _buildLoadingSkeleton(context),
            error: (e, _) => SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.wifi_off_rounded,
                        size: 48, color: context.colors.textHint),
                    const SizedBox(height: 16),
                    Text(
                      'Could not load memories.',
                      style: SelfexTextStyles.body(context).copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('$e',
                        style: SelfexTextStyles.caption(context),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedMemoriesProvider);

    if (selected.isNotEmpty) {
      return SliverAppBar(
        backgroundColor: context.colors.accent,
        pinned: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => ref.read(selectedMemoriesProvider.notifier).state = {},
        ),
        title: Text('${selected.length} Selected',
            style: SelfexTextStyles.body(context).copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
            onPressed: () => _confirmBatchDelete(context, ref, selected),
          ),
        ],
      );
    }

    return SliverAppBar(
      backgroundColor: context.colors.background,
      pinned: true,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          Text(
            'Memories',
            style: SelfexTextStyles.authHeadline(context).copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          _AppBarButton(
            key: const Key('btn_search'),
            icon: Icons.search_rounded,
            onTap: () => context.push('/camera/search'),
          ),
          const SizedBox(width: 6),
          _AppBarButton(
            key: const Key('btn_profile'),
            icon: Icons.person_outline_rounded,
            onTap: () => context.push('/settings'),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48.5),
        child: Column(
          children: [
            _AlbumTabBar(),
            Container(height: 0.5, color: context.colors.divider),
          ],
        ),
      ),
    );
  }

  void _confirmBatchDelete(BuildContext context, WidgetRef ref, Set<String> selected) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.colors.surface,
        title: Text('Delete ${selected.length} items?'),
        content: const Text('These items will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: context.colors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              for (final id in selected) {
                await Supabase.instance.client
                    .from(kMemoriesCollection)
                    .update({'is_deleted': true}).eq('id', id);
              }
              ref.read(selectedMemoriesProvider.notifier).state = {};
              ref.invalidate(timelineProvider);
            },
            child: Text('Delete', style: TextStyle(color: context.colors.error)),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<MemoryModel> memories) {
    if (memories.isEmpty) {
      return SliverFillRemaining(child: _EmptyState());
    }

    final sections = _groupMemories(memories);

    // Build one big list of flat widgets: headers + rows of 3
    final flatWidgets = <Widget>[];

    for (int si = 0; si < sections.length; si++) {
      final section = sections[si];

      // Section header (plain widget, not wrapped in SliverToBoxAdapter)
      flatWidgets.add(
        _SectionHeader(label: section.header, sectionIndex: si),
      );

      // Build rows of 3 tiles
      final rows = <List<MemoryModel>>[];
      for (int i = 0; i < section.memories.length; i += 3) {
        final end = (i + 3).clamp(0, section.memories.length);
        rows.add(section.memories.sublist(i, end));
      }

      for (final row in rows) {
        flatWidgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              children: [
                for (int i = 0; i < 3; i++)
                  Expanded(
                    child: i < row.length
                        ? Padding(
                            padding: const EdgeInsets.all(1.5),
                            child: MemoryGridTile(
                              key: ValueKey(row[i].id),
                              memory: row[i],
                              onTap: () =>
                                  context.push('/memory/${row[i].id}'),
                            ),
                          )
                        : const SizedBox(), // Empty cell for last row padding
                  ),
              ],
            ),
          ),
        );
      }
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, i) => flatWidgets[i],
        childCount: flatWidgets.length,
      ),
    );
  }

  Widget _buildLoadingSkeleton(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.all(2),
      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (_, i) => Shimmer.fromColors(
            baseColor: context.colors.shimmerBase,
            highlightColor: context.colors.shimmerHighlight,
            child: Container(
              margin: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                color: context.colors.surfaceVariant,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          childCount: 15,
        ),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 0,
          crossAxisSpacing: 0,
          childAspectRatio: 1,
        ),
      ),
    );
  }

  List<_SectionGroup> _groupMemories(List<MemoryModel> memories) {
    final result = <_SectionGroup>[];
    String? lastHeader;
    _SectionGroup? currentGroup;

    for (final memory in memories) {
      final header = _dateHeader(memory.timestamp);
      if (header != lastHeader) {
        currentGroup = _SectionGroup(header: header, memories: []);
        result.add(currentGroup);
        lastHeader = header;
      }
      currentGroup!.memories.add(memory);
    }

    return result;
  }

  String _dateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = today.difference(d).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff <= 7) return 'Last Week';
    return DateFormat('MMMM yyyy').format(date);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Data classes
// ─────────────────────────────────────────────────────────────────────────────

class _SectionGroup {
  final String header;
  final List<MemoryModel> memories;
  _SectionGroup({required this.header, required this.memories});
}

// ─────────────────────────────────────────────────────────────────────────────
// Section header — premium with gradient accent bar
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String label;
  final int sectionIndex;

  const _SectionHeader(
      {required this.label, required this.sectionIndex});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 10),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [context.colors.accent, context.colors.uploadActive],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: SelfexTextStyles.dateHeader(context)
                .copyWith(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    )
        .animate(delay: (sectionIndex * 30).ms)
        .fadeIn(duration: 300.ms)
        .slideX(begin: -0.04, end: 0, duration: 300.ms, curve: Curves.easeOut);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// App bar button
// ─────────────────────────────────────────────────────────────────────────────

class _AppBarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _AppBarButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.colors.surface,
        ),
        child: Icon(icon, size: 18, color: context.colors.textSecondary),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Album Tab Bar
// ─────────────────────────────────────────────────────────────────────────────

class _AlbumTabBar extends ConsumerStatefulWidget {
  @override
  ConsumerState<_AlbumTabBar> createState() => _AlbumTabBarState();
}

class _AlbumTabBarState extends ConsumerState<_AlbumTabBar> {
  Future<void> _createAlbum() async {
    final name = await _showInputDialog('Create Album', 'Album Name');
    if (name == null || name.trim().isEmpty) return;
    
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;

    try {
      await Supabase.instance.client.from('albums').insert({'uid': uid, 'name': name.trim()});
      ref.invalidate(albumListProvider);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _renameAlbum(String oldName) async {
    final newName = await _showInputDialog('Rename Album', 'New Name', initialText: oldName);
    if (newName == null || newName.trim().isEmpty || newName == oldName) return;
    
    try {
      await Supabase.instance.client.rpc('rename_album', params: {'p_old_name': oldName, 'p_new_name': newName.trim()});
      ref.invalidate(albumListProvider);
      ref.invalidate(timelineProvider);
      if (ref.read(selectedAlbumProvider) == oldName) {
        ref.read(selectedAlbumProvider.notifier).state = newName.trim();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteAlbum(String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.colors.surface,
        title: Text('Delete Album?', style: TextStyle(color: context.colors.textPrimary)),
        content: Text('Are you sure? All memories in this album will be deleted.', style: TextStyle(color: context.colors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel', style: TextStyle(color: context.colors.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Delete', style: TextStyle(color: context.colors.error))),
        ],
      ),
    );
    if (confirm != true) return;
    
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid != null) {
        final memories = await Supabase.instance.client.from('memories').select('id').eq('album', name);
        final bucket = Supabase.instance.client.storage.from('vault');
        for (final mem in memories) {
          try {
            final memoryId = mem['id'].toString();
            final folderPath = 'users/$uid/chunks/$memoryId';
            final list = await bucket.list(path: folderPath);
            if (list.isNotEmpty) {
              final filesToRemove = list.map((x) => '$folderPath/${x.name}').toList();
              await bucket.remove(filesToRemove);
            }
          } catch (_) {}
        }
      }

      await Supabase.instance.client.rpc('delete_album_and_memories', params: {'p_album_name': name});
      ref.invalidate(albumListProvider);
      ref.invalidate(timelineProvider);
      if (ref.read(selectedAlbumProvider) == name) {
        ref.read(selectedAlbumProvider.notifier).state = kDefaultAlbum;
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<String?> _showInputDialog(String title, String hint, {String? initialText}) {
    final controller = TextEditingController(text: initialText);
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.colors.surface,
        title: Text(title, style: TextStyle(color: context.colors.textPrimary)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: context.colors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: context.colors.textHint),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: context.colors.divider)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: context.colors.accent)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: context.colors.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(context, controller.text), child: Text('Save', style: TextStyle(color: context.colors.accent))),
        ],
      ),
    );
  }

  void _showAlbumOptions(String albumName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.colors.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.edit, color: context.colors.textPrimary),
              title: Text('Rename', style: TextStyle(color: context.colors.textPrimary)),
              onTap: () {
                Navigator.pop(context);
                _renameAlbum(albumName);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete, color: context.colors.error),
              title: Text('Delete', style: TextStyle(color: context.colors.error)),
              onTap: () {
                Navigator.pop(context);
                _deleteAlbum(albumName);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final albumsAsync = ref.watch(albumListProvider);
    final selectedAlbum = ref.watch(selectedAlbumProvider);

    return SizedBox(
      height: 48,
      child: albumsAsync.when(
        data: (albums) {
          return ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: albums.length + 1, // +1 for the add button
            itemBuilder: (context, index) {
              if (index == albums.length) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Icon(Icons.add, size: 18, color: context.colors.textPrimary),
                    onPressed: _createAlbum,
                    backgroundColor: context.colors.surfaceVariant,
                    side: BorderSide.none,
                  ),
                );
              }

              final album = albums[index];
              final isSelected = album == selectedAlbum;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onLongPress: album == kDefaultAlbum ? null : () => _showAlbumOptions(album),
                  child: FilterChip(
                    label: Text(album),
                    selected: isSelected,
                    onSelected: (_) => ref.read(selectedAlbumProvider.notifier).state = album,
                    selectedColor: context.colors.accent.withValues(alpha: 0.2),
                    backgroundColor: context.colors.surfaceVariant,
                    labelStyle: TextStyle(
                      color: isSelected ? context.colors.accent : context.colors.textPrimary,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                    side: isSelected ? BorderSide(color: context.colors.accent) : BorderSide.none,
                  ),
                ),
              );
            },
          );
        },
        loading: () => const SizedBox(),
        error: (_, __) => const SizedBox(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [context.colors.accent, context.colors.uploadActive],
            ).createShader(bounds),
            child: const Icon(Icons.cloud_outlined,
                size: 72, color: Colors.white),
          ),
          const SizedBox(height: 20),
          Text(
            'No memories yet.',
            style: SelfexTextStyles.body(context).copyWith(
              color: context.colors.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Swipe down to open the camera.',
            style: SelfexTextStyles.caption(context),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms)
        .scale(
            begin: const Offset(0.94, 0.94),
            end: const Offset(1, 1),
            duration: 600.ms);
  }
}
