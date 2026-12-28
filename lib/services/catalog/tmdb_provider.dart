import '../../core/config.dart';
import '../../core/formats.dart';
import '../../models/catalog_item.dart';
import 'catalog_provider.dart';

/// Films, series and animation from The Movie Database (free key, themoviedb.org).
/// IMDb has no free public API; TMDB is the usual replacement and also gives
/// the IMDb id of each title (stored as `imdbId`).
class TmdbProvider implements CatalogProvider {
  static const _base = 'https://api.themoviedb.org/3';

  @override
  String get name => 'Films and series';

  @override
  String get source => 'tmdb';

  @override
  bool get isFallback => false;

  @override
  Set<MediaFormat> get formats => {MediaFormat.film, MediaFormat.series, MediaFormat.animation};

  @override
  bool get configured => AppConfig.tmdbApiKey.isNotEmpty;

  Uri _uri(String path, [Map<String, String> query = const {}]) =>
      Uri.parse('$_base$path').replace(queryParameters: {'api_key': AppConfig.tmdbApiKey, ...query});

  bool _wantsMovies(Set<MediaFormat> w) => w.contains(MediaFormat.film) || w.contains(MediaFormat.animation);
  bool _wantsTv(Set<MediaFormat> w) => w.contains(MediaFormat.series) || w.contains(MediaFormat.animation);

  @override
  Future<List<CatalogItem>> search(String query, Set<MediaFormat> wanted) async {
    final jobs = <Future<List<CatalogItem>>>[];
    if (_wantsMovies(wanted)) {
      jobs.add(_list('/search/movie', {'query': query, 'include_adult': 'false'}, tv: false));
    }
    if (_wantsTv(wanted)) {
      jobs.add(_list('/search/tv', {'query': query, 'include_adult': 'false'}, tv: true));
    }
    return _merge(await Future.wait(jobs), wanted);
  }

  @override
  Future<List<CatalogItem>> popular(Set<MediaFormat> wanted) async {
    final jobs = <Future<List<CatalogItem>>>[];
    if (_wantsMovies(wanted)) jobs.add(_list('/trending/movie/week', {}, tv: false));
    if (_wantsTv(wanted)) jobs.add(_list('/trending/tv/week', {}, tv: true));
    return _merge(await Future.wait(jobs), wanted);
  }

  List<CatalogItem> _merge(List<List<CatalogItem>> lists, Set<MediaFormat> wanted) {
    final all = lists.expand((l) => l).where((i) => wanted.contains(i.format)).toList();
    all.sort((a, b) => b.popularity.compareTo(a.popularity));
    return all;
  }

  Future<List<CatalogItem>> _list(String path, Map<String, String> query, {required bool tv}) async {
    final json = await fetchJson(_uri(path, query));
    final results = (json is Map ? json['results'] as List? : null) ?? const [];
    final items = <CatalogItem>[];
    for (final r in results) {
      final item = _parse(r, tv);
      if (item != null) items.add(item);
    }
    return items;
  }

  CatalogItem? _parse(dynamic r, bool tv) {
    if (r is! Map) return null;
    final id = r['id'];
    final title = (tv ? r['name'] : r['title']) as String? ?? '';
    if (id == null || title.isEmpty) return null;
    final genres = (r['genre_ids'] as List?) ?? const [];
    final animated = genres.contains(16);
    final format = animated ? MediaFormat.animation : (tv ? MediaFormat.series : MediaFormat.film);
    final poster = r['poster_path'] as String?;
    final avg = (r['vote_average'] as num?)?.toDouble();
    return CatalogItem(
      source: 'tmdb',
      externalId: '${tv ? 'tv' : 'movie'}-$id',
      format: format,
      title: title,
      year: yearFrom((tv ? r['first_air_date'] : r['release_date']) as String?),
      coverUrl: poster == null ? null : 'https://image.tmdb.org/t/p/w342$poster',
      description: r['overview'] as String?,
      communityRating: (avg == null || avg == 0) ? null : avg / 2,
      communityCount: (r['vote_count'] as num?)?.toInt(),
      popularity: (r['popularity'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  Future<CatalogItem> details(CatalogItem item) async {
    if (item.detailed || !configured) return item;
    final parts = item.externalId.split('-');
    final tv = parts.first == 'tv';
    final id = parts.last;
    if (tv) {
      final json = await fetchJson(_uri('/tv/$id', {'append_to_response': 'external_ids'}));
      if (json is! Map) return item;
      final episodes = (json['number_of_episodes'] as num?)?.toInt();
      final runtimes = (json['episode_run_time'] as List?) ?? const [];
      final minutes = runtimes.isNotEmpty && runtimes.first is num ? (runtimes.first as num).toDouble() : 40.0;
      final creators = (json['created_by'] as List?) ?? const [];
      final creator = creators.isNotEmpty && creators.first is Map ? (creators.first as Map)['name'] as String? : null;
      final external = json['external_ids'];
      return item.copyWith(
        description: (json['overview'] as String?)?.isNotEmpty == true ? json['overview'] as String : null,
        total: episodes,
        hours: episodes == null ? null : episodes * minutes / 60,
        imdbId: external is Map ? external['imdb_id'] as String? : null,
        creator: creator,
        detailed: true,
      );
    }
    final json = await fetchJson(_uri('/movie/$id'));
    if (json is! Map) return item;
    final runtime = (json['runtime'] as num?)?.toDouble();
    return item.copyWith(
      description: (json['overview'] as String?)?.isNotEmpty == true ? json['overview'] as String : null,
      hours: runtime == null || runtime == 0 ? null : runtime / 60,
      imdbId: json['imdb_id'] as String?,
      detailed: true,
    );
  }
}
