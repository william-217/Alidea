import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/dates.dart';
import '../../core/formats.dart';
import '../../core/theme.dart';
import '../../models/catalog_item.dart';
import '../../models/entry.dart';
import '../../models/entry_logic.dart';
import '../../providers.dart';
import '../widgets/common.dart';
import 'actions.dart';
import 'sheets.dart';

/// One screen for a title in all its states: not in the library, planned,
/// in progress, finished and dropped. Open it with an [entryId] (Library, Collections)
/// or with a catalog [item] (Discover).
class DetailScreen extends ConsumerWidget {
  const DetailScreen({super.key, this.entryId, this.item}) : assert(entryId != null || item != null);
  final String? entryId;
  final CatalogItem? item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = entryId ?? item!.key;
    final entry = ref.watch(entryByIdProvider(id));
    final catalog = (entry == null && item != null)
        ? (ref.watch(catalogDetailsProvider(item!)).valueOrNull ?? item!)
        : null;

    if (entry == null && catalog == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(icon: Icons.search_off, title: 'This title is no longer in your library.'),
      );
    }

    final format = entry?.format ?? catalog!.format;
    final description = entry?.description ?? catalog?.description;
    final communityRating = entry?.communityRating ?? catalog?.communityRating;
    final communityCount = entry?.communityCount ?? catalog?.communityCount;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (entry != null)
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'list') {
                  await editCollections(context, entry);
                } else if (v == 'review') {
                  await _review(context, ref, entry);
                } else if (v == 'remove') {
                  await _remove(context, ref, entry);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'list', child: Text('Add to collection')),
                PopupMenuItem(value: 'review', child: Text('Write or edit review')),
                PopupMenuItem(value: 'remove', child: Text('Remove from library')),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 112,
                height: 168,
                child: CoverImage(url: entry?.coverUrl ?? catalog!.coverUrl, format: format, radius: 10),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry?.title ?? catalog!.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(entry?.subtitle ?? catalog!.subtitle, style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 13)),
                    const SizedBox(height: 10),
                    if (entry != null) StatusPill(entry.status.label),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (entry == null) _NotInLibrary(item: catalog!) else _InLibrary(entry: entry),
          if (description != null && description.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            _ExpandText(description.trim()),
          ],
          if (communityRating != null) ...[
            const SizedBox(height: 16),
            const Text('Others', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              'Average rating ${communityRating.toStringAsFixed(1)}${communityCount != null ? ' · $communityCount ratings' : ''}',
              style: TextStyle(color: context.cs.onSurfaceVariant, fontSize: 13),
            ),
          ],
          if (entry != null) ...[
            const SizedBox(height: 24),
            Center(
              child: TextButton(
                onPressed: () => _remove(context, ref, entry),
                child: Text('Remove from library', style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Future<void> _review(BuildContext context, WidgetRef ref, Entry e) async {
    final r = await showRateSheet(context, e, expanded: true);
    if (r == null || !context.mounted) return;
    await saveEntry(context, ref, withRating(e, r.rating, DateTime.now(), review: r.review, reviewPrivate: r.isPrivate));
  }

  static Future<void> _remove(BuildContext context, WidgetRef ref, Entry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove from library?'),
        content: Text('"${e.title}" will be removed, together with your progress, rating and review.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    try {
      await ref.read(repoProvider).deleteEntry(uid, e.id);
      if (context.mounted) Navigator.pop(context);
    } catch (_) {
      if (context.mounted) showMessage(context, 'Could not remove it. Try again.');
    }
  }
}

class _ExpandText extends StatefulWidget {
  const _ExpandText(this.text);
  final String text;
  @override
  State<_ExpandText> createState() => _ExpandTextState();
}

class _ExpandTextState extends State<_ExpandText> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.text, maxLines: _open ? null : 4, overflow: _open ? TextOverflow.visible : TextOverflow.ellipsis),
        if (widget.text.length > 180)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: () => setState(() => _open = !_open), child: Text(_open ? 'Less' : 'More')),
          ),
      ],
    );
  }
}

