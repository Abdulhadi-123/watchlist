import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/library/watch_status.dart';
import '../../domain/title/catalog_exception.dart';
import '../../domain/title/media_title.dart';
import '../../domain/title/title_detail.dart';
import '../common/poster.dart';
import '../common/tmdb_attribution.dart';
import '../library/tracking_feedback.dart';
import 'season_episodes_page.dart';

class TitleDetailPage extends ConsumerWidget {
  const TitleDetailPage({super.key, required this.titleId, required this.titleName});

  final int titleId;

  /// Known from the list screen, so the app bar is filled in while the detail loads.
  final String titleName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(titleDetailProvider(titleId));
    return Scaffold(
      appBar: AppBar(title: Text(titleName)),
      body: detail.when(
        data: (d) => _DetailBody(detail: d),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text(error is CatalogNotFoundException
              ? 'This title no longer exists'
              : 'Could not load title: $error'),
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.detail});

  final TitleDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = detail.title;
    final controller = ref.read(titleDetailProvider(title.id).notifier);
    final isMovie = title.kind == TitleKind.movie;
    final year = title.releaseDate?.year;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (title.posterUrl != null) ...[
          Center(child: Poster(url: title.posterUrl, width: 160)),
          const SizedBox(height: 16),
        ],
        Text(year == null ? (isMovie ? 'Movie' : 'Show') : '${isMovie ? 'Movie' : 'Show'} · $year',
            style: textTheme.labelLarge),
        if (title.overview != null) ...[
          const SizedBox(height: 8),
          Text(title.overview!, style: textTheme.bodyMedium),
        ],
        if (detail.genres.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [for (final genre in detail.genres) Chip(label: Text(genre), visualDensity: VisualDensity.compact)],
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _StatusMenu(
              status: detail.libraryStatus,
              onStatus: (status) => runTracking(context, () => controller.setStatus(status)),
              onRemove: () => runTracking(context, controller.removeFromLibrary),
            ),
            if (isMovie)
              FilterChip(
                label: const Text('Watched'),
                selected: detail.libraryStatus == WatchStatus.completed,
                onSelected: (watched) => runTracking(context, () => controller.setAllWatched(watched: watched)),
              )
            else if (detail.seasons.isNotEmpty)
              TextButton.icon(
                icon: Icon(detail.allWatched ? Icons.remove_done : Icons.done_all),
                label: Text(detail.allWatched ? 'Mark all unwatched' : 'Mark all watched'),
                onPressed: () => runTracking(context, () => controller.setAllWatched(watched: !detail.allWatched)),
              ),
          ],
        ),
        if (!isMovie) ...[
          const SizedBox(height: 24),
          Text('Seasons', style: textTheme.titleMedium),
          if (detail.seasons.isEmpty) const Text('No seasons yet'),
          for (final season in detail.seasons)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Checkbox(
                tristate: true,
                // Partly watched seasons show the "mixed" state; tapping always marks the whole season.
                value: season.fullyWatched ? true : (season.watchedCount > 0 ? null : false),
                onChanged: season.episodeCount == 0
                    ? null
                    : (_) => runTracking(
                        context, () => controller.setSeasonWatched(season, watched: !season.fullyWatched)),
              ),
              title: Text(season.displayName),
              subtitle: Text(_seasonProgress(season)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SeasonEpisodesPage(
                  titleId: title.id,
                  seasonNumber: season.seasonNumber,
                  seasonName: season.displayName,
                ),
              )),
            ),
        ],
        if (title.posterUrl != null) const TmdbAttribution(),
      ],
    );
  }

  static String _seasonProgress(SeasonSummary season) {
    if (season.watchedCount == 0) {
      return season.episodeCount == 1 ? '1 episode' : '${season.episodeCount} episodes';
    }
    return '${season.watchedCount} of ${season.episodeCount} watched';
  }
}

class _StatusMenu extends StatelessWidget {
  const _StatusMenu({required this.status, required this.onStatus, required this.onRemove});

  static const _remove = 'remove';

  final WatchStatus? status;
  final ValueChanged<WatchStatus> onStatus;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Library status',
      onSelected: (value) => value == _remove ? onRemove() : onStatus(WatchStatus.values.byName(value)),
      itemBuilder: (_) => [
        for (final s in WatchStatus.values)
          CheckedPopupMenuItem(value: s.name, checked: s == status, child: Text(s.label)),
        if (status != null) const PopupMenuItem(value: _remove, child: Text('Remove from library')),
      ],
      child: Chip(
        avatar: Icon(status == null ? Icons.add : Icons.bookmark),
        label: Text(status?.label ?? 'Add to library'),
      ),
    );
  }
}
