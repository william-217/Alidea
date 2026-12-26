import '../../core/dates.dart';
import '../../core/formats.dart';
import '../../models/entry.dart';

enum PeriodKind { week, month, threeMonths, year, all, custom }

extension PeriodKindX on PeriodKind {
  String get label => switch (this) {
        PeriodKind.week => 'Week',
        PeriodKind.month => 'Month',
        PeriodKind.threeMonths => '3 months',
        PeriodKind.year => 'Year',
        PeriodKind.all => 'All time',
        PeriodKind.custom => 'Custom',
      };
}

/// A period of time, with an inclusive start and an exclusive end.
class StatsPeriod {
  const StatsPeriod(this.kind, this.start, this.end);
  final PeriodKind kind;
  final DateTime start;
  final DateTime end;

  /// The period of [kind] that contains [anchor].
  factory StatsPeriod.containing(PeriodKind kind, DateTime anchor, {DateTime? earliest}) {
    final d = dayOf(anchor);
    switch (kind) {
      case PeriodKind.week:
        final start = DateTime(d.year, d.month, d.day - (d.weekday - 1));
        return StatsPeriod(kind, start, DateTime(start.year, start.month, start.day + 7));
      case PeriodKind.month:
        return StatsPeriod(kind, DateTime(d.year, d.month), DateTime(d.year, d.month + 1));
      case PeriodKind.threeMonths:
        final first = ((d.month - 1) ~/ 3) * 3 + 1;
        return StatsPeriod(kind, DateTime(d.year, first), DateTime(d.year, first + 3));
      case PeriodKind.year:
        return StatsPeriod(kind, DateTime(d.year), DateTime(d.year + 1));
      case PeriodKind.all:
        final from = earliest == null ? DateTime(d.year) : DateTime(earliest.year);
        return StatsPeriod(kind, from, DateTime(d.year + 1));
      case PeriodKind.custom:
        return StatsPeriod(kind, d, DateTime(d.year, d.month, d.day + 1));
    }
  }

  factory StatsPeriod.custom(DateTime from, DateTime to) {
    final a = dayOf(from);
    final b = dayOf(to);
    final first = a.isBefore(b) ? a : b;
    final last = a.isBefore(b) ? b : a;
    return StatsPeriod(PeriodKind.custom, first, DateTime(last.year, last.month, last.day + 1));
  }

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  /// Number of calendar days. Counted in UTC so a daylight-saving change cannot lose a day.
  int get days => DateTime.utc(end.year, end.month, end.day)
      .difference(DateTime.utc(start.year, start.month, start.day))
      .inDays;

  /// The last day of the period (the end is exclusive).
  DateTime get lastDay => DateTime(end.year, end.month, end.day - 1);

  /// Moves by [steps] periods (negative = back). "All time" and custom do not move.
  StatsPeriod shift(int steps) {
    switch (kind) {
      case PeriodKind.week:
        return StatsPeriod(kind, DateTime(start.year, start.month, start.day + 7 * steps),
            DateTime(end.year, end.month, end.day + 7 * steps));
      case PeriodKind.month:
        return StatsPeriod.containing(kind, DateTime(start.year, start.month + steps));
      case PeriodKind.threeMonths:
        return StatsPeriod.containing(kind, DateTime(start.year, start.month + 3 * steps));
      case PeriodKind.year:
        return StatsPeriod.containing(kind, DateTime(start.year + steps));
      case PeriodKind.all:
      case PeriodKind.custom:
        return this;
    }
  }

  bool get canShift => kind != PeriodKind.all && kind != PeriodKind.custom;

  /// "8 to 14 Dec 2026", "December 2026", "Oct to Dec 2026", "2026".
  String get label {
    final last = lastDay;
    switch (kind) {
      case PeriodKind.week:
        return _range(start, last);
      case PeriodKind.month:
        return '${monthLong[start.month - 1]} ${start.year}';
      case PeriodKind.threeMonths:
        return '${monthShort[start.month - 1]} to ${monthShort[last.month - 1]} ${last.year}';
      case PeriodKind.year:
        return '${start.year}';
      case PeriodKind.all:
        return 'All time';
      case PeriodKind.custom:
        return _range(start, last);
    }
  }

