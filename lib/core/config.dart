/// API keys are passed at build time, never committed:
///   flutter run --dart-define=TMDB_API_KEY=xxx --dart-define=RAWG_API_KEY=yyy
class AppConfig {
  static const tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');
  static const rawgApiKey = String.fromEnvironment('RAWG_API_KEY');
}
