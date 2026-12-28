import '../../core/formats.dart';
import '../../models/catalog_item.dart';
import 'anilist_provider.dart';
import 'catalog_provider.dart';
import 'omdb_provider.dart';
import 'open_library_provider.dart';
import 'rawg_provider.dart';
import 'tmdb_provider.dart';

class CatalogResult {
  const CatalogResult({required this.items, this.failed = const [], this.notConfigured = const []});
  final List<CatalogItem> items;

  /// Names of sources that could not be reached, e.g. "Games".
  final List<String> failed;

  /// Names of sources without an API key.
  final List<String> notConfigured;
}

/// Asks every source that covers the wanted formats, in parallel, and merges the answers.
class CatalogService {
  CatalogService([List<CatalogProvider>? providers])
      : providers = providers ??
            [
              TmdbProvider(),
              OmdbProvider(),
              RawgProvider(),
              OpenLibraryProvider(),
              AniListProvider.manga(),
              AniListProvider.anime(),
            ];

  final List<CatalogProvider> providers;

  Set<MediaFormat> _wanted(MediaFormat? format) => format == null ? MediaFormat.values.toSet() : {format};

  Future<CatalogResult> search(String query, MediaFormat? format) =>
      _ask((p, w) => p.search(query, w), format);

  Future<CatalogResult> popular(MediaFormat? format) => _ask((p, w) => p.popular(w), format);

  Future<CatalogResult> _ask(
    Future<List<CatalogItem>> Function(CatalogProvider, Set<MediaFormat>) call,
    MediaFormat? format,
  ) async {
    final wanted = _wanted(format);
    bool overlap(CatalogProvider a, CatalogProvider b) =>
        a.formats.intersection(b.formats).intersection(wanted).isNotEmpty;

    final covering = providers.where((p) => p.formats.any(wanted.contains)).toList();
    final active = <CatalogProvider>[];
    final missing = <String>{};
    for (final p in covering) {
      if (!p.configured) {
        // Only a problem if nobody else covers the same formats (e.g. OMDb instead of TMDB).
        if (!covering.any((o) => o.configured && overlap(o, p))) missing.add(p.name);
      } else if (p.isFallback && covering.any((o) => !o.isFallback && o.configured && overlap(o, p))) {
        continue;
      } else {
        active.add(p);
      }
    }

    final failed = <String>{};
    final lists = await Future.wait(active.map((p) async {
      try {
        return await call(p, wanted.intersection(p.formats));
      } catch (_) {
        failed.add(p.name);
        return <CatalogItem>[];
      }
    }));
    return CatalogResult(items: interleave(lists), failed: failed.toList(), notConfigured: missing.toList());
  }

  Future<CatalogItem> details(CatalogItem item) async {
    for (final p in providers) {
      if (p.source == item.source && p.formats.contains(item.format) && p.configured) {
        try {
          return await p.details(item);
        } catch (_) {
          return item;
        }
      }
    }
    return item;
  }
}

/// Takes one title from each list in turn, so no single source fills the screen.
List<CatalogItem> interleave(List<List<CatalogItem>> lists) {
  final out = <CatalogItem>[];
  final seen = <String>{};
  var i = 0;
  var more = true;
  while (more) {
    more = false;
    for (final l in lists) {
      if (i < l.length) {
        more = true;
        if (seen.add(l[i].key)) out.add(l[i]);
      }
    }
    i++;
  }
  return out;
}
