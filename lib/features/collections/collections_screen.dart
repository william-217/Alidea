import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formats.dart';
import '../../core/theme.dart';
import '../../models/entry.dart';
import '../../models/entry_logic.dart';
import '../../models/misc.dart';
import '../../providers.dart';
import '../detail/actions.dart';
import '../detail/detail_screen.dart';
import '../widgets/common.dart';
import 'collection_screen.dart';

/// "Lists" tab: Plan to start (the default list, drag to reorder) and My lists.
class CollectionsScreen extends ConsumerStatefulWidget {
  const CollectionsScreen({super.key});
  @override
  ConsumerState<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends ConsumerState<CollectionsScreen> {
  int _tab = 0;
  bool _searching = false;
  String _query = '';

  Future<void> _newList() async {
    final name = await askName(context, title: 'New collection');
    final uid = ref.read(uidProvider);
    if (name == null || uid == null) return;
    try {
      await ref.read(repoProvider).createCollection(uid, name);
      if (mounted) setState(() => _tab = 1);
    } catch (_) {
      if (mounted) showMessage(context, 'Could not create the collection.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(entriesProvider).valueOrNull ?? const <Entry>[];
    final lists = ref.watch(collectionsProvider).valueOrNull ?? const <Collection>[];

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: InputDecoration(hintText: _tab == 0 ? 'Search Plan to start' : 'Search my collections', border: InputBorder.none),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              )
            : const Text('Collections', style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search),
            tooltip: _searching ? 'Close search' : 'Search',
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
            }),
          ),
          IconButton(icon: const Icon(Icons.add), tooltip: 'New collection', onPressed: _newList),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('Plan to start')),
                ButtonSegment(value: 1, label: Text('My collections')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? _PlanToStart(entries: entries, query: _query)
                : _MyLists(lists: lists, entries: entries, query: _query, onNew: _newList),
          ),
        ],
      ),
    );
  }
}

class _PlanToStart extends ConsumerWidget {
  const _PlanToStart({required this.entries, required this.query});
  final List<Entry> entries;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planned = entries.where((e) => e.status == EntryStatus.planned).toList()..sort((a, b) => a.order.compareTo(b.order));
    if (planned.isEmpty) {
      return EmptyState(
        icon: Icons.bookmark_border,
        title: 'Nothing planned yet',
        action: FilledButton(
          onPressed: () => ref.read(homeTabProvider.notifier).state = 3,
          child: const Text('Find something to add'),
        ),
      );
    }
    final shown = query.isEmpty ? planned : planned.where((e) => e.title.toLowerCase().contains(query)).toList();
    final canReorder = query.isEmpty;

    Widget row(Entry e, int i) {
      return Padding(
        key: ValueKey(e.id),
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(entryId: e.id))),
          child: Row(
            children: [
              SizedBox(width: 40, height: 56, child: CoverImage(url: e.coverUrl, format: e.format, radius: 6)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Row(children: [
                      Icon(e.format.icon, size: 14, color: context.cs.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${e.format.singular}${e.year != null ? ' · ${e.year}' : ''}',
                          style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ]),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => applyChange(
                  context,
                  ref,
                  e,
                  e.format == MediaFormat.film ? markFinished(e, DateTime.now()) : withStatus(e, EntryStatus.inProgress, DateTime.now()),
                ),
                child: Text(e.format == MediaFormat.film ? 'Watched' : 'Start'),
              ),
              if (canReorder)
                ReorderableDragStartListener(
                  index: i,
                  child: Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_indicator, color: context.cs.onSurfaceVariant)),
                ),
            ],
          ),
        ),
      );
    }

    if (!canReorder) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [for (var i = 0; i < shown.length; i++) row(shown[i], i)],
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      buildDefaultDragHandles: false,
      itemCount: shown.length,
      onReorder: (oldIndex, newIndex) async {
        final uid = ref.read(uidProvider);
        if (uid == null) return;
        if (newIndex > oldIndex) newIndex -= 1;
        final moved = [...shown];
        moved.insert(newIndex, moved.removeAt(oldIndex));
        try {
          await ref.read(repoProvider).saveEntries(uid, [for (var i = 0; i < moved.length; i++) moved[i].copyWith(order: i)]);
        } catch (_) {
          if (context.mounted) showMessage(context, 'Could not save the new order.');
        }
      },
      itemBuilder: (context, i) => row(shown[i], i),
    );
  }
}

class _MyLists extends StatelessWidget {
  const _MyLists({required this.lists, required this.entries, required this.query, required this.onNew});
  final List<Collection> lists;
  final List<Entry> entries;
  final String query;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final shown = query.isEmpty ? lists : lists.where((l) => l.name.toLowerCase().contains(query)).toList();
    final byId = {for (final e in entries) e.id: e};
    return GridView.count(
      crossAxisCount: 2,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.9,
      children: [
        for (final l in shown)
          AppCard(
            padding: const EdgeInsets.all(10),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CollectionScreen(collectionId: l.id))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Mosaic(covers: [for (final id in l.entryIds.take(4)) if (byId[id] != null) byId[id]!])),
                const SizedBox(height: 8),
                Text(l.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${l.entryIds.length} ${l.entryIds.length == 1 ? 'title' : 'titles'}', style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
              ],
            ),
          ),
        if (query.isEmpty) _NewListCard(onTap: onNew),
      ],
    );
  }
}

/// 2x2 grid of covers (grey squares for the missing ones).
class _Mosaic extends StatelessWidget {
  const _Mosaic({required this.covers});
  final List<Entry> covers;
  @override
  Widget build(BuildContext context) => GridView.count(
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: [
          for (var i = 0; i < 4; i++)
            i < covers.length
                ? CoverImage(url: covers[i].coverUrl, format: covers[i].format, radius: 4)
                : Container(decoration: BoxDecoration(color: context.cs.outlineVariant.withAlpha(150), borderRadius: BorderRadius.circular(4))),
        ],
      );
}

class _NewListCard extends StatelessWidget {
  const _NewListCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'New collection',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: CustomPaint(
            painter: _DashedBorder(context.cs.onSurfaceVariant.withAlpha(150)),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.add, color: context.cs.primary, size: 28),
                SizedBox(height: 4),
                Text('New collection', style: TextStyle(color: context.cs.onSurfaceVariant)),
              ]),
            ),
          ),
        ),
      );
}

class _DashedBorder extends CustomPainter {
  _DashedBorder(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorder old) => old.color != color;
}

/// Asks for a name. Returns null if cancelled or empty.
Future<String?> askName(BuildContext context, {required String title, String initial = ''}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Name'),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim().isEmpty ? null : v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim().isEmpty ? null : controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
}
