import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/catalog/catalog_controller.dart';
import '../../core/providers.dart';
import '../../domain/title/media_title.dart';
import '../common/poster.dart';
import '../discover/discover_results.dart';
import '../health/health_page.dart';
import 'catalog_filter_bar.dart';
import 'title_detail_page.dart';

/// Browse tab: our catalog with filters and endless scrolling. While searching, catalog matches come first and TMDB
/// results follow.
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
        title: const Text('TV Time'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(sessionControllerProvider.notifier).signOut(),
          ),
          IconButton(
            tooltip: 'Backend health',
            icon: const Icon(Icons.monitor_heart_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HealthPage()),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search your catalog and TMDB',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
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
      floatingActionButton: _searching
          ? null
          : FloatingActionButton(
              tooltip: 'Reload',
              onPressed: () {
                ref.invalidate(titlesProvider);
                ref.invalidate(genresProvider);
              },
              child: const Icon(Icons.refresh),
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
        if (searching) const _SectionHeader('In your catalog'),
        ...catalog.when(
          data: (list) => [
            if (list.items.isEmpty)
              _MessageSliver(searching
                  ? 'No matches in your catalog'
                  : filtered
                      ? 'No titles match these filters'
                      : 'No titles yet. Search above to add some.')
            else
              // The load-more row is the list's last item: SliverList builds items lazily, so it is only built (and
              // only fetches the next page) once the user scrolls near the end. A SliverToBoxAdapter would build it
              // right away and load every page in a row.
              SliverList.builder(
                itemCount: list.items.length + (list.hasMore ? 1 : 0),
                itemBuilder: (context, index) =>
                    index < list.items.length ? _TitleTile(title: list.items[index]) : _LoadMore(list: list),
              ),
          ],
          loading: () => const [
            SliverToBoxAdapter(
              child: Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
            ),
          ],
          error: (error, _) => [_MessageSliver('Could not load titles: $error')],
        ),
        if (searching) ...const [
          _SectionHeader('More from TMDB'),
          SliverToBoxAdapter(child: DiscoverResults()),
        ],
      ],
    );
  }
}

/// The last row of the list; building it asks for the next page (endless scrolling). After a failure it shows a
/// retry button instead.
class _LoadMore extends ConsumerWidget {
  const _LoadMore({required this.list});

  final CatalogList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(titlesProvider.notifier);
    if (list.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: TextButton.icon(
            onPressed: controller.loadMore,
            icon: const Icon(Icons.refresh),
            label: const Text('Could not load more. Retry'),
          ),
        ),
      );
    }
    if (!list.loadingMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadMore());
    }
    return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      ),
    );
  }
}

class _MessageSliver extends StatelessWidget {
  const _MessageSliver(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(padding: const EdgeInsets.all(16), child: Center(child: Text(text))),
    );
  }
}

class _TitleTile extends StatelessWidget {
  const _TitleTile({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context) {
    final year = title.releaseDate?.year;
    return ListTile(
      leading: Poster(url: title.posterUrl),
      title: Text(title.name),
      subtitle: Text(year == null ? title.kind.label : '${title.kind.label} · $year'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TitleDetailPage(titleId: title.id, titleName: title.name),
      )),
    );
  }
}
