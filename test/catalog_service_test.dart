import 'package:alidea/core/formats.dart';
import 'package:alidea/models/catalog_item.dart';
import 'package:alidea/services/catalog/catalog_provider.dart';
import 'package:alidea/services/catalog/catalog_service.dart';
import 'package:alidea/services/catalog/omdb_provider.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogItem film(String source, String id) =>
    CatalogItem(source: source, externalId: id, format: MediaFormat.film, title: '$source $id');

class _Fake implements CatalogProvider {
  _Fake(
    this.name,
    this.source,
    this.formats, {
    this.configured = true,
    this.isFallback = false,
    this.items = const [],
    this.fails = false,
  });

  @override
  final String name;
  @override
  final String source;
  @override
  final Set<MediaFormat> formats;
  @override
  final bool configured;
  @override
  final bool isFallback;
  final List<CatalogItem> items;
  final bool fails;

  @override
  Future<List<CatalogItem>> search(String query, Set<MediaFormat> wanted) async {
    if (fails) throw CatalogException('down');
    return items;
  }

  @override
  Future<List<CatalogItem>> popular(Set<MediaFormat> wanted) => search('', wanted);

  @override
  Future<CatalogItem> details(CatalogItem item) async => item.copyWith(description: 'from $source');
}

void main() {
  group('fallback providers', () {
    test('a fallback is skipped when the main provider is configured', () async {
      final service = CatalogService([
        _Fake('Films', 'tmdb', {MediaFormat.film}, items: [film('tmdb', '1')]),
        _Fake('Films', 'omdb', {MediaFormat.film}, isFallback: true, items: [film('omdb', '2')]),
      ]);
      final r = await service.search('x', MediaFormat.film);
      expect(r.items.map((i) => i.source), ['tmdb']);
      expect(r.notConfigured, isEmpty);
    });

    test('a fallback is used, without a missing-key warning, when the main one has no key', () async {
      final service = CatalogService([
        _Fake('Films', 'tmdb', {MediaFormat.film}, configured: false),
        _Fake('Films', 'omdb', {MediaFormat.film}, isFallback: true, items: [film('omdb', '2')]),
      ]);
      final r = await service.search('x', MediaFormat.film);
      expect(r.items.map((i) => i.source), ['omdb']);
      expect(r.notConfigured, isEmpty);
    });

    test('with no key at all the source is reported once', () async {
      final service = CatalogService([
        _Fake('Films', 'tmdb', {MediaFormat.film}, configured: false),
        _Fake('Films', 'omdb', {MediaFormat.film}, configured: false, isFallback: true),
      ]);
      final r = await service.search('x', MediaFormat.film);
      expect(r.items, isEmpty);
      expect(r.notConfigured, ['Films']);
    });
  });

  test('a failing source is reported and the others still show', () async {
    final service = CatalogService([
      _Fake('Games', 'rawg', {MediaFormat.game}, fails: true),
      _Fake('Books', 'openlibrary', {MediaFormat.book}, items: [film('openlibrary', 'a')]),
    ]);
    final r = await service.search('x', null);
    expect(r.failed, ['Games']);
    expect(r.items, hasLength(1));
  });

  test('details go to the provider that owns the source and format', () async {
    final service = CatalogService([
      _Fake('Comics', 'anilist', {MediaFormat.comic}),
      _Fake('Anime', 'anilist', {MediaFormat.animation}),
      _Fake('Films', 'omdb', {MediaFormat.film}),
    ]);
    final anime = CatalogItem(source: 'anilist', externalId: 'anime-1', format: MediaFormat.animation, title: 'A');
    expect((await service.details(anime)).description, 'from anilist');
    expect((await service.details(film('omdb', 'tt1'))).description, 'from omdb');
    expect((await service.details(film('gone', '1'))).description, isNull);
  });

  group('OMDb parsing', () {
    test('a search result becomes a film with the IMDb id', () {
      final item = omdbItemFromSearch({
        'Title': 'The Matrix',
        'Year': '1999',
        'imdbID': 'tt0133093',
        'Type': 'movie',
        'Poster': 'https://example.com/p.jpg',
      }, tv: false)!;
      expect(item.format, MediaFormat.film);
      expect(item.imdbId, 'tt0133093');
      expect(item.key, 'omdb_tt0133093');
      expect(item.year, 1999);
      expect(item.coverUrl, 'https://example.com/p.jpg');
    });

    test('series years like 2008–2013 and a missing poster are handled', () {
      final item = omdbItemFromSearch({
        'Title': 'Breaking Bad',
        'Year': '2008\u20132013',
        'imdbID': 'tt0903747',
        'Poster': 'N/A',
      }, tv: true)!;
      expect(item.format, MediaFormat.series);
      expect(item.year, 2008);
      expect(item.coverUrl, isNull);
    });

    test('results without an id or title are dropped', () {
      expect(omdbItemFromSearch({'Title': 'x'}, tv: false), isNull);
      expect(omdbItemFromSearch('nope', tv: false), isNull);
    });

    test('runtime and N/A text', () {
      expect(omdbMinutes('148 min'), 148);
      expect(omdbMinutes('N/A'), isNull);
      expect(omdbText('N/A'), isNull);
      expect(omdbText(' Sci-Fi '), 'Sci-Fi');
    });
  });
}
