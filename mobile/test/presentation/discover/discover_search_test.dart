import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/discover/search_query_controller.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/discover/discover_repository.dart';
import 'package:tv_time_mobile/domain/discover/discover_result.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_detail.dart';
import 'package:tv_time_mobile/domain/title/title_page.dart';
import 'package:tv_time_mobile/domain/title/title_query.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';
import 'package:tv_time_mobile/presentation/common/tmdb_attribution.dart';
import 'package:tv_time_mobile/presentation/title/title_detail_page.dart';
import 'package:tv_time_mobile/presentation/title/titles_page.dart';

class MockTitleRepository extends Mock implements TitleRepository {}

class MockDiscoverRepository extends Mock implements DiscoverRepository {}

void main() {
  late MockTitleRepository titles;
  late MockDiscoverRepository discover;

  setUpAll(() => registerFallbackValue(const TitleQuery()));

  setUp(() {
    titles = MockTitleRepository();
    discover = MockDiscoverRepository();
    when(() => titles.fetchTitles(any(), page: any(named: 'page')))
        .thenAnswer((_) async => const TitlePage(items: [], page: 0, totalPages: 0, totalItems: 0));
    when(() => titles.fetchGenres()).thenAnswer((_) async => []);
  });

  Widget app() => ProviderScope(
        overrides: [
          titleRepositoryProvider.overrideWithValue(titles),
          discoverRepositoryProvider.overrideWithValue(discover),
        ],
        child: const MaterialApp(home: TitlesPage()),
      );

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(SearchQueryController.debounce);
    await tester.pumpAndSettle();
  }

  testWidgets('waits for a pause in typing before searching', (tester) async {
    when(() => discover.search(any())).thenAnswer((_) async => []);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'br');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'bre');
    await tester.pump(const Duration(milliseconds: 100));
    await search(tester, 'brea');

    verify(() => discover.search('brea')).called(1);
    verifyNever(() => discover.search('br'));
    verifyNever(() => discover.search('bre'));
    expect(find.text('No results for "brea"'), findsOneWidget);
  });

  testWidgets('shows results with type, year, catalog mark and TMDB attribution', (tester) async {
    when(() => discover.search('breaking')).thenAnswer((_) async => [
          DiscoverResult(tmdbId: 1396, kind: TitleKind.show, name: 'Breaking Bad', releaseDate: DateTime(2008), titleId: 1),
          const DiscoverResult(tmdbId: 9, kind: TitleKind.movie, name: 'Breaking Away'),
        ]);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await search(tester, 'breaking');

    expect(find.text('Show · 2008 · In catalog'), findsOneWidget);
    expect(find.text('Movie'), findsOneWidget);
    expect(find.text(TmdbAttribution.text), findsOneWidget);
  });

  testWidgets('tapping a new result imports it and opens its page', (tester) async {
    when(() => discover.search('severance'))
        .thenAnswer((_) async => [const DiscoverResult(tmdbId: 95396, kind: TitleKind.show, name: 'Severance')]);
    when(() => discover.importTitle(TitleKind.show, 95396))
        .thenAnswer((_) async => const MediaTitle(id: 7, kind: TitleKind.show, name: 'Severance'));
    when(() => titles.fetchTitleDetail(7)).thenAnswer((_) async => const TitleDetail(
          title: MediaTitle(id: 7, kind: TitleKind.show, name: 'Severance', overview: 'Work-life balance'),
          seasons: [],
        ));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await search(tester, 'severance');

    await tester.ensureVisible(find.text('Severance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Severance'));
    await tester.pumpAndSettle();

    verify(() => discover.importTitle(TitleKind.show, 95396)).called(1);
    expect(find.byType(TitleDetailPage), findsOneWidget);
    expect(find.text('Work-life balance'), findsOneWidget);
  });

  testWidgets('tapping a result already in the catalog opens it without importing', (tester) async {
    when(() => discover.search('inception')).thenAnswer(
        (_) async => [const DiscoverResult(tmdbId: 27205, kind: TitleKind.movie, name: 'Inception', titleId: 2)]);
    when(() => titles.fetchTitleDetail(2)).thenAnswer((_) async => const TitleDetail(
          title: MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception', overview: 'Dreams'),
          seasons: [],
        ));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await search(tester, 'inception');

    await tester.ensureVisible(find.text('Inception'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inception'));
    await tester.pumpAndSettle();

    verifyNever(() => discover.importTitle(TitleKind.movie, 27205));
    expect(find.text('Dreams'), findsOneWidget);
  });

  testWidgets('shows why search failed', (tester) async {
    when(() => discover.search('x1')).thenThrow(const DiscoverUnavailableException('TMDB is not configured on this server'));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await search(tester, 'x1');

    expect(find.text('Search failed: TMDB is not configured on this server'), findsOneWidget);
  });

  testWidgets('clearing the search shows the catalog again', (tester) async {
    when(() => discover.search(any())).thenAnswer((_) async => []);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await search(tester, 'abc');

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    expect(find.text('No titles yet. Search above to add some.'), findsOneWidget);
  });
}
