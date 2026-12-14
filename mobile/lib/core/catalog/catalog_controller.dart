import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/title/media_title.dart';
import '../../domain/title/title_query.dart';
import '../providers.dart';

/// The catalog titles loaded so far for the current search and filters.
class CatalogList {
  const CatalogList({
    required this.items,
    required this.totalItems,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<MediaTitle> items;
  final int totalItems;
  final bool hasMore;
  final bool loadingMore;

  /// Set when loading the next page failed; the loaded items stay visible.
  final Object? loadMoreError;
}

/// Filter chips state (kind, genre, year, sort). The search text lives in [searchQueryProvider].
class CatalogFilterController extends Notifier<TitleQuery> {
  @override
  TitleQuery build() => const TitleQuery();

  void setKind(TitleKind? kind) => state = state.withKind(kind);

  void setGenre(String? genre) => state = state.withGenre(genre);

  void setYear(int? year) => state = state.withYear(year);

  void setSort(TitleSort? sort) => state = state.withSort(sort);

  void clearFilters() => state = TitleQuery(sort: state.sort);
}

/// Pagination: [build] loads page 0 and reruns from scratch whenever the search text or a filter changes;
/// [loadMore] appends the next page. A page that arrives after the filters changed belongs to the old list and is
/// dropped (the generation counter tells them apart).
class CatalogController extends AsyncNotifier<CatalogList> {
  TitleQuery _query = const TitleQuery();
  int _page = 0;
  int _generation = 0;

  @override
  Future<CatalogList> build() async {
    final text = ref.watch(searchQueryProvider);
    _query = ref
        .watch(catalogFilterProvider)
        .withText(text.isEmpty ? null : text);
    _page = 0;
    _generation++;
    final first = await ref.watch(titleRepositoryProvider).fetchTitles(_query);
    return CatalogList(
      items: first.items,
      totalItems: first.totalItems,
      hasMore: first.hasMore,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    final generation = _generation;
    state = AsyncData(
      CatalogList(
        items: current.items,
        totalItems: current.totalItems,
        hasMore: true,
        loadingMore: true,
      ),
    );
    try {
      final next = await ref
          .read(titleRepositoryProvider)
          .fetchTitles(_query, page: _page + 1);
      if (generation != _generation) {
        return;
      }
      _page = next.page;
      state = AsyncData(
        CatalogList(
          items: [...current.items, ...next.items],
          totalItems: next.totalItems,
          hasMore: next.hasMore,
        ),
      );
    } catch (error) {
      if (generation != _generation) {
        return;
      }
      state = AsyncData(
        CatalogList(
          items: current.items,
          totalItems: current.totalItems,
          hasMore: true,
          loadMoreError: error,
        ),
      );
    }
  }
}
