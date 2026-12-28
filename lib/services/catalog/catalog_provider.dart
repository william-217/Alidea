import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/formats.dart';
import '../../models/catalog_item.dart';

class CatalogException implements Exception {
  CatalogException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// One source of titles. Each provider covers one or more formats.
abstract class CatalogProvider {
  /// Name shown to the user if this source fails, e.g. "Games".
  String get name;

  /// The `source` stored on every item and entry from this provider (e.g. "tmdb").
  String get source;
  Set<MediaFormat> get formats;

  /// A fallback is skipped when another configured provider covers the same formats.
  bool get isFallback => false;

  /// False when the API key was not given at build time.
  bool get configured;

  Future<List<CatalogItem>> search(String query, Set<MediaFormat> wanted);
  Future<List<CatalogItem>> popular(Set<MediaFormat> wanted);

  /// Fills in total, hours and description (one extra request).
  Future<CatalogItem> details(CatalogItem item);
}

Future<dynamic> fetchJson(Uri uri, {Map<String, String>? headers, Object? body}) async {
  final http.Response res;
  try {
    if (body == null) {
      res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 12));
    } else {
      res = await http
          .post(uri, headers: {'Content-Type': 'application/json', ...?headers}, body: jsonEncode(body))
          .timeout(const Duration(seconds: 12));
    }
  } on TimeoutException {
    throw CatalogException('The request took too long.');
  }
  if (res.statusCode != 200) {
    throw CatalogException('Request failed (${res.statusCode}).');
  }
  return jsonDecode(utf8.decode(res.bodyBytes));
}

int? yearFrom(String? date) {
  if (date == null || date.length < 4) return null;
  return int.tryParse(date.substring(0, 4));
}

String stripHtml(String s) => s
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#039;', "'")
    .trim();
