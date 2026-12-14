import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/title/catalog_exception.dart';
import '../../domain/title/title_detail.dart';
import '../common/progress_bar.dart';
import '../common/state_views.dart';
import '../library/tracking_feedback.dart';
import '../theme/app_tokens.dart';
import '../theme/tv_colors.dart';

class SeasonEpisodesPage extends ConsumerWidget {
  const SeasonEpisodesPage({
    super.key,
    required this.titleId,
    required this.seasonNumber,
    required this.seasonName,
  });

  final int titleId;
  final int seasonNumber;
  final String seasonName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = episodesProvider((titleId: titleId, seasonNumber: seasonNumber));
    final episodes = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(seasonName)),
      body: episodes.when(
        data: (items) {
          if (items.isEmpty) {
            return const MessageView(icon: Icons.tv_off_outlined, message: 'No episodes yet');
          }
          final watched = items.where((e) => e.watched).length;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppBreakpoints.maxContentWidth),
              child: ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: items.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _Progress(watched: watched, total: items.length);
                  }
                  final episode = items[index - 1];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _EpisodeCard(
                      episode: episode,
                      onWatched: (value) =>
                          runTracking(context, () => ref.read(provider.notifier).setWatched(episode, watched: value)),
                    ),
                  );
                },
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => MessageView(
          icon: Icons.error_outline,
          message: error is CatalogNotFoundException ? 'This season no longer exists' : 'Could not load episodes: $error',
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.watched, required this.total});

  final int watched;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$watched/$total watched', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          ProgressBar(value: watched / total, color: watched == total ? context.tvColors.completed : null),
        ],
      ),
    );
  }
}

class _EpisodeCard extends StatelessWidget {
  const _EpisodeCard({required this.episode, required this.onWatched});

  final Episode episode;
  final ValueChanged<bool> onWatched;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (episode.airDate != null) _isoDate(episode.airDate!),
      if (episode.runtimeMinutes != null) '${episode.runtimeMinutes} min',
    ];
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: episode.watched ? colors.secondaryContainer : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            '${episode.episodeNumber}',
            style: TextStyle(fontWeight: FontWeight.w700, color: episode.watched ? colors.primary : null),
          ),
        ),
        title: Text(episode.name),
        subtitle: details.isEmpty ? null : Text(details.join(' · ')),
        trailing: Checkbox(value: episode.watched, onChanged: (value) => onWatched(value ?? false)),
      ),
    );
  }

  static String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
