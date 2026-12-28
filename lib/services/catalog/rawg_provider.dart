import '../../core/config.dart';
import '../../core/formats.dart';
import '../../models/catalog_item.dart';
import 'catalog_provider.dart';

/// Video games from RAWG (free key, rawg.io/apidocs).
class RawgProvider implements CatalogProvider {
  static const _base = 'https://api.rawg.io/api';

  @override
  String get name => 'Games';

  @override
  String get source => 'rawg';

  @override
  bool get isFallback => false;

  @override
  Set<MediaFormat> get formats => {MediaFormat.game};

  @override
  bool get configured => AppConfig.rawgApiKey.isNotEmpty;

  Uri _uri(String path, [Map<String, String> query = const {}]) =>
      Uri.parse('$_base$path').replace(queryParameters: {'key': AppConfig.rawgApiKey, ...query});

  @override
  Future<List<CatalogItem>> search(String query, Set<MediaFormat> wanted) =>
      _list({'search': query, 'page_size': '20'});

  @override
  Future<List<CatalogItem>> popular(Set<MediaFormat> wanted) =>
      _list({'ordering': '-added', 'page_size': '20'});

  Future<List<CatalogItem>> _list(Map<String, String> query) async {
    final json = await fetchJson(_uri('/games', query));
    final results = (json is Map ? json['results'] as List? : null) ?? const [];
    final items = <CatalogItem>[];
    for (final r in results) {
      if (r is! Map || r['id'] == null) continue;
      final playtime = (r['playtime'] as num?)?.toInt() ?? 0;
      final rating = (r['rating'] as num?)?.toDouble();
      items.add(CatalogItem(
        source: 'rawg',
        externalId: '${r['id']}',
        format: MediaFormat.game,
        title: (r['name'] as String?) ?? 'Untitled',
        year: yearFrom(r['released'] as String?),
        coverUrl: r['background_image'] as String?,
        total: playtime > 0 ? playtime : null,
        hours: playtime > 0 ? playtime.toDouble() : null,
        communityRating: (rating == null || rating == 0) ? null : rating,
        communityCount: (r['ratings_count'] as num?)?.toInt(),
      ));
    }
    return items;
  }

  @override
  Future<CatalogItem> details(CatalogItem item) async {
    if (item.detailed || !configured) return item;
    final json = await fetchJson(_uri('/games/${item.externalId}'));
    if (json is! Map) return item;
    final playtime = (json['playtime'] as num?)?.toInt() ?? 0;
    final devs = (json['developers'] as List?) ?? const [];
    final dev = devs.isNotEmpty && devs.first is Map ? (devs.first as Map)['name'] as String? : null;
    return item.copyWith(
      description: json['description_raw'] as String?,
      total: playtime > 0 ? playtime : null,
      hours: playtime > 0 ? playtime.toDouble() : null,
      creator: dev,
      detailed: true,
    );
  }
}
