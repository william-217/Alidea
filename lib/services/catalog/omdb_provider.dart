import '../../core/config.dart';
import '../../core/formats.dart';
import '../../models/catalog_item.dart';
import 'catalog_provider.dart';

/// Films and series from OMDb (free key by e-mail, omdbapi.com).
///
/// Used when there is no TMDB key. OMDb has no "trending" list, so Discover shows
/// results only when the user searches. Episode counts for series come from TVmaze
/// (free, no key), found through the IMDb id. Animated films and series are moved to
/// the Animation format when the details request says the title's genre is Animation.
class OmdbProvider implements CatalogProvider {
  static const _base = 'https://www.omdbapi.com/';

  @override
  String get name => 'Films and series';

  @override
  String get source => 'omdb';

  @override
  bool get isFallback => true;

  @override
  Set<MediaFormat> get formats => {MediaFormat.film, MediaFormat.series};

  @override
  bool get configured => AppConfig.omdbApiKey.isNotEmpty;

  Future<Map> _call(Map<String, String> query) async {
    final uri = Uri.parse(_base).replace(queryParameters: {'apikey': AppConfig.omdbApiKey, ...query});
    final json = await fetchJson(uri);
    if (json is! Map) throw CatalogException('Unexpected answer from OMDb.');
    return json;
  }

  @override
  Future<List<CatalogItem>> search(String query, Set<MediaFormat> wanted) async {
    final jobs = <Future<List<CatalogItem>>>[];
    if (wanted.contains(MediaFormat.film)) jobs.add(_search(query, 'movie'));
    if (wanted.contains(MediaFormat.series)) jobs.add(_search(query, 'series'));
    final lists = await Future.wait(jobs);
    // One of each in turn, so films do not push all series off the screen.
    final out = <CatalogItem>[];
    for (var i = 0;; i++) {
      var more = false;
      for (final l in lists) {
        if (i < l.length) {
          out.add(l[i]);
          more = true;
        }
      }
      if (!more) break;
    }
    return out;
  }

  Future<List<CatalogItem>> _search(String query, String type) async {
    final json = await _call({'s': query, 'type': type});
    if (json['Response'] != 'True') {
      final error = '${json['Error'] ?? ''}';
      // "Movie not found!" and "Too many results." simply mean nothing to show.
      if (error.contains('not found') || error.contains('Too many')) return const [];
      throw CatalogException(error.isEmpty ? 'OMDb failed.' : error);
    }
    final results = (json['Search'] as List?) ?? const [];
    final items = <CatalogItem>[];
    for (final r in results) {
      final item = omdbItemFromSearch(r, tv: type == 'series');
      if (item != null) items.add(item);
    }
    return items;
  }

  /// OMDb has no list of popular titles.
  @override
  Future<List<CatalogItem>> popular(Set<MediaFormat> wanted) async => const [];

  @override
  Future<CatalogItem> details(CatalogItem item) async {
    if (item.detailed || !configured) return item;
    final id = item.imdbId ?? item.externalId;
    final json = await _call({'i': id, 'plot': 'short'});
    if (json['Response'] != 'True') return item;

    final tv = json['Type'] == 'series';
    final genres = (omdbText(json['Genre']) ?? '').split(',').map((g) => g.trim());
    final animated = genres.contains('Animation');
    final minutes = omdbMinutes(json['Runtime']);
    final rating = double.tryParse('${json['imdbRating']}');
    final votes = int.tryParse('${json['imdbVotes']}'.replaceAll(',', ''));

    int? episodes;
    double? hours;
    if (tv) {
      final counted = await _tvmazeEpisodes(id, minutes ?? 40);
      episodes = counted?.$1;
      hours = counted?.$2;
    } else if (minutes != null) {
      hours = minutes / 60;
    }

    return item.copyWith(
      format: animated ? MediaFormat.animation : item.format,
      description: omdbText(json['Plot']),
      creator: tv ? null : omdbText(json['Director']),
      total: episodes,
      hours: hours,
      imdbId: id,
      communityRating: rating == null || rating == 0 ? null : rating / 2,
      communityCount: votes,
      detailed: true,
    );
  }

  /// Number of episodes and total hours for a series, from TVmaze. Null if it is not found.
  Future<(int, double)?> _tvmazeEpisodes(String imdbId, double fallbackMinutes) async {
    try {
      final show = await fetchJson(Uri.parse('https://api.tvmaze.com/lookup/shows?imdb=$imdbId'));
      final showId = show is Map ? show['id'] : null;
      if (showId == null) return null;
      final list = await fetchJson(Uri.parse('https://api.tvmaze.com/shows/$showId/episodes'));
      if (list is! List || list.isEmpty) return null;
      var minutes = 0.0;
      for (final e in list) {
        final r = e is Map ? e['runtime'] : null;
        minutes += r is num && r > 0 ? r.toDouble() : fallbackMinutes;
      }
      return (list.length, minutes / 60);
    } catch (_) {
      return null;
    }
  }
}

/// OMDb writes "N/A" for missing values.
String? omdbText(dynamic v) {
  final s = v is String ? v.trim() : null;
  return (s == null || s.isEmpty || s == 'N/A') ? null : s;
}

/// "148 min" -> 148. Null when there is no number.
double? omdbMinutes(dynamic v) {
  final m = RegExp(r'\d+').firstMatch('${omdbText(v) ?? ''}');
  return m == null ? null : double.tryParse(m.group(0)!);
}

/// One result of an OMDb search. Years can be "2008–2013" or "2008–"; the first four digits are used.
CatalogItem? omdbItemFromSearch(dynamic r, {required bool tv}) {
  if (r is! Map) return null;
  final id = omdbText(r['imdbID']);
  final title = omdbText(r['Title']);
  if (id == null || title == null) return null;
  return CatalogItem(
    source: 'omdb',
    externalId: id,
    format: tv ? MediaFormat.series : MediaFormat.film,
    title: title,
    year: yearFrom(omdbText(r['Year'])),
    coverUrl: omdbText(r['Poster']),
    imdbId: id,
  );
}
