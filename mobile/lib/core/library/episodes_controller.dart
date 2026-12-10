import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/title/title_detail.dart';
import '../providers.dart';

typedef EpisodesKey = ({int titleId, int seasonNumber});

/// One season's episodes plus the per-episode watched toggle (optimistic, rolled back on failure).
class EpisodesController extends AsyncNotifier<List<Episode>> {
  EpisodesController(this.key);

  final EpisodesKey key;

  @override
  Future<List<Episode>> build() => ref.watch(titleRepositoryProvider).fetchEpisodes(key.titleId, key.seasonNumber);

  Future<void> setWatched(Episode episode, {required bool watched}) async {
    final previous = state.requireValue;
    state = AsyncData([for (final e in previous) e.id == episode.id ? e.copyWith(watched: watched) : e]);
    try {
      await ref.read(libraryRepositoryProvider).setEpisodeWatched(episode.id, watched: watched);
      // Season counts and status on the detail screen (still underneath on the stack) are now stale.
      ref.invalidate(titleDetailProvider(key.titleId));
      ref.invalidate(libraryProvider);
    } catch (_) {
      if (ref.mounted) state = AsyncData(previous);
      rethrow;
    }
  }
}
