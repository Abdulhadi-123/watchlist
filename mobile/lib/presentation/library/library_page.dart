import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/library/library_entry.dart';
import '../../domain/library/watch_status.dart';
import '../../domain/title/media_title.dart';
import '../common/poster_card.dart';
import '../common/section_header.dart';
import '../common/state_views.dart';
import '../common/status_badge.dart';
import '../theme/app_tokens.dart';
import '../title/title_detail_page.dart';

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  /// Order of the status groups when showing everything: what you are watching comes first.
  static const groupOrder = [WatchStatus.watching, WatchStatus.watchlist, WatchStatus.completed, WatchStatus.dropped];

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  // Pure view state (which chip is selected), so it lives in the widget, not in a provider.
  WatchStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Library'),
        actions: [
          IconButton(
            tooltip: 'Reload',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(libraryProvider),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            child: Row(
              children: [
                for (final option in <WatchStatus?>[null, ...WatchStatus.values])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(option?.label ?? 'All'),
                      selected: _filter == option,
                      onSelected: (_) => setState(() => _filter = option),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: library.when(
              data: (entries) {
                final visible = _filter == null ? entries : entries.where((e) => e.status == _filter).toList();
                if (visible.isEmpty) {
                  return MessageView(
                    icon: Icons.video_library_outlined,
                    message: _filter == null
                        ? 'Your library is empty. Open a title to add it.'
                        : 'Nothing in ${_filter!.label}',
                  );
                }
                return CustomScrollView(
                  slivers: [
                    if (_filter != null)
                      _grid(visible)
                    else
                      for (final status in LibraryPage.groupOrder)
                        if (visible.any((e) => e.status == status)) ...[
                          SliverToBoxAdapter(
                            child: SectionHeader(
                              status.label,
                              trailing: Text('${visible.where((e) => e.status == status).length}'),
                            ),
                          ),
                          _grid(visible.where((e) => e.status == status).toList()),
                        ],
                    const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
                  ],
                );
              },
              loading: () => const CustomScrollView(
                slivers: [
                  SliverPadding(padding: EdgeInsets.all(AppSpacing.lg), sliver: SkeletonPosterGrid(count: 6)),
                ],
              ),
              error: (error, _) =>
                  MessageView(icon: Icons.cloud_off, message: 'Could not load your library: $error'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid(List<LibraryEntry> entries) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        sliver: SliverGrid.builder(
          gridDelegate: PosterCard.gridDelegate,
          itemCount: entries.length,
          itemBuilder: (context, index) => _LibraryCard(entry: entries[index]),
        ),
      );
}

class _LibraryCard extends StatelessWidget {
  const _LibraryCard({required this.entry});

  final LibraryEntry entry;

  @override
  Widget build(BuildContext context) {
    final title = entry.title;
    final year = title.releaseDate?.year;
    return PosterCard(
      title: title.name,
      subtitle: entry.progress == null
          ? (year == null ? title.kind.label : '${title.kind.label} · $year')
          : '${entry.watchedEpisodes}/${entry.totalEpisodes} episodes',
      posterUrl: title.posterUrl,
      badge: StatusBadge(status: entry.status),
      progress: entry.progress,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TitleDetailPage(titleId: title.id, titleName: title.name),
      )),
    );
  }
}
