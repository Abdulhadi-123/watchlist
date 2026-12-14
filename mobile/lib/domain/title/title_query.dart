import 'media_title.dart';

enum TitleSort { relevance, name, newest, added }

extension TitleSortLabel on TitleSort {
  String get label => switch (this) {
    TitleSort.relevance => 'Best match',
    TitleSort.name => 'Name',
    TitleSort.newest => 'Newest',
    TitleSort.added => 'Recently added',
  };
}

/// What the catalog list should show. Every field is optional; null means "any" (or the server's default order).
/// Immutable with value equality, so two equal queries are interchangeable.
class TitleQuery {
  const TitleQuery({this.text, this.kind, this.genre, this.year, this.sort});

  final String? text;
  final TitleKind? kind;
  final String? genre;
  final int? year;
  final TitleSort? sort;

  bool get hasFilters => kind != null || genre != null || year != null;

  TitleQuery withText(String? text) =>
      TitleQuery(text: text, kind: kind, genre: genre, year: year, sort: sort);

  TitleQuery withKind(TitleKind? kind) =>
      TitleQuery(text: text, kind: kind, genre: genre, year: year, sort: sort);

  TitleQuery withGenre(String? genre) =>
      TitleQuery(text: text, kind: kind, genre: genre, year: year, sort: sort);

  TitleQuery withYear(int? year) =>
      TitleQuery(text: text, kind: kind, genre: genre, year: year, sort: sort);

  TitleQuery withSort(TitleSort? sort) =>
      TitleQuery(text: text, kind: kind, genre: genre, year: year, sort: sort);

  @override
  bool operator ==(Object other) =>
      other is TitleQuery &&
      other.text == text &&
      other.kind == kind &&
      other.genre == genre &&
      other.year == year &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(text, kind, genre, year, sort);

  @override
  String toString() =>
      'TitleQuery(text: $text, kind: $kind, genre: $genre, year: $year, sort: $sort)';
}
