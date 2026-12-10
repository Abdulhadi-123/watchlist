import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/title/catalog_exception.dart';
import '../../domain/title/title_detail.dart';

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
    final episodes = ref.watch(episodesProvider((titleId: titleId, seasonNumber: seasonNumber)));
    return Scaffold(
      appBar: AppBar(title: Text(seasonName)),
      body: episodes.when(
        data: (items) => items.isEmpty
            ? const Center(child: Text('No episodes yet'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) => _EpisodeTile(episode: items[index]),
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
  const _EpisodeTile({required this.episode});

  final Episode episode;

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
    );
  }

  static String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