  static String _range(DateTime a, DateTime b) {
    if (dayOf(a) == dayOf(b)) return formatDate(a);
    if (a.year == b.year && a.month == b.month) {
      return '${a.day} to ${b.day} ${monthShort[b.month - 1]} ${b.year}';
    }
    if (a.year == b.year) {
      return '${a.day} ${monthShort[a.month - 1]} to ${b.day} ${monthShort[b.month - 1]} ${b.year}';
    }
    return '${formatDate(a)} to ${formatDate(b)}';
  }

  /// Short name of the previous period for "+3 vs November".
  String get shortLabel {
    switch (kind) {
      case PeriodKind.week:
        return _range(start, lastDay);
      case PeriodKind.month:
        return monthLong[start.month - 1];
      case PeriodKind.threeMonths:
        return label;
      case PeriodKind.year:
        return '${start.year}';
      default:
        return label;
    }
  }
}

class Bucket {
  const Bucket(this.label, this.count);
  final String label;
  final int count;
}

class FormatAverage {
  const FormatAverage(this.format, this.average, this.count);
  final MediaFormat format;
  final double average;
  final int count;

  /// Few ratings: the app draws the bar hatched to show it is not reliable.
  bool get lowSample => count < 3;
}

class StatsResult {
  const StatsResult({
    required this.period,
    required this.finished,
    required this.hours,
    required this.ratedCount,
    required this.average,
    required this.buckets,
    required this.ratingCounts,
    required this.byFormat,
    required this.hoursByFormat,
    required this.formatAverages,
    required this.previousFinished,
    required this.bucketTitle,
  });

  final StatsPeriod period;
  final List<Entry> finished;
  final double hours;
  final int ratedCount;
  final double? average;
  final List<Bucket> buckets;

  /// Index 0 is 1 star, index 4 is 5 stars.
  final List<int> ratingCounts;
  final Map<MediaFormat, int> byFormat;
  final Map<MediaFormat, double> hoursByFormat;
  final List<FormatAverage> formatAverages;
  final int? previousFinished;
  final String bucketTitle;

  int get count => finished.length;
  int? get delta => previousFinished == null ? null : count - previousFinished!;
}

List<Entry> _finishedIn(List<Entry> all, StatsPeriod p, MediaFormat? format) => all.where((e) {
      if (e.status != EntryStatus.finished || e.finishedAt == null) return false;
      if (format != null && e.format != format) return false;
      return p.contains(e.finishedAt!);
    }).toList();

StatsResult computeStats(List<Entry> all, StatsPeriod period, {MediaFormat? format}) {
  final finished = _finishedIn(all, period, format);
  final rated = finished.where((e) => e.rating > 0).toList();
  final average = rated.isEmpty ? null : rated.fold<int>(0, (a, e) => a + e.rating) / rated.length;

  final ratingCounts = List<int>.filled(5, 0);
  for (final e in rated) {
    ratingCounts[e.rating - 1]++;
  }

  final byFormat = <MediaFormat, int>{};
  final hoursByFormat = <MediaFormat, double>{};
  final sums = <MediaFormat, int>{};
  final counts = <MediaFormat, int>{};
  for (final e in finished) {
    byFormat[e.format] = (byFormat[e.format] ?? 0) + 1;
    hoursByFormat[e.format] = (hoursByFormat[e.format] ?? 0) + e.hours;
    if (e.rating > 0) {
      sums[e.format] = (sums[e.format] ?? 0) + e.rating;
      counts[e.format] = (counts[e.format] ?? 0) + 1;
    }
  }
  final formatAverages = [
    for (final f in MediaFormat.values)
      if ((counts[f] ?? 0) > 0) FormatAverage(f, sums[f]! / counts[f]!, counts[f]!),
  ];

  int? previous;
  if (period.canShift) {
    previous = _finishedIn(all, period.shift(-1), format).length;
  }

  final (buckets, title) = _buckets(finished, period);
  return StatsResult(
    period: period,
    finished: finished,
    hours: finished.fold<double>(0, (a, e) => a + e.hours),
    ratedCount: rated.length,
    average: average,
    buckets: buckets,
    ratingCounts: ratingCounts,
    byFormat: byFormat,
    hoursByFormat: hoursByFormat,
    formatAverages: formatAverages,
    previousFinished: previous,
    bucketTitle: title,
  );
}

