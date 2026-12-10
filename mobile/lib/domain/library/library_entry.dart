import '../title/media_title.dart';
import 'watch_status.dart';

class LibraryEntry {
  const LibraryEntry({
    required this.title,
    required this.status,
    required this.watchedEpisodes,
    required this.totalEpisodes,
  });

  final MediaTitle title;
  final WatchStatus status;
  final int watchedEpisodes;
  final int totalEpisodes;

  /// 0.0 to 1.0, or null for titles without episodes (movies).
  double? get progress => totalEpisodes == 0 ? null : watchedEpisodes / totalEpisodes;
}

/// The server's answer to any tracking change: the resulting status (possibly changed automatically) and progress.
/// [status] is null when the title is not in the library.
class TrackingState {
  const TrackingState({
    required this.titleId,
    required this.status,
    required this.watchedEpisodes,
    required this.totalEpisodes,
  });

  final int titleId;
  final WatchStatus? status;
  final int watchedEpisodes;
  final int totalEpisodes;
}
