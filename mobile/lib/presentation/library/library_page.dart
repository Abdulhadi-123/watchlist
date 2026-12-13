import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../domain/library/library_entry.dart';
import '../../domain/library/watch_status.dart';
import '../common/poster.dart';
import '../title/title_detail_page.dart';

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final option in <WatchStatus?>[null, ...WatchStatus.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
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
                  return Center(
                    child: Text(_filter == null
                        ? 'Your library is empty. Open a title to add it.'
                        : 'Nothing in ${_filter!.label}'),
                  );
                }
                return ListView.builder(
                  itemCount: visible.length,
                  itemBuilder: (context, index) => _LibraryTile(entry: visible[index]),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Could not load your library: $error')),
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({required this.entry});

  final LibraryEntry entry;

  @override
  Widget build(BuildContext context) {
    final progress = entry.progress;
    return ListTile(
      leading: Poster(url: entry.title.posterUrl),
      title: Text(entry.title.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(progress == null
              ? entry.status.label
              : '${entry.status.label} · ${entry.watchedEpisodes}/${entry.totalEpisodes} episodes'),
          if (progress != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: LinearProgressIndicator(value: progress),
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TitleDetailPage(titleId: entry.title.id, titleName: entry.title.name),
      )),
    );
  }
}
