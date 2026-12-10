import 'library_entry.dart';
import 'watch_status.dart';

/// The signed-in user's library. Every change returns the server's resulting [TrackingState].
abstract class LibraryRepository {
  Future<List<LibraryEntry>> fetchLibrary();

  Future<TrackingState> setStatus(int titleId, WatchStatus status);

  Future<void> remove(int titleId);

  /// Every episode of a show, or the movie itself.
  Future<TrackingState> setTitleWatched(int titleId, {required bool watched});

  Future<TrackingState> setSeasonWatched(int titleId, int seasonNumber, {required bool watched});

  Future<TrackingState> setEpisodeWatched(int episodeId, {required bool watched});
}
