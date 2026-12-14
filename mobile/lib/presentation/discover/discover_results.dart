import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/discover/discover_result.dart';
import '../../domain/title/media_title.dart';
import '../common/poster.dart';
import '../common/tmdb_attribution.dart';
import '../title/title_detail_page.dart';

/// TMDB search results, as a non-scrolling section of the Browse list. Tapping a result imports it (if needed) and
/// opens the usual title page.
class DiscoverResults extends ConsumerStatefulWidget {
  const DiscoverResults({super.key});

  @override
  ConsumerState<DiscoverResults> createState() => _DiscoverResultsState();
}

class _DiscoverResultsState extends ConsumerState<DiscoverResults> {
  // Results being imported right now; their tiles show a spinner and ignore taps.
  final Set<String> _importing = {};

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(discoverResultsProvider);
    final query = ref.watch(searchQueryProvider);
    return results.when(
      data: (items) {
        if (items.isEmpty) {
          return _message(query.length < 2 ? 'Keep typing to search TMDB' : 'No results for "$query"');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final result in items) _tile(result),
            const TmdbAttribution(),
          ],
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => _message('Search failed: $error'),
    );
  }

  Widget _message(String text) => Padding(padding: const EdgeInsets.all(16), child: Center(child: Text(text)));

  Widget _tile(DiscoverResult result) {
    final importing = _importing.contains(result.key);
    final year = result.releaseDate?.year;
    return ListTile(
      leading: Poster(url: result.posterUrl),
      title: Text(result.name),
      subtitle: Text([result.kind.label, ?year?.toString(), if (result.imported) 'In catalog'].join(' · ')),
      trailing: importing
          ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(result.imported ? Icons.chevron_right : Icons.add_circle_outline),
      enabled: !importing,
      onTap: () => _open(result),
    );
  }

  Future<void> _open(DiscoverResult result) async {
    final existingId = result.titleId;
    final imported = existingId == null ? await _import(result) : null;
    if (!mounted || (existingId == null && imported == null)) {
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TitleDetailPage(titleId: existingId ?? imported!.id, titleName: imported?.name ?? result.name),
    ));
  }

  /// Returns the imported title, or null after showing an error.
  Future<MediaTitle?> _import(DiscoverResult result) async {
    setState(() => _importing.add(result.key));
    try {
      final title = await ref.read(discoverRepositoryProvider).importTitle(result.kind, result.tmdbId);
      // The catalog list, its genres and the "In catalog" marks are now out of date.
      ref.invalidate(titlesProvider);
      ref.invalidate(genresProvider);
      ref.invalidate(discoverResultsProvider);
      return title;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not add ${result.name}: $error')));
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _importing.remove(result.key));
      }
    }
  }
}
