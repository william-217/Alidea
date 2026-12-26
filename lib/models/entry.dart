import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/formats.dart';

/// One title in the user's library (stored at users/{uid}/entries/{id}).
class Entry {
  const Entry({
    required this.id,
    required this.source,
    required this.externalId,
    required this.format,
    required this.title,
    required this.status,
    required this.addedAt,
    required this.updatedAt,
    this.year,
    this.coverUrl,
    this.description,
    this.creator,
    this.imdbId,
    this.progress = 0,
    this.total,
    this.hours = 0,
    this.rating = 0,
    this.review = '',
    this.reviewPrivate = true,
    this.order = 0,
    this.startedAt,
    this.finishedAt,
    this.communityRating,
    this.communityCount,
  });

  final String id;
  final String source;
  final String externalId;
  final MediaFormat format;
  final String title;
  final int? year;
  final String? coverUrl;
  final String? description;
  final String? creator;
  final String? imdbId;
  final EntryStatus status;
  final int progress;
  final int? total;

  /// Estimated total hours to finish it (used by the statistics).
  final double hours;

  /// 0 = not rated, otherwise 1 to 5 stars.
  final int rating;
  final String review;
  final bool reviewPrivate;

  /// Position inside "Plan to start" (the user can reorder it).
  final int order;
  final DateTime addedAt;
  final DateTime updatedAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  /// Average of other users, from the catalog (0 to 5).
  final double? communityRating;
  final int? communityCount;

  bool get hasProgress => format.tracksProgress;
  bool get isRated => rating > 0;

  double? get fraction {
    final t = total;
    if (t == null || t <= 0) return null;
    return (progress / t).clamp(0.0, 1.0).toDouble();
  }

  /// Short text for the badge on the cover, e.g. "12/24".
  String get badge => total != null ? '$progress/$total' : '$progress';

  /// Sentence for the detail screen, e.g. "Episode 12 of 24".
  String get progressSentence {
    final t = total;
    switch (format) {
      case MediaFormat.film:
        return status == EntryStatus.finished ? 'Watched' : 'Not watched yet';
      case MediaFormat.game:
        return t != null ? 'Played $progress of about $t hours' : 'Played $progress hours';
      case MediaFormat.book:
        return t != null ? 'Page $progress of $t' : 'Page $progress';
      case MediaFormat.comic:
        return t != null ? 'Chapter $progress of $t' : 'Chapter $progress';
      case MediaFormat.series:
      case MediaFormat.animation:
        return t != null ? 'Episode $progress of $t' : 'Episode $progress';
    }
  }

  /// "Series · 2021 · 24 episodes"
  String get subtitle {
    final parts = <String>[format.singular];
    if (year != null) parts.add('$year');
    if (total != null && format.tracksProgress) parts.add('$total ${format.unitPlural}');
    return parts.join(' · ');
  }

  Entry copyWith({
    EntryStatus? status,
    int? progress,
    int? total,
    int? rating,
    String? review,
    bool? reviewPrivate,
    int? order,
    DateTime? updatedAt,
    DateTime? startedAt,
    DateTime? finishedAt,
    bool clearFinishedAt = false,
    String? description,
    double? hours,
    double? communityRating,
    int? communityCount,
    String? imdbId,
  }) {
    return Entry(
      id: id,
      source: source,
      externalId: externalId,
      format: format,
      title: title,
      year: year,
      coverUrl: coverUrl,
      description: description ?? this.description,
      creator: creator,
      imdbId: imdbId ?? this.imdbId,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      total: total ?? this.total,
      hours: hours ?? this.hours,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      reviewPrivate: reviewPrivate ?? this.reviewPrivate,
      order: order ?? this.order,
      addedAt: addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: clearFinishedAt ? null : (finishedAt ?? this.finishedAt),
      communityRating: communityRating ?? this.communityRating,
      communityCount: communityCount ?? this.communityCount,
    );
  }

  Map<String, dynamic> toMap() => {
        'source': source,
        'externalId': externalId,
        'format': format.id,
        'title': title,
        'year': year,
        'coverUrl': coverUrl,
        'description': description,
        'creator': creator,
        'imdbId': imdbId,
        'status': status.name,
        'progress': progress,
        'total': total,
        'hours': hours,
        'rating': rating,
        'review': review,
        'reviewPrivate': reviewPrivate,
        'order': order,
        'addedAt': Timestamp.fromDate(addedAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
        'startedAt': startedAt == null ? null : Timestamp.fromDate(startedAt!),
        'finishedAt': finishedAt == null ? null : Timestamp.fromDate(finishedAt!),
        'communityRating': communityRating,
        'communityCount': communityCount,
      };

  factory Entry.fromMap(String id, Map<String, dynamic> m) {
    DateTime dt(dynamic v, DateTime fallback) => v is Timestamp ? v.toDate() : fallback;
    DateTime? dtn(dynamic v) => v is Timestamp ? v.toDate() : null;
    final now = DateTime.now();
    return Entry(
      id: id,
      source: (m['source'] as String?) ?? 'custom',
      externalId: (m['externalId'] as String?) ?? id,
      format: MediaFormatX.fromId(m['format'] as String?),
      title: (m['title'] as String?) ?? 'Untitled',
      year: (m['year'] as num?)?.toInt(),
      coverUrl: m['coverUrl'] as String?,
      description: m['description'] as String?,
      creator: m['creator'] as String?,
      imdbId: m['imdbId'] as String?,
      status: EntryStatusX.fromId(m['status'] as String?),
      progress: (m['progress'] as num?)?.toInt() ?? 0,
      total: (m['total'] as num?)?.toInt(),
      hours: (m['hours'] as num?)?.toDouble() ?? 0,
      rating: (m['rating'] as num?)?.toInt() ?? 0,
      review: (m['review'] as String?) ?? '',
      reviewPrivate: (m['reviewPrivate'] as bool?) ?? true,
      order: (m['order'] as num?)?.toInt() ?? 0,
      addedAt: dt(m['addedAt'], now),
      updatedAt: dt(m['updatedAt'], now),
      startedAt: dtn(m['startedAt']),
      finishedAt: dtn(m['finishedAt']),
      communityRating: (m['communityRating'] as num?)?.toDouble(),
      communityCount: (m['communityCount'] as num?)?.toInt(),
    );
  }
}
