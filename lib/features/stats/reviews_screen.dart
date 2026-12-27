import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/entry.dart';
import '../../providers.dart';
import '../detail/detail_screen.dart';
import '../widgets/common.dart';

/// Every title the user rated or reviewed, newest first.
class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(entriesProvider).valueOrNull ?? const <Entry>[];
    final list = all.where((e) => e.rating > 0 || e.review.isNotEmpty).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return Scaffold(
      appBar: AppBar(title: const Text('Your reviews')),
      body: list.isEmpty
          ? const EmptyState(icon: Icons.rate_review_outlined, title: 'No reviews yet', message: 'Rate a title and it will show up here.')
          : ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final e = list[i];
                return ListTile(
                  leading: SizedBox(width: 40, height: 58, child: CoverImage(url: e.coverUrl, format: e.format, radius: 6)),
                  title: Text(e.title),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (e.rating > 0) StarRating(value: e.rating, size: 16),
                      if (e.review.isNotEmpty) Text(e.review, maxLines: 2, overflow: TextOverflow.ellipsis),
                      if (e.review.isNotEmpty) Text(e.reviewPrivate ? 'Private' : 'Visible to others', style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                  onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(entryId: e.id))),
                );
              },
            ),
    );
  }
}