(List<Bucket>, String) _buckets(List<Entry> finished, StatsPeriod p) {
  DateTime when(Entry e) => e.finishedAt!;

  switch (p.kind) {
    case PeriodKind.week:
      return (_byDay(finished, p.start, 7), 'Titles finished per day');
    case PeriodKind.month:
      // 7-day chunks, e.g. "1–7", "8–14".
      final out = <Bucket>[];
      final daysInMonth = p.days;
      for (var from = 1; from <= daysInMonth; from += 7) {
        final to = (from + 6) > daysInMonth ? daysInMonth : from + 6;
        final n = finished.where((e) => when(e).day >= from && when(e).day <= to).length;
        out.add(Bucket('$from–$to', n));
      }
      return (out, 'Titles finished per week');
    case PeriodKind.threeMonths:
      return (_byMonth(finished, p.start, 3), 'Titles finished per month');
    case PeriodKind.year:
      return (_byMonth(finished, p.start, 12), 'Titles finished per month');
    case PeriodKind.all:
      final out = <Bucket>[];
      for (var y = p.start.year; y < p.end.year; y++) {
        out.add(Bucket('$y', finished.where((e) => when(e).year == y).length));
      }
      return (out, 'Titles finished per year');
    case PeriodKind.custom:
      if (p.days <= 31) return (_byDay(finished, p.start, p.days), 'Titles finished per day');
      if (p.days <= 190) {
        final out = <Bucket>[];
        for (var i = 0; i < p.days; i += 7) {
          final a = DateTime(p.start.year, p.start.month, p.start.day + i);
          final b = DateTime(a.year, a.month, a.day + 7);
          out.add(Bucket('${a.day} ${monthShort[a.month - 1]}',
              finished.where((e) => !when(e).isBefore(a) && when(e).isBefore(b)).length));
        }
        return (out, 'Titles finished per week');
      }
      final months = (p.end.year - p.start.year) * 12 + p.end.month - p.start.month;
      return (_byMonth(finished, p.start, months), 'Titles finished per month');
  }
}

List<Bucket> _byDay(List<Entry> finished, DateTime start, int n) => [
      for (var i = 0; i < n; i++)
        () {
          final d = DateTime(start.year, start.month, start.day + i);
          final c = finished.where((e) => dayOf(e.finishedAt!) == d).length;
          return Bucket(n == 7 ? weekdayShort[d.weekday - 1] : '${d.day}', c);
        }(),
    ];

List<Bucket> _byMonth(List<Entry> finished, DateTime start, int n) => [
      for (var i = 0; i < n; i++)
        () {
          final m = DateTime(start.year, start.month + i);
          final c = finished.where((e) => e.finishedAt!.year == m.year && e.finishedAt!.month == m.month).length;
          return Bucket(monthShort[m.month - 1], c);
        }(),
    ];

/// "+3 vs November", "same as November" or null when there is nothing to compare with.
String? deltaText(StatsResult r) {
  final d = r.delta;
  if (d == null) return null;
  final prev = r.period.shift(-1).shortLabel;
  if (d == 0) return 'Same as $prev';
  return '${d > 0 ? '+' : '−'}${d.abs()} vs $prev';
}