/// Title found in Discover: Add to library, or straight to Plan to start.
class _NotInLibrary extends ConsumerWidget {
  const _NotInLibrary({required this.item});
  final CatalogItem item;

  Future<void> _save(BuildContext context, WidgetRef ref, EntryStatus status, {int progress = 0, int rating = 0}) async {
    final profile = ref.read(profileProvider).valueOrNull;
    final e = item.toEntry(
      status: status,
      progress: progress,
      rating: rating,
      reviewPrivate: profile?.privateReviewsDefault ?? true,
    );
    final ok = await saveEntry(context, ref, e);
    if (ok && context.mounted) showMessage(context, 'Added to your library.', success: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () async {
            final r = await showAddSheet(context, item);
            if (r != null && context.mounted) await _save(context, ref, r.status, progress: r.progress, rating: r.rating);
          },
          child: const Text('Add to library'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => _save(context, ref, EntryStatus.planned), child: const Text('Add to Plan to start')),
      ],
    );
  }
}

class _InLibrary extends ConsumerWidget {
  const _InLibrary({required this.entry});
  final Entry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = entry;
    const now = DateTime.now;
    final isFilm = e.format == MediaFormat.film;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (e.hasProgress && e.status != EntryStatus.planned)
          _ProgressCard(entry: e)
        else if (e.status == EntryStatus.planned)
          FilledButton(
            onPressed: () => applyChange(
              context,
              ref,
              e,
              isFilm ? markFinished(e, now()) : withStatus(e, EntryStatus.inProgress, now()),
            ),
            child: Text(isFilm ? 'Mark as watched' : 'Start'),
          )
        else if (e.status == EntryStatus.dropped)
          FilledButton(onPressed: () => applyChange(context, ref, e, withStatus(e, EntryStatus.inProgress, now())), child: const Text('Resume')),
        const SizedBox(height: 12),

        // Rating: tappable at every status (usability test U1).
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your rating', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              StarRating(value: e.rating, onChanged: (r) => saveEntry(context, ref, withRating(e, r, now()))),
              const SizedBox(height: 4),
              Text(
                e.rating > 0
                    ? '${ratingLabels[e.rating - 1]}${e.finishedAt != null ? ' · Finished on ${formatDate(e.finishedAt!)}' : ''}'
                    : 'Tap a star to rate. You can rate at any time.',
                style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant),
              ),
              if (e.review.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.cs.primaryContainer.withAlpha(90),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(e.review),
                ),
                const SizedBox(height: 4),
                Text(e.reviewPrivate ? 'Private' : 'Visible to others', style: TextStyle(fontSize: 11, color: context.cs.onSurfaceVariant)),
              ],
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => DetailScreen._review(context, ref, e),
                child: Text(e.review.isEmpty ? 'Write a review' : 'Edit review'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final s in EntryStatus.values)
              ChoiceChip(
                label: Text(s.label),
                selected: e.status == s,
                onSelected: (_) => applyChange(context, ref, e, withStatus(e, s, now())),
              ),
          ],
        ),
      ],
    );
  }
}

class _ProgressCard extends ConsumerWidget {
  const _ProgressCard({required this.entry});
  final Entry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = entry;
    final active = e.status == EntryStatus.inProgress;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('Your progress', style: TextStyle(fontWeight: FontWeight.w700))),
            if (e.status != EntryStatus.finished)
              TextButton(
                onPressed: () async {
                  final r = await showProgressSheet(context, e);
                  if (r == null || !context.mounted) return;
                  final now = DateTime.now();
                  final next = r.finish ? markFinished(withProgress(e, r.value, now), now) : withProgress(e, r.value, now);
                  await applyChange(context, ref, e, next);
                },
                child: const Text('Edit progress'),
              ),
          ]),
          Text(e.progressSentence, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (e.fraction != null)
            ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: e.fraction, minHeight: 8)),
          if (active) ...[
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => applyChange(context, ref, e, increment(e, DateTime.now())),
                  child: Text(e.format.quickLabel),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => applyChange(context, ref, e, markFinished(e, DateTime.now())),
                  child: const Text('Mark as finished'),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}
