import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_detail.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';
import 'package:tv_time_mobile/presentation/title/title_detail_page.dart';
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

  testWidgets('tapping a title opens its detail page', (tester) async {
    final repo = MockTitleRepository();
    when(() => repo.fetchTitles())
        .thenAnswer((_) async => [const MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception')]);
    when(() => repo.fetchTitleDetail(2)).thenAnswer((_) async => const TitleDetail(
          title: MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception', overview: 'Dreams'),
          seasons: [],
        ));

    await tester.pumpWidget(appWith(repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inception'));
    await tester.pumpAndSettle();

    expect(find.byType(TitleDetailPage), findsOneWidget);
    expect(find.text('Dreams'), findsOneWidget);
  });
}
