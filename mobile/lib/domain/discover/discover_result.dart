import '../title/media_title.dart';

/// A title found on TMDB. [titleId] is our catalog id when it was imported already, otherwise null.
class DiscoverResult {
  const DiscoverResult({
    required this.tmdbId,
    required this.kind,
    required this.name,
    this.overview,
    this.releaseDate,
    this.posterUrl,
    this.titleId,
  });

  final int tmdbId;
  final TitleKind kind;
  final String name;
  final String? overview;
  final DateTime? releaseDate;
  final String? posterUrl;
  final int? titleId;

  bool get imported => titleId != null;

  /// TMDB ids are only unique per kind, so both are needed to identify a result.
  String get key => '${kind.name}:$tmdbId';
}
