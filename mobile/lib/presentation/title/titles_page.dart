import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../domain/title/media_title.dart';
import '../health/health_page.dart';
import 'title_detail_page.dart';

class TitlesPage extends ConsumerWidget {
  const TitlesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titles = ref.watch(titlesProvider);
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
      body: titles.when(
        data: (items) => items.isEmpty
            ? const Center(child: Text('No titles yet'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) => _TitleTile(title: items[index]),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Could not load titles: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Reload',
        onPressed: () => ref.invalidate(titlesProvider),
        child: const Icon(Icons.refresh),
      ),
    );
  }
}

class _TitleTile extends StatelessWidget {
  const _TitleTile({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context) {
    final year = title.releaseDate?.year;
    final kindLabel = title.kind == TitleKind.movie ? 'Movie' : 'Show';
    return ListTile(
      title: Text(title.name),
      subtitle: Text(year == null ? kindLabel : '$kindLabel · $year'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => TitleDetailPage(titleId: title.id, titleName: title.name),
      )),
    );
  }
}
