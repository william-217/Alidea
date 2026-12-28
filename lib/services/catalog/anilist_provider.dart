import '../../core/formats.dart';
import '../../models/catalog_item.dart';
import 'catalog_provider.dart';

/// Comics (manga, manhwa, manhua) and anime from AniList (free GraphQL API, no key).
/// Two instances share this class: `AniListProvider.manga()` and `AniListProvider.anime()`.
class AniListProvider implements CatalogProvider {
  AniListProvider.manga() : _anime = false;
  AniListProvider.anime() : _anime = true;

  final bool _anime;

  static final _endpoint = Uri.parse('https://graphql.anilist.co');

  static const _common = '''
    id
    title { romaji english }
    startDate { year }
    coverImage { large }
    description(asHtml: false)
    averageScore
    popularity
  ''';

  String get _fields => _anime
      ? '$_common episodes duration studios(isMain: true) { nodes { name } }'
      : '$_common chapters staff(perPage: 1) { nodes { name { full } } }';

  String get _type => _anime ? 'ANIME' : 'MANGA';

  @override
  String get name => _anime ? 'Anime' : 'Comics';

  @override
  String get source => 'anilist';

  @override
  bool get isFallback => false;

  @override
  Set<MediaFormat> get formats => {_anime ? MediaFormat.animation : MediaFormat.comic};

  @override
  bool get configured => true;

  @override
  Future<List<CatalogItem>> search(String query, Set<MediaFormat> wanted) => _run(
        'query (\$search: String) { Page(page: 1, perPage: 20) { '
        'media(search: \$search, type: $_type, isAdult: false, sort: SEARCH_MATCH) { $_fields } } }',
        {'search': query},
      );

  @override
  Future<List<CatalogItem>> popular(Set<MediaFormat> wanted) => _run(
        'query { Page(page: 1, perPage: 20) { '
        'media(type: $_type, isAdult: false, sort: TRENDING_DESC) { $_fields } } }',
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
    final score = (m['averageScore'] as num?)?.toDouble();
    final cover = m['coverImage'];
    final start = m['startDate'];
    final desc = m['description'] as String?;

    int? total;
    double? hours;
    String? creator;
    if (_anime) {
      total = (m['episodes'] as num?)?.toInt();
      final minutes = (m['duration'] as num?)?.toDouble() ?? 24;
      hours = total == null ? null : total * minutes / 60;
      creator = _firstName(m['studios'], (n) => n['name']);
    } else {
      total = (m['chapters'] as num?)?.toInt();
      hours = total == null ? null : total * 0.1;
      creator = _firstName(m['staff'], (n) => n['name'] is Map ? (n['name'] as Map)['full'] : null);
    }

    return CatalogItem(
      source: 'anilist',
      // Manga keep their plain id (existing entries); anime get a prefix.
      externalId: _anime ? 'anime-${m['id']}' : '${m['id']}',
      format: _anime ? MediaFormat.animation : MediaFormat.comic,
      title: title,
      year: start is Map ? (start['year'] as num?)?.toInt() : null,
      coverUrl: cover is Map ? cover['large'] as String? : null,
      description: desc == null ? null : stripHtml(desc),
      creator: creator,
      total: total,
      hours: hours,
      communityRating: score == null || score == 0 ? null : score / 20,
      popularity: (m['popularity'] as num?)?.toDouble() ?? 0,
      detailed: true,
    );
  }

  String? _firstName(dynamic group, dynamic Function(Map) pick) {
    if (group is! Map || group['nodes'] is! List) return null;
    final nodes = group['nodes'] as List;
    if (nodes.isEmpty || nodes.first is! Map) return null;
    final v = pick(nodes.first as Map);
    return v is String && v.isNotEmpty ? v : null;
  }

  @override
  Future<CatalogItem> details(CatalogItem item) async => item;
}
