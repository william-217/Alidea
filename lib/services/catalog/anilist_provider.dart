import '../../core/formats.dart';
import '../../models/catalog_item.dart';
import 'catalog_provider.dart';

/// Comics (manga, manhwa, manhua) from AniList (free GraphQL API, no key).
class AniListProvider implements CatalogProvider {
  static final _endpoint = Uri.parse('https://graphql.anilist.co');

  static const _fields = '''
    id
    title { romaji english }
    startDate { year }
    coverImage { large }
    chapters
    description(asHtml: false)
    averageScore
    popularity
    staff(perPage: 1) { nodes { name { full } } }
  ''';

  @override
  String get name => 'Comics';

  @override
  Set<MediaFormat> get formats => {MediaFormat.comic};

  @override
  bool get configured => true;

  @override
  Future<List<CatalogItem>> search(String query, Set<MediaFormat> wanted) => _run(
        'query (\$search: String) { Page(page: 1, perPage: 20) { '
        'media(search: \$search, type: MANGA, isAdult: false, sort: SEARCH_MATCH) { $_fields } } }',
        {'search': query},
      );

  @override
  Future<List<CatalogItem>> popular(Set<MediaFormat> wanted) => _run(
        'query { Page(page: 1, perPage: 20) { '
        'media(type: MANGA, isAdult: false, sort: TRENDING_DESC) { $_fields } } }',
        const {},
      );

  Future<List<CatalogItem>> _run(String query, Map<String, dynamic> variables) async {
    final json = await fetchJson(_endpoint, body: {'query': query, 'variables': variables});
    final page = (json is Map && json['data'] is Map) ? (json['data'] as Map)['Page'] : null;
    final media = (page is Map ? page['media'] as List? : null) ?? const [];
    return media.map(_parse).whereType<CatalogItem>().toList();
  }

  CatalogItem? _parse(dynamic m) {
    if (m is! Map || m['id'] == null) return null;
    final titles = m['title'];
    String? title;
    if (titles is Map) title = (titles['english'] as String?) ?? (titles['romaji'] as String?);
    if (title == null || title.isEmpty) return null;
    final chapters = (m['chapters'] as num?)?.toInt();
    final score = (m['averageScore'] as num?)?.toDouble();
    final cover = m['coverImage'];
    final start = m['startDate'];
    final staff = m['staff'];
    String? creator;
    if (staff is Map && staff['nodes'] is List && (staff['nodes'] as List).isNotEmpty) {
      final first = (staff['nodes'] as List).first;
      if (first is Map && first['name'] is Map) creator = (first['name'] as Map)['full'] as String?;
    }
    final desc = m['description'] as String?;
    return CatalogItem(
      source: 'anilist',
      externalId: '${m['id']}',
      format: MediaFormat.comic,
      title: title,
      year: start is Map ? (start['year'] as num?)?.toInt() : null,
      coverUrl: cover is Map ? cover['large'] as String? : null,
      description: desc == null ? null : stripHtml(desc),
      creator: creator,
      total: chapters,
      hours: chapters == null ? null : chapters * 0.1,
      communityRating: score == null || score == 0 ? null : score / 20,
      popularity: (m['popularity'] as num?)?.toDouble() ?? 0,
      detailed: true,
    );
  }

  @override
  Future<CatalogItem> details(CatalogItem item) async => item;
}
