import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

class HealthPage extends ConsumerWidget {
  const HealthPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(backendHealthProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('TV Time')),
      body: Center(
        child: health.when(
          data: (status) => Text('Backend status: $status'),
          loading: () => const CircularProgressIndicator(),
          error: (error, _) => Text('Backend unreachable: $error'),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Retry',
        onPressed: () => ref.invalidate(backendHealthProvider),
        child: const Icon(Icons.refresh),
      ),
    );
  }
}
