import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';
import 'package:tv_time_mobile/presentation/title/titles_page.dart';

class MockTitleRepository extends Mock implements TitleRepository {}

void main() {
  Widget appWith(TitleRepository repo) => ProviderScope(
        overrides: [titleRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: TitlesPage()),
      );

  testWidgets('lists titles with kind and year', (tester) async {
    final repo = MockTitleRepository();
    when(() => repo.fetchTitles()).thenAnswer((_) async => [
          MediaTitle(id: 1, kind: TitleKind.show, name: 'Breaking Bad', releaseDate: DateTime(2008)),
          const MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception'),
        ]);

    await tester.pumpWidget(appWith(repo));
    await tester.pumpAndSettle();

    expect(find.text('Breaking Bad'), findsOneWidget);
    expect(find.text('Show · 2008'), findsOneWidget);
    expect(find.text('Inception'), findsOneWidget);
    expect(find.text('Movie'), findsOneWidget);
  });

  testWidgets('shows an error message when loading fails', (tester) async {
    final repo = MockTitleRepository();
    when(() => repo.fetchTitles()).thenThrow(Exception('offline'));

    await tester.pumpWidget(appWith(repo));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not load titles'), findsOneWidget);
  });
}
