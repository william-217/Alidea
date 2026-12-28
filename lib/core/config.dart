import 'secrets.dart';

/// Keys come from lib/core/secrets.dart (ignored by Git) or from --dart-define.
class AppConfig {
  static const tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');
  static const omdbApiKey = String.fromEnvironment('OMDB_API_KEY', defaultValue: Secrets.omdbApiKey);
  static const rawgApiKey = String.fromEnvironment('RAWG_API_KEY', defaultValue: Secrets.rawgApiKey);
}