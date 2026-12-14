import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/discover/discover_result.dart';
import '../../domain/title/media_title.dart';
import '../common/poster_card.dart';
import '../common/state_views.dart';
import '../common/tmdb_attribution.dart';
import '../theme/app_tokens.dart';
import '../title/title_detail_page.dart';

/// TMDB search results, as a non-scrolling poster grid inside the Browse list. Tapping a result imports it (if
/// needed) and opens the usual title page.
class DiscoverResults extends ConsumerStatefulWidget {
  const DiscoverResults({super.key});

  @override
  ConsumerState<DiscoverResults> createState() => _DiscoverResultsState();
}

class _DiscoverResultsState extends ConsumerState<DiscoverResults> {
  // Results being imported right now; their cards show a spinner and ignore taps.
  final Set<String> _importing = {};

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(discoverResultsProvider);
    final query = ref.watch(searchQueryProvider);
    return results.when(
      data: (items) {
        if (items.isEmpty) {
          return MessageView(
            icon: Icons.travel_explore,
            message: query.length < 2 ? 'Keep typing to search TMDB' : 'No results for "$query"',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: PosterWrap(children: [for (final item in items) _card(item)]),
            ),
            const TmdbAttribution(),
          ],
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => MessageView(icon: Icons.cloud_off, message: 'Search failed: $error'),
    );
  }

  Widget _card(DiscoverResult result) {
    final year = result.releaseDate?.year;
    return PosterCard(
      title: result.name,
      subtitle: [result.kind.label, ?year?.toString(), if (result.imported) 'In catalog'].join(' · '),
      posterUrl: result.posterUrl,
      busy: _importing.contains(result.key),
      badge: result.imported ? null : const _AddBadge(),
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

/// Marks TMDB results that are not in our catalog yet: tapping adds them.
class _AddBadge extends StatelessWidget {
  const _AddBadge();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xs),
        child: Icon(Icons.add, size: 16, color: AppColors.onAccent),
      ),
    );
  }
}
