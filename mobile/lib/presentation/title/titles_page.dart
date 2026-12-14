import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/catalog/catalog_controller.dart';
import '../../core/providers.dart';
import '../../domain/title/media_title.dart';
import '../common/brand_title.dart';
import '../common/poster_card.dart';
import '../common/section_header.dart';
import '../common/state_views.dart';
import '../discover/discover_results.dart';
import '../health/health_page.dart';
import '../theme/app_tokens.dart';
import 'catalog_filter_bar.dart';
import 'title_detail_page.dart';

/// Browse tab: our catalog as a poster grid with filters and endless scrolling. While searching, catalog matches
/// come first and TMDB results follow.
class TitlesPage extends ConsumerStatefulWidget {
  const TitlesPage({super.key});

  @override
  ConsumerState<TitlesPage> createState() => _TitlesPageState();
}

class _TitlesPageState extends ConsumerState<TitlesPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _searching => _search.text.trim().isNotEmpty;

  void _clearSearch() {
    _search.clear();
    ref.read(searchQueryProvider.notifier).update('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const BrandTitle(),
        actions: [
          IconButton(
            tooltip: 'Reload',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(titlesProvider);
              ref.invalidate(genresProvider);
            },
          ),
          IconButton(
            tooltip: 'Backend health',
            icon: const Icon(Icons.monitor_heart_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HealthPage()),
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(sessionControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search your catalog and TMDB',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searching
                    ? IconButton(tooltip: 'Clear search', icon: const Icon(Icons.clear), onPressed: _clearSearch)
                    : null,
              ),
              onChanged: (text) {
                ref.read(searchQueryProvider.notifier).update(text);
                setState(() {});
              },
              onSubmitted: (text) => ref.read(searchQueryProvider.notifier).submit(text),
            ),
          ),
          const CatalogFilterBar(),
          Expanded(child: _Results(searching: _searching)),
        ],
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this.searching});

  final bool searching;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(titlesProvider);
    final filtered = ref.watch(catalogFilterProvider).hasFilters;
    return CustomScrollView(
      slivers: [
        if (searching) const SliverToBoxAdapter(child: SectionHeader('In your catalog')),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
          sliver: catalog.when(
            data: (list) => list.items.isEmpty
                ? SliverToBoxAdapter(
                    child: MessageView(
                      icon: searching || filtered ? Icons.search_off : Icons.movie_filter_outlined,
                      message: searching
                          ? 'No matches in your catalog'
                          : filtered
                              ? 'No titles match these filters'
                              : 'No titles yet. Search above to add some.',
                    ),
                  )
                // The load-more cell is the grid's last item: SliverGrid builds items lazily, so it is only built
                // (and only fetches the next page) once the user scrolls near the end. A SliverToBoxAdapter would
                // build it right away and load every page in a row.
                : SliverGrid.builder(
                    gridDelegate: PosterCard.gridDelegate,
                    itemCount: list.items.length + (list.hasMore ? 1 : 0),
                    itemBuilder: (context, index) =>
                        index < list.items.length ? _TitleCard(title: list.items[index]) : _LoadMore(list: list),
                  ),
            loading: () => const SkeletonPosterGrid(),
            error: (error, _) => SliverToBoxAdapter(
              child: MessageView(icon: Icons.cloud_off, message: 'Could not load titles: $error'),
            ),
          ),
        ),
        if (searching) ...const [
          SliverToBoxAdapter(child: SectionHeader('More from TMDB')),
          SliverToBoxAdapter(child: DiscoverResults()),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
      ],
    );
  }
}

/// The last grid cell; building it asks for the next page (endless scrolling). After a failure it shows a retry
/// button instead.
class _LoadMore extends ConsumerWidget {
  const _LoadMore({required this.list});

  final CatalogList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(titlesProvider.notifier);
    if (list.loadMoreError != null) {
      return Center(
        child: TextButton.icon(
          onPressed: controller.loadMore,
          icon: const Icon(Icons.refresh),
          label: const Text('Could not load more. Retry', textAlign: TextAlign.center),
        ),
      );
    }
    if (!list.loadingMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadMore());
    }
    return const Center(child: CircularProgressIndicator());
  }
}

class _TitleCard extends StatelessWidget {
  const _TitleCard({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context) {
    final year = title.releaseDate?.year;
    return PosterCard(
      title: title.name,
      subtitle: year == null ? title.kind.label : '${title.kind.label} · $year',
      posterUrl: title.posterUrl,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TitleDetailPage(titleId: title.id, titleName: title.name),
      )),
    );
  }
}
