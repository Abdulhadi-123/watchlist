/// Domain model. Pure Dart with no JSON or HTTP knowledge, so the UI and tests
/// never depend on the wire format.
enum TitleKind { show, movie }

class MediaTitle {
  const MediaTitle({
    required this.id,
    required this.kind,
    required this.name,
    this.overview,
    this.releaseDate,
  });

  final int id;
  final TitleKind kind;
  final String name;
  final String? overview;
  final DateTime? releaseDate;
}
