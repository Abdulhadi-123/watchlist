import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/title/media_title.dart';
import '../../domain/title/title_query.dart';

/// Filter chips above the catalog list: type, genre, year and sort order.
class CatalogFilterBar extends ConsumerWidget {
  const CatalogFilterBar({super.key});

  static const _anyGenre = '';
  static const _anyYear = 0;
  static const _firstYear = 1900;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(catalogFilterProvider);
    final controller = ref.read(catalogFilterProvider.notifier);
    final searching = ref.watch(searchQueryProvider).isNotEmpty;
    final genres = ref.watch(genresProvider).value ?? const <String>[];
    final sort =
        filters.sort == null ||
            (filters.sort == TitleSort.relevance && !searching)
        ? (searching ? TitleSort.relevance : TitleSort.name)
        : filters.sort!;
    final currentYear = DateTime.now().year;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          for (final (kind, label) in const [
            (null, 'All'),
            (TitleKind.movie, 'Movies'),
            (TitleKind.show, 'Shows'),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: filters.kind == kind,
                onSelected: (_) => controller.setKind(kind),
              ),
            ),
          _MenuChip<String>(
            label: filters.genre ?? 'Genre',
            tooltip: 'Filter by genre',
            selected: filters.genre != null,
            items: [
              const PopupMenuItem(value: _anyGenre, child: Text('Any genre')),
              for (final genre in genres)
                PopupMenuItem(value: genre, child: Text(genre)),
            ],
            onSelected: (genre) =>
                controller.setGenre(genre == _anyGenre ? null : genre),
          ),
          _MenuChip<int>(
            label: filters.year?.toString() ?? 'Year',
            tooltip: 'Filter by year',
            selected: filters.year != null,
            items: [
              const PopupMenuItem(value: _anyYear, child: Text('Any year')),
              for (var year = currentYear + 1; year >= _firstYear; year--)
                PopupMenuItem(value: year, child: Text('$year')),
            ],
            onSelected: (year) =>
                controller.setYear(year == _anyYear ? null : year),
          ),
          _MenuChip<TitleSort>(
            label: 'Sort: ${sort.label}',
            tooltip: 'Sort order',
            selected: false,
            icon: Icons.sort,
            items: [
              for (final option in TitleSort.values)
                if (option != TitleSort.relevance || searching)
                  CheckedPopupMenuItem(
                    value: option,
                    checked: option == sort,
                    child: Text(option.label),
                  ),
            ],
            onSelected: controller.setSort,
          ),
          if (filters.hasFilters)
            TextButton(
              onPressed: controller.clearFilters,
              child: const Text('Clear filters'),
            ),
        ],
      ),
    );
  }
}

/// A chip that opens a menu. Menu values must be non-null: a null result means the menu was dismissed.
class _MenuChip<T extends Object> extends StatelessWidget {
  const _MenuChip({
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.items,
    required this.onSelected,
    this.icon = Icons.arrow_drop_down,
  });

  final String label;
  final String tooltip;
  final bool selected;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PopupMenuButton<T>(
        tooltip: tooltip,
        itemBuilder: (_) => items,
        onSelected: onSelected,
        child: Chip(
          label: Text(label),
          avatar: Icon(icon, size: 18),
          backgroundColor: selected ? colors.secondaryContainer : null,
        ),
      ),
    );
  }
}
