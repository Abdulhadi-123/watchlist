/// Domain model. Pure Dart with no JSON or HTTP knowledge, so the UI and tests
/// never depend on the wire format.
enum TitleKind { show, movie }

extension TitleKindLabel on TitleKind {
  String get label => this == TitleKind.movie ? 'Movie' : 'Show';
}

class MediaTitle {
  const MediaTitle({
    required this.id,
    required this.kind,
    required this.name,
    this.overview,
    this.releaseDate,
    this.posterUrl,
  });

  final int id;
  final TitleKind kind;
  final String name;
  final String? overview;
  final DateTime? releaseDate;

  /// Full image URL (TMDB), or null for titles without a poster.
  final String? posterUrl;
}
