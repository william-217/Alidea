import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../models/entry.dart';
import '../../models/misc.dart';
import '../../providers.dart';
import '../detail/detail_screen.dart';
import '../widgets/common.dart';
import 'collections_screen.dart';

/// One of the user's own lists. Drag the handle to reorder, swipe the menu to remove a title.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key, required this.collectionId});
  final String collectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(entriesProvider).valueOrNull ?? const <Entry>[];
    final lists = ref.watch(collectionsProvider).valueOrNull ?? const <Collection>[];
    final uid = ref.watch(uidProvider);
    final repo = ref.read(repoProvider);

    final Collection? list = lists.where((c) => c.id == collectionId).firstOrNull;
    if (list == null) {
      return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.folder_off_outlined, title: 'This collection was deleted.'));
    }

    final byId = {for (final e in entries) e.id: e};
    final items = [for (final id in list.entryIds) if (byId[id] != null) byId[id]!];

    Future<void> save(List<String> ids) async {
      if (uid == null) return;
      try {
        await repo.setCollectionEntries(uid, list.id, ids);
      } catch (_) {
        if (context.mounted) showMessage(context, 'Could not update the collection.');
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(list.name),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (uid == null) return;
              if (v == 'rename') {
                final name = await askName(context, title: 'Rename collection', initial: list.name);
                if (name != null) await repo.renameCollection(uid, list.id, name);
              } else if (v == 'delete') {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete collection?'),
                    content: const Text('The titles stay in your library.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                    ],
                  ),
                );
                if (ok == true) {
                  await repo.deleteCollection(uid, list.id);
                  if (context.mounted) Navigator.pop(context);
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: Text('Rename')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: items.isEmpty
          ? const EmptyState(icon: Icons.folder_open, title: 'Nothing here yet', message: 'Open a title and choose "Add to collection" in the menu.')
          : ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              buildDefaultDragHandles: false,
              itemCount: items.length,
              onReorder: (oldIndex, newIndex) {
                if (newIndex > oldIndex) newIndex -= 1;
                final ids = [for (final e in items) e.id];
                ids.insert(newIndex, ids.removeAt(oldIndex));
                save(ids);
              },
              itemBuilder: (context, i) {
                final e = items[i];
                return Padding(
                  key: ValueKey(e.id),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                    onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(entryId: e.id))),
                    child: Row(children: [
                      SizedBox(width: 40, height: 56, child: CoverImage(url: e.coverUrl, format: e.format, radius: 6)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(e.subtitle, style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
                        ]),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        tooltip: 'Remove from collection',
                        onPressed: () => save([for (final x in items) if (x.id != e.id) x.id]),
                      ),
                      ReorderableDragStartListener(
                        index: i,
                        child: Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_indicator, color: context.cs.onSurfaceVariant)),
                      ),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}
