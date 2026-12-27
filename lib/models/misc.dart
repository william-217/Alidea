import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/formats.dart';

/// A user-made collection of titles (users/{uid}/collections/{id}).
class Collection {
  const Collection({required this.id, required this.name, required this.entryIds, required this.createdAt});
  final String id;
  final String name;
  final List<String> entryIds;
  final DateTime createdAt;

  factory Collection.fromMap(String id, Map<String, dynamic> m) => Collection(
        id: id,
        name: (m['name'] as String?) ?? 'Untitled',
        entryIds: ((m['entryIds'] as List?) ?? const []).map((e) => e.toString()).toList(),
        createdAt: m['createdAt'] is Timestamp ? (m['createdAt'] as Timestamp).toDate() : DateTime.now(),
      );
}

/// A request for a title that is missing from the catalog (requests/{id}).
class TitleRequest {
  const TitleRequest({
    required this.id,
    required this.format,
    required this.title,
    required this.status,
    required this.createdAt,
    this.year,
    this.sourceLink,
  });
  final String id;
  final MediaFormat format;
  final String title;
  final int? year;
  final String? sourceLink;

  /// pending, added or rejected (set by whoever reviews the requests).
  final String status;
  final DateTime createdAt;

  factory TitleRequest.fromMap(String id, Map<String, dynamic> m) => TitleRequest(
        id: id,
        format: MediaFormatX.fromId(m['format'] as String?),
        title: (m['title'] as String?) ?? '',
        year: (m['year'] as num?)?.toInt(),
        sourceLink: m['sourceLink'] as String?,
        status: (m['status'] as String?) ?? 'pending',
        createdAt: m['createdAt'] is Timestamp ? (m['createdAt'] as Timestamp).toDate() : DateTime.now(),
      );
}

class UserProfile {
  const UserProfile({
    this.displayName = '',
    this.ratingsVisible = true,
    this.privateReviewsDefault = true,
    this.themeMode = 'system',
    this.palette = 'alidea',
    this.pureBlack = false,
  });
  final String displayName;
  final bool ratingsVisible;
  final bool privateReviewsDefault;

  /// system, light or dark.
  final String themeMode;

  /// Id of the colour palette (see appPalettes).
  final String palette;

  /// Pure black background in dark mode (saves battery on OLED screens).
  final bool pureBlack;

  factory UserProfile.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const UserProfile();
    return UserProfile(
      displayName: (m['displayName'] as String?) ?? '',
      ratingsVisible: (m['ratingsVisible'] as bool?) ?? true,
      privateReviewsDefault: (m['privateReviewsDefault'] as bool?) ?? true,
      themeMode: (m['themeMode'] as String?) ?? 'system',
      palette: (m['palette'] as String?) ?? 'alidea',
      pureBlack: (m['pureBlack'] as bool?) ?? false,
    );
  }
}
