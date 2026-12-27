import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/formats.dart';
import '../../models/entry.dart';
import '../../models/entry_logic.dart';
import '../../providers.dart';
import '../widgets/common.dart';
import 'sheets.dart';

/// Saves an entry for the current user and shows a message if it fails.
Future<bool> saveEntry(BuildContext context, WidgetRef ref, Entry e) async {
  final uid = ref.read(uidProvider);
  if (uid == null) return false;
  try {
    await ref.read(repoProvider).saveEntry(uid, e);
    return true;
  } catch (_) {
    if (context.mounted) showMessage(context, 'Could not save. Check your connection and try again.');
    return false;
  }
}

/// Saves [after]. If the change just finished a title that has no rating yet,
/// the "How was it?" sheet opens (Skip closes it; rating stays optional).
Future<void> applyChange(BuildContext context, WidgetRef ref, Entry before, Entry after) async {
  final ok = await saveEntry(context, ref, after);
  if (!ok || !context.mounted) return;
  final justFinished = before.status != EntryStatus.finished && after.status == EntryStatus.finished;
  if (justFinished && after.rating == 0) {
    final r = await showRateSheet(context, after);
    if (r != null && context.mounted) {
      await saveEntry(
        context,
        ref,
        withRating(after, r.rating, DateTime.now(), review: r.review, reviewPrivate: r.isPrivate),
      );
    }
  }
}
