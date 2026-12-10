import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/library/library_entry.dart';
import '../../domain/library/library_repository.dart';
import '../../domain/library/watch_status.dart';
import '../../domain/title/title_detail.dart';
import '../providers.dart';

/// Title detail plus the tracking actions on it. Changes are optimistic: the UI updates at once, the request runs,
/// and on failure the previous state is restored and the error rethrown for the screen to show.
class TitleDetailController extends AsyncNotifier<TitleDetail> {
  TitleDetailController(this.titleId);

  final int titleId;

  LibraryRepository get _library => ref.read(libraryRepositoryProvider);

  @override
  Future<TitleDetail> build() => ref.watch(titleRepositoryProvider).fetchTitleDetail(titleId);

  Future<void> setStatus(WatchStatus status) => _mutate(
        optimistic: (d) => d.copyWith(libraryStatus: status),
        request: () => _library.setStatus(titleId, status),
      );

  Future<void> setSeasonWatched(SeasonSummary season, {required bool watched}) => _mutate(
        optimistic: (d) => d.copyWith(
          libraryStatus: d.libraryStatus,
          seasons: [
            for (final s in d.seasons)
              s.seasonNumber == season.seasonNumber ? s.copyWith(watchedCount: watched ? s.episodeCount : 0) : s,
          ],
        ),
        request: () => _library.setSeasonWatched(titleId, season.seasonNumber, watched: watched),
        changedSeasons: [season.seasonNumber],
      );

  /// "Mark all watched" for a show, or the Watched toggle for a movie.
  Future<void> setAllWatched({required bool watched}) => _mutate(
        optimistic: (d) => d.copyWith(
          libraryStatus: d.libraryStatus,
          seasons: [for (final s in d.seasons) s.copyWith(watchedCount: watched ? s.episodeCount : 0)],
        ),
        request: () => _library.setTitleWatched(titleId, watched: watched),
        changedSeasons: _allSeasonNumbers(),
      );

  Future<void> removeFromLibrary() => _mutate(
        optimistic: (d) => d.copyWith(
          libraryStatus: null,
          seasons: [for (final s in d.seasons) s.copyWith(watchedCount: 0)],
        ),
        request: () async {
          await _library.remove(titleId);
          return null;
        },
        changedSeasons: _allSeasonNumbers(),
      );

  List<int> _allSeasonNumbers() => [for (final s in state.requireValue.seasons) s.seasonNumber];

  Future<void> _mutate({
    required TitleDetail Function(TitleDetail) optimistic,
    required Future<TrackingState?> Function() request,
    List<int> changedSeasons = const [],
  }) async {
    final previous = state.requireValue;
    state = AsyncData(optimistic(previous));
    try {
      final result = await request();
      if (!ref.mounted) return;
      // The server owns the status (it may have changed automatically), so the response wins.
      if (result != null) {
        state = AsyncData(state.requireValue.copyWith(libraryStatus: result.status));
      }
      for (final n in changedSeasons) {
        ref.invalidate(episodesProvider((titleId: titleId, seasonNumber: n)));
      }
      ref.invalidate(libraryProvider);
    } catch (_) {
      if (ref.mounted) state = AsyncData(previous);
      rethrow;
    }
  }
}
