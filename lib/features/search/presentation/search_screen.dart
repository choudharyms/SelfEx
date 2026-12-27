// search_screen.dart — Search by date, location, and tags
// REQUIREMENTS.md §3.4: Search (SRC-01 through SRC-06)
// PRD.md §5.5: Searching memories

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../timeline/presentation/providers/timeline_provider.dart';
import '../../timeline/presentation/widgets/memory_card.dart';

/// Current search query state
final _searchQueryProvider = StateProvider<SearchQuery>((ref) => const SearchQuery());

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _textController = TextEditingController();
    
  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _updateQuery({
    String? textSearch,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final current = ref.read(_searchQueryProvider);
    ref.read(_searchQueryProvider.notifier).state = SearchQuery(
      textSearch: textSearch ?? current.textSearch,
      startDate: startDate ?? current.startDate,
      endDate: endDate ?? current.endDate,
    );
  }

  void _clearQuery() {
    _textController.clear();
    ref.read(_searchQueryProvider.notifier).state = const SearchQuery();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(_searchQueryProvider);
    final resultsAsync = ref.watch(searchProvider(query));

    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Search header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('btn_search_back'),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: context.colors.textSecondary,
                    onPressed: () => context.pop(),
                  ),
                  Expanded(
                    child: _SearchBar(
                      controller: _textController,
                      onChanged: (v) => _updateQuery(textSearch: v),
                      onClear: _clearQuery,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 250.ms),

            // Filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'Date Range',
                    icon: Icons.calendar_today_outlined,
                    isActive: query.startDate != null,
                    onTap: () => _showDateRangePicker(context),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Location',
                    icon: Icons.location_on_outlined,
                    isActive: false, // Filter by location is handled by text search
                    onTap: () => _showLocationFilter(context),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'Tags',
                    icon: Icons.tag_rounded,
                    isActive: false, // Tag filter is now handled by general search bar
                    onTap: () {/* Tag picker — post-MVP: tag browser */},
                  ),
                  if (query.startDate != null ||
                      (query.textSearch?.isNotEmpty ?? false)) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      key: const Key('btn_clear_filters'),
                      onTap: _clearQuery,
                      child: Text(
                        'Clear',
                        style: SelfexTextStyles.caption(context).copyWith(
                          color: context.colors.accent,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ).animate().fadeIn(delay: 100.ms, duration: 250.ms),

            // Date range label
            if (query.startDate != null || query.endDate != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${query.startDate != null ? DateFormat('d MMM yyyy').format(query.startDate!) : '?'}'
                    ' → ${query.endDate != null ? DateFormat('d MMM yyyy').format(query.endDate!) : 'now'}',
                    style: SelfexTextStyles.caption(context).copyWith(
                      color: context.colors.accent,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // Results
            Expanded(
              child: resultsAsync.when(
                data: (memories) {
                  if (memories.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off_rounded,
                              size: 48, color: context.colors.textHint),
                          const SizedBox(height: 12),
                          Text(
                            'No results found.',
                            style: SelfexTextStyles.body(context).copyWith(
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: memories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 4),
                    itemBuilder: (_, i) => MemoryCard(
                      memory: memories[i],
                      onTap: () => context.push('/memory/${memories[i].id}'),
                    ),
                  );
                },
                loading: () => Center(
                  child: CircularProgressIndicator(
                    color: context.colors.accent,
                    strokeWidth: 2,
                  ),
                ),
                error: (e, _) => Center(
                  child: Text('Search error: $e',
                      style: SelfexTextStyles.body(context).copyWith(
                          color: context.colors.textSecondary)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDateRangePicker(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: context.colors.accent,
              onPrimary: Colors.white,
              surface: context.colors.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
      });
      _updateQuery(startDate: picked.start, endDate: picked.end);
    }
  }

  void _showLocationFilter(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.colors.surface,
        title: Text('Filter by location',
            style: SelfexTextStyles.body(context)),
        content: TextField(
          key: const Key('field_location_filter'),
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'e.g. Bengaluru, Goa',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('btn_apply_location'),
            onPressed: () {
              _updateQuery(textSearch: controller.text);
              _textController.text = controller.text;
              Navigator.pop(context);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.divider),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(Icons.search_rounded, size: 18, color: context.colors.textHint),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: const Key('field_search'),
              controller: controller,
              onChanged: onChanged,
              style: SelfexTextStyles.body(context),
              decoration: InputDecoration(
                hintText: 'Search by location, tag...',
                hintStyle: SelfexTextStyles.body(context).copyWith(
                  color: context.colors.textHint,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: onClear,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.close_rounded, size: 16, color: context.colors.textHint),
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? context.colors.accent.withValues(alpha: 0.15)
              : context.colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? context.colors.accent : context.colors.divider,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: isActive ? context.colors.accent : context.colors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: SelfexTextStyles.caption(context).copyWith(
                color: isActive ? context.colors.accent : context.colors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
