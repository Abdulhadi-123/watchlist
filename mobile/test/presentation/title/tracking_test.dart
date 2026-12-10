import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/library/library_entry.dart';
import 'package:tv_time_mobile/domain/library/library_repository.dart';
import 'package:tv_time_mobile/domain/library/watch_status.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_detail.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';
import 'package:tv_time_mobile/presentation/title/season_episodes_page.dart';
import 'package:tv_time_mobile/presentation/title/title_detail_page.dart';

class MockTitleRepository extends Mock implements TitleRepository {}

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late MockTitleRepository titles;
  late MockLibraryRepository library;

  const show = MediaTitle(id: 1, kind: TitleKind.show, name: 'Breaking Bad');
  const movie = MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception');

  TrackingState tracking(WatchStatus? status, int watched) =>
      TrackingState(titleId: 1, status: status, watchedEpisodes: watched, totalEpisodes: 5);

  setUp(() {
    titles = MockTitleRepository();
    library = MockLibraryRepository();
    when(() => library.fetchLibrary()).thenAnswer((_) async => []);
    when(() => titles.fetchTitleDetail(1)).thenAnswer((_) async => const TitleDetail(
          title: show,
          seasons: [
            SeasonSummary(seasonNumber: 1, name: 'Season 1', episodeCount: 3),
            SeasonSummary(seasonNumber: 2, name: 'Season 2', episodeCount: 2, watchedCount: 1),
          ],
        ));
  });

  Widget appWith(Widget home) => ProviderScope(
        overrides: [
          titleRepositoryProvider.overrideWithValue(titles),
          libraryRepositoryProvider.overrideWithValue(library),
        ],
        child: MaterialApp(home: home),
      );

  Future<void> openShow(WidgetTester tester) async {
    await tester.pumpWidget(appWith(const TitleDetailPage(titleId: 1, titleName: 'Breaking Bad')));
    await tester.pumpAndSettle();
  }

  bool? checkboxValue(WidgetTester tester, Finder tile) =>
      tester.widget<Checkbox>(find.descendant(of: tile, matching: find.byType(Checkbox))).value;

  testWidgets('season checkboxes reflect progress: none, partly watched', (tester) async {
    await openShow(tester);

    expect(checkboxValue(tester, find.widgetWithText(ListTile, 'Season 1')), isFalse);
    expect(checkboxValue(tester, find.widgetWithText(ListTile, 'Season 2')), isNull);
    expect(find.text('1 of 2 watched'), findsOneWidget);
    expect(find.text('Add to library'), findsOneWidget);
  });

  testWidgets('checking a season marks it in one request and shows the automatic status', (tester) async {
    when(() => library.setSeasonWatched(1, 1, watched: true)).thenAnswer((_) async => tracking(WatchStatus.watching, 4));
    await openShow(tester);

    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'Season 1'), matching: find.byType(Checkbox)));
    await tester.pumpAndSettle();

    verify(() => library.setSeasonWatched(1, 1, watched: true)).called(1);
    expect(checkboxValue(tester, find.widgetWithText(ListTile, 'Season 1')), isTrue);
    expect(find.text('3 of 3 watched'), findsOneWidget);
    expect(find.text('Watching'), findsOneWidget);
  });

  testWidgets('mark all watched completes the show', (tester) async {
    when(() => library.setTitleWatched(1, watched: true)).thenAnswer((_) async => tracking(WatchStatus.completed, 5));
    await openShow(tester);

    await tester.tap(find.text('Mark all watched'));
    await tester.pumpAndSettle();

    verify(() => library.setTitleWatched(1, watched: true)).called(1);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Mark all unwatched'), findsOneWidget);
  });

  testWidgets('a failed change rolls back and explains', (tester) async {
    when(() => library.setSeasonWatched(1, 1, watched: true)).thenThrow(Exception('offline'));
    await openShow(tester);

    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'Season 1'), matching: find.byType(Checkbox)));
    await tester.pumpAndSettle();

    expect(checkboxValue(tester, find.widgetWithText(ListTile, 'Season 1')), isFalse);
    expect(find.textContaining('Could not update'), findsOneWidget);
  });

  testWidgets('the status menu adds the title to the library', (tester) async {
    when(() => library.setStatus(1, WatchStatus.watchlist)).thenAnswer((_) async => tracking(WatchStatus.watchlist, 0));
    await openShow(tester);

    await tester.tap(find.text('Add to library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watchlist').last);
    await tester.pumpAndSettle();

    verify(() => library.setStatus(1, WatchStatus.watchlist)).called(1);
    expect(find.text('Watchlist'), findsOneWidget);
  });

  testWidgets('a movie has a Watched toggle instead of seasons', (tester) async {
    when(() => titles.fetchTitleDetail(2))
        .thenAnswer((_) async => const TitleDetail(title: movie, seasons: []));
    when(() => library.setTitleWatched(2, watched: true)).thenAnswer((_) async =>
        const TrackingState(titleId: 2, status: WatchStatus.completed, watchedEpisodes: 0, totalEpisodes: 0));

    await tester.pumpWidget(appWith(const TitleDetailPage(titleId: 2, titleName: 'Inception')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watched'));
    await tester.pumpAndSettle();

    verify(() => library.setTitleWatched(2, watched: true)).called(1);
    expect(find.text('Completed'), findsOneWidget);
  });

  testWidgets('checking an episode marks only that episode', (tester) async {
    when(() => titles.fetchEpisodes(1, 1)).thenAnswer((_) async => const [
          Episode(id: 10, episodeNumber: 1, name: 'Pilot'),
          Episode(id: 11, episodeNumber: 2, name: 'Cat in the Bag', watched: true),
        ]);
    when(() => library.setEpisodeWatched(10, watched: true)).thenAnswer((_) async => tracking(WatchStatus.watching, 2));

    await tester.pumpWidget(appWith(const SeasonEpisodesPage(titleId: 1, seasonNumber: 1, seasonName: 'Season 1')));
    await tester.pumpAndSettle();
    expect(checkboxValue(tester, find.widgetWithText(ListTile, 'Cat in the Bag')), isTrue);

    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'Pilot'), matching: find.byType(Checkbox)));
    await tester.pumpAndSettle();

    verify(() => library.setEpisodeWatched(10, watched: true)).called(1);
    expect(checkboxValue(tester, find.widgetWithText(ListTile, 'Pilot')), isTrue);
  });
}
