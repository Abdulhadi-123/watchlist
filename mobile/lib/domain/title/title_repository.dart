import 'media_title.dart';

abstract class TitleRepository {
  /// Titles in the catalog, ordered by name.
  Future<List<MediaTitle>> fetchTitles();
}
