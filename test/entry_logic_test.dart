import 'package:euvi_tracker/core/formats.dart';
import 'package:euvi_tracker/models/entry.dart';
import 'package:euvi_tracker/models/entry_logic.dart';
import 'package:flutter_test/flutter_test.dart';

Entry make({
  MediaFormat format = MediaFormat.series,
  EntryStatus status = EntryStatus.planned,
  int progress = 0,
  int? total = 10,
}) {
  final t = DateTime(2026, 12, 1);
  return Entry(
    id: 'x',
    source: 'test',
    externalId: '1',
    format: format,
    title: 'Test',
    status: status,
    progress: progress,
    total: total,
    addedAt: t,
    updatedAt: t,
  );
}

void main() {
  final now = DateTime(2026, 12, 15, 10);

  test('first progress moves a planned title to in progress', () {
    final e = withProgress(make(), 1, now);
    expect(e.status, EntryStatus.inProgress);
    expect(e.startedAt, now);
    expect(e.finishedAt, isNull);
  });

  test('reaching the total finishes it', () {
    final e = withProgress(make(status: EntryStatus.inProgress, progress: 9), 10, now);
    expect(e.status, EntryStatus.finished);
    expect(e.finishedAt, now);
  });

  test('progress never goes above the total or below zero', () {
    expect(withProgress(make(), 99, now).progress, 10);
    expect(withProgress(make(progress: 3, status: EntryStatus.inProgress), -4, now).progress, 0);
  });

  test('lowering the progress of a finished title reopens it', () {
    final done = withProgress(make(status: EntryStatus.inProgress, progress: 9), 10, now);
    final back = withProgress(done, 8, now);
    expect(back.status, EntryStatus.inProgress);
    expect(back.finishedAt, isNull);
  });

  test('+1 adds one episode, +10 for books', () {
    expect(increment(make(), now).progress, 1);
    expect(increment(make(format: MediaFormat.book, total: 300), now).progress, 10);
  });

  test('games with unknown total never finish by themselves', () {
    final e = withProgress(make(format: MediaFormat.game, total: null), 40, now);
    expect(e.status, EntryStatus.inProgress);
    expect(markFinished(e, now).status, EntryStatus.finished);
    expect(markFinished(e, now).progress, 40);
  });

  test('mark as finished fills the progress with the total', () {
    final e = markFinished(make(status: EntryStatus.inProgress, progress: 4), now);
    expect(e.status, EntryStatus.finished);
    expect(e.progress, 10);
    expect(e.finishedAt, now);
  });

  test('rating works at any status (U1)', () {
    for (final s in EntryStatus.values) {
      final e = withRating(make(status: s), 4, now);
      expect(e.rating, 4);
      expect(e.status, s);
    }
  });

  test('rating is limited to 0..5', () {
    expect(withRating(make(), 9, now).rating, 5);
    expect(withRating(make(), -2, now).rating, 0);
  });

  test('setting a review does not change the rating', () {
    final e = withRating(withRating(make(), 3, now), 3, now, review: 'Nice', reviewPrivate: false);
    expect(e.review, 'Nice');
    expect(e.reviewPrivate, isFalse);
    expect(e.rating, 3);
  });

  test('back to planned clears the finish date', () {
    final done = markFinished(make(), now);
    expect(withStatus(done, EntryStatus.planned, now).finishedAt, isNull);
  });
}
