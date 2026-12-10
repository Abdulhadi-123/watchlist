import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/title/catalog_exception.dart';
import '../../domain/title/media_title.dart';
import '../../domain/title/title_detail.dart';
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

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail});

  final TitleDetail detail;

  @override
  Widget build(BuildContext context) {
    final title = detail.title;
    final isMovie = title.kind == TitleKind.movie;
    final year = title.releaseDate?.year;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(year == null ? (isMovie ? 'Movie' : 'Show') : '${isMovie ? 'Movie' : 'Show'} · $year',
            style: textTheme.labelLarge),
        if (title.overview != null) ...[
          const SizedBox(height: 8),
          Text(title.overview!, style: textTheme.bodyMedium),
        ],
        if (!isMovie) ...[
          const SizedBox(height: 24),
          Text('Seasons', style: textTheme.titleMedium),
          if (detail.seasons.isEmpty) const Text('No seasons yet'),
          for (final season in detail.seasons)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(season.displayName),
              subtitle: Text(season.episodeCount == 1 ? '1 episode' : '${season.episodeCount} episodes'),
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
      ],
    );
  }
}
