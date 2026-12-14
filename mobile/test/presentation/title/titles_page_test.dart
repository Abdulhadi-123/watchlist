import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_detail.dart';
import 'package:tv_time_mobile/domain/title/title_page.dart';
import 'package:tv_time_mobile/domain/title/title_query.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';
import 'package:tv_time_mobile/presentation/title/title_detail_page.dart';
import 'package:tv_time_mobile/presentation/title/titles_page.dart';

class MockTitleRepository extends Mock implements TitleRepository {}

TitlePage pageOf(List<MediaTitle> items, {int page = 0, int totalPages = 1}) =>
    TitlePage(items: items, page: page, totalPages: totalPages, totalItems: items.length);

void main() {
  late MockTitleRepository repo;

  setUpAll(() => registerFallbackValue(const TitleQuery()));

  setUp(() {
    repo = MockTitleRepository();
    when(() => repo.fetchGenres()).thenAnswer((_) async => ['Comedy', 'Drama']);
  });

  Widget app() => ProviderScope(
        overrides: [titleRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: TitlesPage()),
      );

  Finder catalogScrollable() =>
      find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable));

  testWidgets('lists titles with kind and year', (tester) async {
    when(() => repo.fetchTitles(any(), page: any(named: 'page'))).thenAnswer((_) async => pageOf([
          MediaTitle(id: 1, kind: TitleKind.show, name: 'Breaking Bad', releaseDate: DateTime(2008)),
          const MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception'),
        ]));

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Breaking Bad'), findsOneWidget);
    expect(find.text('Show · 2008'), findsOneWidget);
    expect(find.text('Inception'), findsOneWidget);
    expect(find.text('Movie'), findsOneWidget);
  });

  testWidgets('shows an error message when loading fails', (tester) async {
    when(() => repo.fetchTitles(any(), page: any(named: 'page'))).thenThrow(Exception('offline'));

    await tester.pumpWidget(app());
    // Riverpod retries failed providers for a while before reporting the error; skeletons do not animate, so
    // pumpAndSettle alone would stop during the retries.
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not load titles'), findsOneWidget);
  });

  testWidgets('tapping a title opens its detail page with its genres', (tester) async {
    when(() => repo.fetchTitles(any(), page: any(named: 'page')))
        .thenAnswer((_) async => pageOf([const MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception')]));
    when(() => repo.fetchTitleDetail(2)).thenAnswer((_) async => const TitleDetail(
          title: MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception', overview: 'Dreams'),
          genres: ['Science Fiction'],
          seasons: [],
        ));

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inception'));
    await tester.pumpAndSettle();

    expect(find.byType(TitleDetailPage), findsOneWidget);
    expect(find.text('Dreams'), findsOneWidget);
    expect(find.text('Science Fiction'), findsOneWidget);
  });

  testWidgets('scrolling to the end loads the next page', (tester) async {
    final first = [for (var i = 1; i <= 50; i++) MediaTitle(id: i, kind: TitleKind.movie, name: 'Movie $i')];
    when(() => repo.fetchTitles(const TitleQuery())).thenAnswer((_) async => pageOf(first, totalPages: 2));
    when(() => repo.fetchTitles(const TitleQuery(), page: 1)).thenAnswer((_) async =>
        pageOf([const MediaTitle(id: 51, kind: TitleKind.movie, name: 'Last One')], page: 1, totalPages: 2));

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    verifyNever(() => repo.fetchTitles(any(), page: 1));

    await tester.scrollUntilVisible(find.text('Last One'), 300, scrollable: catalogScrollable());
    await tester.pumpAndSettle();

    expect(find.text('Last One'), findsOneWidget);
    verify(() => repo.fetchTitles(const TitleQuery(), page: 1)).called(1);
  });

  testWidgets('choosing a filter reloads the list with that filter', (tester) async {
    when(() => repo.fetchTitles(any(), page: any(named: 'page')))
        .thenAnswer((_) async => pageOf([const MediaTitle(id: 1, kind: TitleKind.show, name: 'Severance')]));
    when(() => repo.fetchTitles(const TitleQuery(kind: TitleKind.movie))).thenAnswer((_) async => pageOf([]));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Movies'));
    await tester.pumpAndSettle();

    verify(() => repo.fetchTitles(const TitleQuery(kind: TitleKind.movie))).called(1);
    expect(find.text('No titles match these filters'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  testWidgets('the genre menu lists genres and filters by the chosen one', (tester) async {
    when(() => repo.fetchTitles(any(), page: any(named: 'page'))).thenAnswer((_) async => pageOf([]));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Genre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drama').last);
    await tester.pumpAndSettle();

    verify(() => repo.fetchTitles(const TitleQuery(genre: 'Drama'))).called(1);
    expect(find.text('Drama'), findsOneWidget);
  });

  testWidgets('choosing a sort order reloads the list in that order', (tester) async {
    when(() => repo.fetchTitles(any(), page: any(named: 'page'))).thenAnswer((_) async => pageOf([]));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sort: Name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Newest'));
    await tester.pumpAndSettle();

    verify(() => repo.fetchTitles(const TitleQuery(sort: TitleSort.newest))).called(1);
    expect(find.text('Sort: Newest'), findsOneWidget);
  });
}
