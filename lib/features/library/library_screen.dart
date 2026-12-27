import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formats.dart';
import '../../models/entry_logic.dart';
import '../../providers.dart';
import '../detail/actions.dart';
import '../detail/detail_screen.dart';
import '../stats/reviews_screen.dart';
import '../widgets/common.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _controller = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _closeSearch() {
    _controller.clear();
    ref.read(librarySearchProvider.notifier).state = '';
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(entriesProvider);
    final list = ref.watch(libraryListProvider);
    final format = ref.watch(libraryFormatProvider);
    final status = ref.watch(libraryStatusProvider);
    final query = ref.watch(librarySearchProvider).trim();
    final total = entriesAsync.valueOrNull?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _controller,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Search your library', border: InputBorder.none),
                onChanged: (v) => ref.read(librarySearchProvider.notifier).state = v,
              )
            : const Text('Library', style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          if (_searching)
            IconButton(icon: const Icon(Icons.close), tooltip: 'Close search', onPressed: _closeSearch)
          else ...[
            IconButton(icon: const Icon(Icons.search), tooltip: 'Search your library', onPressed: () => setState(() => _searching = true)),
            IconButton(
              icon: Badge(isLabelVisible: status != null, smallSize: 8, child: const Icon(Icons.filter_list)),
              tooltip: 'Filter and sort',
              onPressed: () => _filterSheet(context),
            ),
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (v) {
                if (v == 'sort') _filterSheet(context);
                if (v == 'reviews') Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ReviewsScreen()));
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'sort', child: Text('Sort')),
                PopupMenuItem(value: 'reviews', child: Text('Your reviews')),
              ],
            ),
          ],
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: FormatUnderlineTabs(selected: format, onChanged: (f) => ref.read(libraryFormatProvider.notifier).state = f),
        ),
      ),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => EmptyState(
          icon: Icons.cloud_off,
          title: 'Could not load your library',
          message: 'Check your connection.',
          action: FilledButton(onPressed: () => ref.invalidate(entriesProvider), child: const Text('Try again')),
        ),
        data: (_) {
          if (total == 0) {
            return EmptyState(
              icon: Icons.collections_bookmark_outlined,
              title: 'Your library is empty',
              message: 'Find books, comics, films, series, animation and games, and add them here.',
              action: FilledButton(onPressed: () => ref.read(homeTabProvider.notifier).state = 3, child: const Text('Browse Discover')),
            );
          }
          return Column(
            children: [
              if (status != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: InputChip(
                      label: Text(status.label),
                      onDeleted: () => ref.read(libraryStatusProvider.notifier).state = null,
                      deleteButtonTooltipMessage: 'Remove filter',
                    ),
                  ),
                ),
              Expanded(
                child: list.isEmpty
                    ? _NoResults(query: query)
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.68,
                        ),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final e = list[i];
                          return CoverCard(
                            entry: e,
                            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(entryId: e.id))),
                            // Working "+1" (usability test U5).
                            onPlus: () => applyChange(context, ref, e, increment(e, DateTime.now())),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _filterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final status = ref.watch(libraryStatusProvider);
          final sort = ref.watch(librarySortProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Show', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    ChoiceChip(label: const Text('All'), selected: status == null, onSelected: (_) => ref.read(libraryStatusProvider.notifier).state = null),
                    for (final s in EntryStatus.values)
                      ChoiceChip(label: Text(s.label), selected: status == s, onSelected: (_) => ref.read(libraryStatusProvider.notifier).state = s),
                  ]),
                  const SizedBox(height: 16),
                  const Text('Sort by', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final s in LibrarySort.values)
                      ChoiceChip(label: Text(s.label), selected: sort == s, onSelected: (_) => ref.read(librarySortProvider.notifier).state = s),
                  ]),
                  const SizedBox(height: 16),
                  SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done'))),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Nothing matches. If the user was searching, offer to look in all titles (U2).
class _NoResults extends ConsumerWidget {
  const _NoResults({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (query.isEmpty) {
      return const EmptyState(icon: Icons.filter_alt_off, title: 'Nothing here yet', message: 'No titles match these filters.');
    }
    return EmptyState(
      icon: Icons.search_off,
      title: 'No "$query" in your library',
      message: 'Not in your library?',
      action: FilledButton.icon(
        icon: const Icon(Icons.travel_explore),
        label: const Text('Search all titles'),
        onPressed: () {
          ref.read(discoverQueryProvider.notifier).state = query;
          ref.read(homeTabProvider.notifier).state = 3;
        },
      ),
    );
  }
}
