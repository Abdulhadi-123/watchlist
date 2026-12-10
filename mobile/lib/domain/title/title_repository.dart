import 'media_title.dart';
import 'title_detail.dart';

abstract class TitleRepository {
  /// Titles in the catalog, ordered by name.
  Future<List<MediaTitle>> fetchTitles();

  /// Throws [CatalogNotFoundException] when the title does not exist.
  Future<TitleDetail> fetchTitleDetail(int titleId);

  /// Episodes of one season, ordered by episode number.
  /// Throws [CatalogNotFoundException] when the title or season does not exist.
  Future<List<Episode>> fetchEpisodes(int titleId, int seasonNumber);
}
