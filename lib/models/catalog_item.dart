import '../core/formats.dart';
import 'entry.dart';
import 'entry_logic.dart';

/// A title returned by one of the catalog APIs (not yet in the library).
class CatalogItem {
  const CatalogItem({
    required this.source,
    required this.externalId,
    required this.format,
    required this.title,
    this.year,
    this.coverUrl,
    this.description,
    this.creator,
    this.total,
    this.hours,
    this.communityRating,
    this.communityCount,
    this.imdbId,
    this.popularity = 0,
    this.detailed = false,
  });

  final String source;
  final String externalId;
  final MediaFormat format;
  final String title;
  final int? year;
  final String? coverUrl;
  final String? description;
  final String? creator;
  final int? total;
  final double? hours;
  final double? communityRating;
  final int? communityCount;
  final String? imdbId;
  final double popularity;

  /// True once the details request has filled total, hours and description.
  final bool detailed;

  /// Stable key, also used as the Firestore document id of the entry.
  String get key => '${source}_$externalId'.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  String get subtitle {
    final parts = <String>[format.singular];
    if (year != null) parts.add('$year');
    if (creator != null && creator!.isNotEmpty) parts.add(creator!);
    return parts.join(' · ');
  }

  CatalogItem copyWith({
    MediaFormat? format,
    String? description,
    int? total,
    double? hours,
    double? communityRating,
    int? communityCount,
    String? imdbId,
    String? creator,
    bool? detailed,
  }) {
    return CatalogItem(
      source: source,
      externalId: externalId,
      format: format ?? this.format,
      title: title,
      year: year,
      coverUrl: coverUrl,
      description: description ?? this.description,
      creator: creator ?? this.creator,
      total: total ?? this.total,
      hours: hours ?? this.hours,
      communityRating: communityRating ?? this.communityRating,
      communityCount: communityCount ?? this.communityCount,
      imdbId: imdbId ?? this.imdbId,
      popularity: popularity,
      detailed: detailed ?? this.detailed,
    );
  }

  Entry toEntry({
    required EntryStatus status,
    int progress = 0,
    int rating = 0,
    bool reviewPrivate = true,
    DateTime? now,
  }) {
    final t = now ?? DateTime.now();
    var e = Entry(
      id: key,
      source: source,
      externalId: externalId,
      format: format,
      title: title,
      year: year,
      coverUrl: coverUrl,
      description: description,
      creator: creator,
      imdbId: imdbId,
      status: EntryStatus.planned,
      progress: 0,
      total: format == MediaFormat.film ? 1 : total,
      hours: hours ?? _defaultHours(format),
      rating: rating,
      reviewPrivate: reviewPrivate,
      order: t.millisecondsSinceEpoch,
      addedAt: t,
      updatedAt: t,
      communityRating: communityRating,
      communityCount: communityCount,
    );
    e = withStatus(e, status, t);
    if (status == EntryStatus.inProgress && progress > 0) {
      e = withProgress(e, progress, t);
    }
    return e;
  }

  @override
  bool operator ==(Object other) => other is CatalogItem && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

double _defaultHours(MediaFormat f) => switch (f) {
      MediaFormat.book => 8,
      MediaFormat.comic => 5,
      MediaFormat.film => 2,
      MediaFormat.series => 10,
      MediaFormat.animation => 8,
      MediaFormat.game => 20,
    };

double defaultHoursFor(MediaFormat f) => _defaultHours(f);
