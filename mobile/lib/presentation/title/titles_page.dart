import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../domain/title/media_title.dart';
import '../common/poster.dart';
import '../discover/discover_results.dart';
import '../health/health_page.dart';
import 'title_detail_page.dart';

/// Browse tab: our catalog, or TMDB search results while the search field has text.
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
                hintText: 'Search movies and shows on TMDB',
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
          Expanded(child: _searching ? const DiscoverResults() : const _Catalog()),
        ],
      ),
      floatingActionButton: _searching
          ? null
          : FloatingActionButton(
              tooltip: 'Reload',
              onPressed: () => ref.invalidate(titlesProvider),
              child: const Icon(Icons.refresh),
            ),
    );
  }
}

class _Catalog extends ConsumerWidget {
  const _Catalog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(titlesProvider).when(
          data: (items) => items.isEmpty
              ? const Center(child: Text('No titles yet. Search above to add some.'))
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) => _TitleTile(title: items[index]),
                ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Could not load titles: $error')),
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
