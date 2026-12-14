import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/library/title_detail_controller.dart';
import '../../core/providers.dart';
import '../../domain/library/watch_status.dart';
import '../../domain/title/catalog_exception.dart';
import '../../domain/title/media_title.dart';
import '../../domain/title/title_detail.dart';
import '../common/poster.dart';
import '../common/progress_bar.dart';
import '../common/section_header.dart';
import '../common/state_views.dart';
import '../common/tmdb_attribution.dart';
import '../library/tracking_feedback.dart';
import '../theme/app_tokens.dart';
import '../theme/tv_colors.dart';
import 'season_episodes_page.dart';

class TitleDetailPage extends ConsumerWidget {
  const TitleDetailPage({super.key, required this.titleId, required this.titleName});

  final int titleId;

  /// Known from the list screen, so the app bar is filled in while the detail loads.
  final String titleName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(titleDetailProvider(titleId));
    return detail.when(
      data: (d) => Scaffold(body: _DetailBody(detail: d)),
      loading: () => Scaffold(
        appBar: AppBar(title: Text(titleName)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: Text(titleName)),
        body: MessageView(
          icon: Icons.error_outline,
          message: error is CatalogNotFoundException ? 'This title no longer exists' : 'Could not load title: $error',
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.detail});

  static const _bannerHeight = 240.0;

  final TitleDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = detail.title;
    final controller = ref.read(titleDetailProvider(title.id).notifier);
    final isMovie = title.kind == TitleKind.movie;
    final year = title.releaseDate?.year;
    final textTheme = Theme.of(context).textTheme;
    final muted = context.tvColors.mutedText;
    final hasTmdbImages = title.posterUrl != null || detail.backdropUrl != null;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: _bannerHeight,
          title: Text(title.name),
          flexibleSpace: FlexibleSpaceBar(background: _Backdrop(url: detail.backdropUrl)),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppBreakpoints.maxContentWidth),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Poster(url: title.posterUrl, width: 120),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(year == null ? title.kind.label : '${title.kind.label} · $year',
                                  style: textTheme.labelLarge?.copyWith(color: muted)),
                              if (detail.genres.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    for (final genre in detail.genres)
                                      Chip(label: Text(genre), visualDensity: VisualDensity.compact),
                                  ],
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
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
                                      onSelected: (watched) =>
                                          runTracking(context, () => controller.setAllWatched(watched: watched)),
                                    )
                                  else if (detail.seasons.isNotEmpty)
                                    OutlinedButton.icon(
                                      icon: Icon(detail.allWatched ? Icons.remove_done : Icons.done_all),
                                      label: Text(detail.allWatched ? 'Mark all unwatched' : 'Mark all watched'),
                                      onPressed: () => runTracking(
                                          context, () => controller.setAllWatched(watched: !detail.allWatched)),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (title.overview != null) ...[
                      const SizedBox(height: AppSpacing.xl),
                      Text(title.overview!, style: textTheme.bodyLarge?.copyWith(color: muted, height: 1.5)),
                    ],
                    if (!isMovie) ...[
                      const SectionHeader('Seasons', padding: EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.md)),
                      if (detail.seasons.isEmpty) Text('No seasons yet', style: TextStyle(color: muted)),
                      for (final season in detail.seasons)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _SeasonCard(titleId: title.id, season: season, controller: controller),
                        ),
                    ],
                    if (hasTmdbImages) const TmdbAttribution(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The banner: TMDB's backdrop (or a plain gradient), fading into the page background so the text below stays
/// readable, with a darker top edge behind the app bar buttons.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final scrim = context.tvColors.scrim;
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accentContainer, scrim],
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (url == null)
          fallback
        else
          Image.network(url!, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, 0.35, 1],
              colors: [scrim.withValues(alpha: 0.7), scrim.withValues(alpha: 0.1), scrim],
            ),
          ),
        ),
      ],
    );
  }
}

class _SeasonCard extends StatelessWidget {
  const _SeasonCard({required this.titleId, required this.season, required this.controller});

  final int titleId;
  final SeasonSummary season;
  final TitleDetailController controller;

  @override
  Widget build(BuildContext context) {
    final progress = season.episodeCount == 0 ? 0.0 : season.watchedCount / season.episodeCount;
    return Card(
      child: ListTile(
        leading: Checkbox(
          tristate: true,
          // Partly watched seasons show the "mixed" state; tapping always marks the whole season.
          value: season.fullyWatched ? true : (season.watchedCount > 0 ? null : false),
          onChanged: season.episodeCount == 0
              ? null
              : (_) => runTracking(context, () => controller.setSeasonWatched(season, watched: !season.fullyWatched)),
        ),
        title: Text(season.displayName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_progressText(season)),
            if (season.watchedCount > 0)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: ProgressBar(value: progress, color: season.fullyWatched ? context.tvColors.completed : null),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => SeasonEpisodesPage(
            titleId: titleId,
            seasonNumber: season.seasonNumber,
            seasonName: season.displayName,
          ),
        )),
      ),
    );
  }

  static String _progressText(SeasonSummary season) {
    if (season.watchedCount == 0) {
      return season.episodeCount == 1 ? '1 episode' : '${season.episodeCount} episodes';
    }
    return '${season.watchedCount} of ${season.episodeCount} watched';
  }
}

/// The library status button: "Add to library" in the accent color, or the current status in its own color.
class _StatusMenu extends StatelessWidget {
  const _StatusMenu({required this.status, required this.onStatus, required this.onRemove});

  static const _remove = 'remove';

  final WatchStatus? status;
  final ValueChanged<WatchStatus> onStatus;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final color = status == null ? AppColors.accent : context.tvColors.status(status!);
    return PopupMenuButton<String>(
      tooltip: 'Library status',
      onSelected: (value) => value == _remove ? onRemove() : onStatus(WatchStatus.values.byName(value)),
      itemBuilder: (_) => [
        for (final s in WatchStatus.values)
          CheckedPopupMenuItem(value: s.name, checked: s == status, child: Text(s.label)),
        if (status != null) const PopupMenuItem(value: _remove, child: Text('Remove from library')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(status == null ? Icons.add : Icons.bookmark, size: 18, color: AppColors.onAccent),
            const SizedBox(width: AppSpacing.xs),
            Text(
              status?.label ?? 'Add to library',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.onAccent),
            ),
            const Icon(Icons.arrow_drop_down, size: 18, color: AppColors.onAccent),
          ],
        ),
      ),
    );
  }
}
