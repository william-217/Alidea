import '../../core/formats.dart';
import '../../models/catalog_item.dart';
import 'catalog_provider.dart';

/// Books from Open Library (free, no key, openlibrary.org/developers/api).
class OpenLibraryProvider implements CatalogProvider {
  static const _fields =
      'key,title,first_publish_year,cover_i,number_of_pages_median,author_name,ratings_average,ratings_count';

  @override
  String get name => 'Books';

  @override
  String get source => 'openlibrary';

  @override
  bool get isFallback => false;

  @override
  Set<MediaFormat> get formats => {MediaFormat.book};

  @override
  bool get configured => true;

  @override
  Future<List<CatalogItem>> search(String query, Set<MediaFormat> wanted) async {
    final uri = Uri.https('openlibrary.org', '/search.json', {'q': query, 'limit': '20', 'fields': _fields});
    final json = await fetchJson(uri);
    final docs = (json is Map ? json['docs'] as List? : null) ?? const [];
    return docs.map(_parse).whereType<CatalogItem>().toList();
  }

  @override
  Future<List<CatalogItem>> popular(Set<MediaFormat> wanted) async {
    final json = await fetchJson(Uri.https('openlibrary.org', '/trending/daily.json', {'limit': '20'}));
    final works = (json is Map ? json['works'] as List? : null) ?? const [];
    return works.map(_parse).whereType<CatalogItem>().toList();
  }

  CatalogItem? _parse(dynamic d) {
    if (d is! Map) return null;
    final key = d['key'] as String?;
    final title = d['title'] as String?;
    if (key == null || title == null) return null;
    final cover = (d['cover_i'] as num?)?.toInt();
    final authors = (d['author_name'] as List?) ?? const [];
    final pages = (d['number_of_pages_median'] as num?)?.toInt();
    final rating = (d['ratings_average'] as num?)?.toDouble();
    return CatalogItem(
      source: 'openlibrary',
      externalId: key.split('/').last,
      format: MediaFormat.book,
      title: title,
      year: (d['first_publish_year'] as num?)?.toInt(),
      coverUrl: cover == null ? null : 'https://covers.openlibrary.org/b/id/$cover-M.jpg',
      creator: authors.isNotEmpty ? authors.first.toString() : null,
      total: pages,
      hours: pages == null ? null : pages / 40,
      communityRating: rating,
      communityCount: (d['ratings_count'] as num?)?.toInt(),
    );
  }

  @override
  Future<CatalogItem> details(CatalogItem item) async {
    if (item.detailed) return item;
    final json = await fetchJson(Uri.https('openlibrary.org', '/works/${item.externalId}.json'));
    if (json is! Map) return item;
    final d = json['description'];
    String? text;
    if (d is String) {
      text = d;
    } else if (d is Map) {
      text = d['value'] as String?;
    }
    return item.copyWith(description: text, detailed: true);
  }
}
