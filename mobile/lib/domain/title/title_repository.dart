import 'title_detail.dart';
import 'title_page.dart';
import 'title_query.dart';

abstract class TitleRepository {
  /// One page (zero-based) of catalog titles matching [query].
  Future<TitlePage> fetchTitles(TitleQuery query, {int page = 0});

  /// Genre names used by at least one title, alphabetically.
  Future<List<String>> fetchGenres();

  /// Throws [CatalogNotFoundException] when the title does not exist.
  Future<TitleDetail> fetchTitleDetail(int titleId);

  /// Episodes of one season, ordered by episode number.
  /// Throws [CatalogNotFoundException] when the title or season does not exist.
  Future<List<Episode>> fetchEpisodes(int titleId, int seasonNumber);
}
