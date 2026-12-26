import 'package:euvi_tracker/core/formats.dart';
import 'package:euvi_tracker/models/catalog_item.dart';
import 'package:euvi_tracker/services/catalog/catalog_service.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogItem item(String source, String id) =>
    CatalogItem(source: source, externalId: id, format: MediaFormat.film, title: '$source$id');

void main() {
  test('key is safe for a Firestore document id', () {
    expect(item('tmdb', 'movie-603').key, 'tmdb_movie-603');
    expect(item('openlibrary', 'OL/1 2').key.contains('/'), isFalse);
  });

  test('interleave takes one from each source in turn and drops duplicates', () {
    final out = interleave([
      [item('a', '1'), item('a', '2'), item('a', '3')],
      [item('b', '1')],
      [item('a', '1'), item('c', '1')],
    ]);
    expect(out.map((i) => i.key), ['a_1', 'b_1', 'a_2', 'c_1', 'a_3']);
  });

  test('a film from the catalog becomes a planned entry with total 1', () {
    final e = item('tmdb', 'movie-1').toEntry(status: EntryStatus.planned);
    expect(e.total, 1);
    expect(e.status, EntryStatus.planned);
    expect(e.id, 'tmdb_movie-1');
  });

  test('added as finished it is finished with a date', () {
    final e = item('tmdb', 'movie-1').toEntry(status: EntryStatus.finished, rating: 4);
    expect(e.status, EntryStatus.finished);
    expect(e.finishedAt, isNotNull);
    expect(e.rating, 4);
  });
}
