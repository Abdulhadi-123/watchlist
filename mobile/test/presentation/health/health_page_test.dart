import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/health/health_repository.dart';
import 'package:tv_time_mobile/presentation/health/health_page.dart';

class MockHealthRepository extends Mock implements HealthRepository {}

void main() {
  testWidgets('shows backend status when the repository succeeds', (tester) async {
    final repo = MockHealthRepository();
    when(() => repo.fetchStatus()).thenAnswer((_) async => 'UP');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [healthRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: HealthPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Backend status: UP'), findsOneWidget);
  });

  testWidgets('shows an error message when the backend is unreachable', (tester) async {
    final repo = MockHealthRepository();
    when(() => repo.fetchStatus()).thenThrow(Exception('connection refused'));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [healthRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: HealthPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Backend unreachable'), findsOneWidget);
  });
}
