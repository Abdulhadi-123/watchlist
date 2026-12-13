import '../title/media_title.dart';
import 'discover_result.dart';

abstract class DiscoverRepository {
  /// Searches TMDB for movies and shows. Throws [DiscoverUnavailableException] when TMDB cannot be used.
  Future<List<DiscoverResult>> search(String query);

  /// Imports (or refreshes) a TMDB title into our catalog and returns it. Safe to call twice.
  Future<MediaTitle> importTitle(TitleKind kind, int tmdbId);
}

/// TMDB is down, rate limiting, or not configured on the server (HTTP 502/503).
class DiscoverUnavailableException implements Exception {
  const DiscoverUnavailableException(this.message);

  final String message;

  @override
  String toString() => message;
}
