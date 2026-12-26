import '../core/formats.dart';
import 'entry.dart';

/// Pure functions that change an [Entry]. No Firebase here, so they can be tested.

/// Sets the progress. Moves the title to In progress, or to Finished when the
/// total is reached (and back to In progress if the value goes down again).
Entry withProgress(Entry e, int value, DateTime now) {
  final t = e.total;
  var p = value < 0 ? 0 : value;
  if (t != null && p > t) p = t;

  if (t != null && t > 0 && p >= t) {
    return e.copyWith(
      progress: p,
      status: EntryStatus.finished,
      startedAt: e.startedAt ?? now,
      finishedAt: e.finishedAt ?? now,
      updatedAt: now,
    );
  }

  var status = e.status;
  var clearFinished = false;
  if (status == EntryStatus.finished) {
    status = EntryStatus.inProgress;
    clearFinished = true;
  } else if (p > 0 && (status == EntryStatus.planned || status == EntryStatus.dropped)) {
    status = EntryStatus.inProgress;
  }
  return e.copyWith(
    progress: p,
    status: status,
    startedAt: p > 0 ? (e.startedAt ?? now) : e.startedAt,
    clearFinishedAt: clearFinished,
    updatedAt: now,
  );
}

/// The quick "+1" (or +10 pages) button.
Entry increment(Entry e, DateTime now) => withProgress(e, e.progress + e.format.quickStep, now);

Entry markFinished(Entry e, DateTime now) {
  final t = e.total;
  return e.copyWith(
    status: EntryStatus.finished,
    progress: t ?? e.progress,
    startedAt: e.startedAt ?? now,
    finishedAt: now,
    updatedAt: now,
  );
}

Entry withStatus(Entry e, EntryStatus s, DateTime now) {
  switch (s) {
    case EntryStatus.planned:
      return e.copyWith(
        status: s,
        order: now.millisecondsSinceEpoch,
        clearFinishedAt: true,
        updatedAt: now,
      );
    case EntryStatus.inProgress:
      return e.copyWith(
        status: s,
        startedAt: e.startedAt ?? now,
        clearFinishedAt: true,
        updatedAt: now,
      );
    case EntryStatus.finished:
      return markFinished(e, now);
    case EntryStatus.dropped:
      return e.copyWith(status: s, clearFinishedAt: true, updatedAt: now);
  }
}

/// Rating works at any status (usability test, problem U1).
Entry withRating(Entry e, int rating, DateTime now, {String? review, bool? reviewPrivate}) {
  final r = rating.clamp(0, 5).toInt();
  return e.copyWith(
    rating: r,
    review: review,
    reviewPrivate: reviewPrivate,
    updatedAt: now,
  );
}
