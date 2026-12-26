import 'package:euvi_tracker/core/formats.dart';
import 'package:euvi_tracker/features/stats/stats_calc.dart';
import 'package:euvi_tracker/models/entry.dart';
import 'package:flutter_test/flutter_test.dart';

Entry done(String id, DateTime when, {MediaFormat format = MediaFormat.film, int rating = 0, double hours = 2}) {
  return Entry(
    id: id,
    source: 't',
    externalId: id,
    format: format,
    title: id,
    status: EntryStatus.finished,
    rating: rating,
    hours: hours,
    addedAt: when,
    updatedAt: when,
    finishedAt: when,
  );
}

void main() {
  final entries = [
    done('a', DateTime(2026, 12, 2), rating: 5),
    done('b', DateTime(2026, 12, 9), rating: 3, format: MediaFormat.series, hours: 10),
    done('c', DateTime(2026, 12, 10), rating: 4, format: MediaFormat.series, hours: 6),
    done('d', DateTime(2026, 11, 20)),
    done('e', DateTime(2025, 6, 1), rating: 2),
    Entry(
      id: 'p',
      source: 't',
      externalId: 'p',
      format: MediaFormat.book,
      title: 'p',
      status: EntryStatus.inProgress,
      addedAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    ),
  ];

  group('period', () {
    test('labels', () {
      final d = DateTime(2026, 12, 10);
      expect(StatsPeriod.containing(PeriodKind.week, d).label, '7 to 13 Dec 2026');
      expect(StatsPeriod.containing(PeriodKind.month, d).label, 'December 2026');
      expect(StatsPeriod.containing(PeriodKind.threeMonths, d).label, 'Oct to Dec 2026');
      expect(StatsPeriod.containing(PeriodKind.year, d).label, '2026');
    });

    test('weeks start on Monday', () {
      final p = StatsPeriod.containing(PeriodKind.week, DateTime(2026, 12, 13)); // a Sunday
      expect(p.start, DateTime(2026, 12, 7));
    });

    test('shift moves back and forward across years', () {
      final p = StatsPeriod.containing(PeriodKind.month, DateTime(2026, 1, 15)).shift(-1);
      expect(p.label, 'December 2025');
      expect(p.shift(1).label, 'January 2026');
      final q = StatsPeriod.containing(PeriodKind.threeMonths, DateTime(2026, 2, 1)).shift(-1);
      expect(q.label, 'Oct to Dec 2025');
    });

    test('custom range puts the earlier date first', () {
      final p = StatsPeriod.custom(DateTime(2026, 12, 20), DateTime(2026, 12, 10));
      expect(p.start, DateTime(2026, 12, 10));
      expect(p.days, 11);
      expect(p.label, '10 to 20 Dec 2026');
    });
  });

  group('computeStats', () {
    final month = StatsPeriod.containing(PeriodKind.month, DateTime(2026, 12, 15));

    test('counts only finished titles inside the period', () {
      final r = computeStats(entries, month);
      expect(r.count, 3);
      expect(r.hours, 18);
    });

    test('average rating and distribution', () {
      final r = computeStats(entries, month);
      expect(r.ratedCount, 3);
      expect(r.average, 4);
      expect(r.ratingCounts, [0, 0, 1, 1, 1]);
    });

    test('compares with the previous period', () {
      final r = computeStats(entries, month);
      expect(r.previousFinished, 1);
      expect(r.delta, 2);
      expect(deltaText(r), '+2 vs November');
    });

    test('month buckets are 7-day chunks', () {
      final r = computeStats(entries, month);
      expect(r.buckets.map((b) => b.label), ['1–7', '8–14', '15–21', '22–28', '29–31']);
      expect(r.buckets.map((b) => b.count), [1, 2, 0, 0, 0]);
      expect(r.bucketTitle, 'Titles finished per week');
    });

    test('week buckets are the seven days', () {
      final week = StatsPeriod.containing(PeriodKind.week, DateTime(2026, 12, 9));
      final r = computeStats(entries, week);
      expect(r.buckets.length, 7);
      expect(r.buckets[2].count, 1); // Wednesday 9 Dec
      expect(r.buckets[3].count, 1); // Thursday 10 Dec
    });

    test('year buckets are months', () {
      final r = computeStats(entries, StatsPeriod.containing(PeriodKind.year, DateTime(2026, 5, 1)));
      expect(r.buckets.length, 12);
      expect(r.buckets[11].count, 3);
      expect(r.buckets[10].count, 1);
    });

    test('all time buckets are years and start at the earliest title', () {
      final p = StatsPeriod.containing(PeriodKind.all, DateTime(2026, 12, 15), earliest: DateTime(2025, 6, 1));
      final r = computeStats(entries, p);
      expect(r.count, 5);
      expect(r.buckets.map((b) => b.label), ['2025', '2026']);
      expect(r.previousFinished, isNull);
    });

    test('format filter', () {
      final r = computeStats(entries, month, format: MediaFormat.series);
      expect(r.count, 2);
      expect(r.average, 3.5);
    });

    test('average by format marks few ratings', () {
      final r = computeStats(entries, month);
      final film = r.formatAverages.firstWhere((a) => a.format == MediaFormat.film);
      expect(film.average, 5);
      expect(film.lowSample, isTrue);
    });

    test('hours by format add up', () {
      final r = computeStats(entries, month);
      expect(r.hoursByFormat[MediaFormat.series], 16);
      expect(r.hoursByFormat[MediaFormat.film], 2);
    });

    test('empty period', () {
      final r = computeStats(const [], month);
      expect(r.count, 0);
      expect(r.average, isNull);
    });
  });
}
