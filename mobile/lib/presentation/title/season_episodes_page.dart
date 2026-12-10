import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/title/catalog_exception.dart';
import '../../domain/title/title_detail.dart';
import '../library/tracking_feedback.dart';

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
        data: (items) => items.isEmpty
            ? const Center(child: Text('No episodes yet'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) => _EpisodeTile(
                  episode: items[index],
                  onWatched: (watched) =>
                      runTracking(context, () => ref.read(provider.notifier).setWatched(items[index], watched: watched)),
                ),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text(error is CatalogNotFoundException
              ? 'This season no longer exists'
              : 'Could not load episodes: $error'),
        ),
      ),
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({required this.episode, required this.onWatched});

  final Episode episode;
  final ValueChanged<bool> onWatched;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (episode.airDate != null) _isoDate(episode.airDate!),
      if (episode.runtimeMinutes != null) '${episode.runtimeMinutes} min',
    ];
    return ListTile(
      leading: CircleAvatar(child: Text('${episode.episodeNumber}')),
      title: Text(episode.name),
      subtitle: details.isEmpty ? null : Text(details.join(' · ')),
      trailing: Checkbox(value: episode.watched, onChanged: (value) => onWatched(value ?? false)),
    );
  }

  static String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
