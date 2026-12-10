import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/title/catalog_exception.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_detail.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';
import 'package:tv_time_mobile/presentation/title/season_episodes_page.dart';
import 'package:tv_time_mobile/presentation/title/title_detail_page.dart';

class MockTitleRepository extends Mock implements TitleRepository {}

void main() {
  late MockTitleRepository repo;

  setUp(() => repo = MockTitleRepository());

  Widget appWith(Widget home) => ProviderScope(
        overrides: [titleRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(home: home),
      );

  testWidgets('shows the overview and seasons with episode counts', (tester) async {
    when(() => repo.fetchTitleDetail(1)).thenAnswer((_) async => TitleDetail(
          title: MediaTitle(
              id: 1, kind: TitleKind.show, name: 'Breaking Bad', overview: 'Chemistry', releaseDate: DateTime(2008)),
          seasons: const [
            SeasonSummary(seasonNumber: 1, name: 'Season 1', episodeCount: 3),
            SeasonSummary(seasonNumber: 2, episodeCount: 1),
          ],
        ));

    await tester.pumpWidget(appWith(const TitleDetailPage(titleId: 1, titleName: 'Breaking Bad')));
    await tester.pumpAndSettle();

    expect(find.text('Show · 2008'), findsOneWidget);
    expect(find.text('Chemistry'), findsOneWidget);
    expect(find.text('3 episodes'), findsOneWidget);
    expect(find.text('Season 2'), findsOneWidget);
    expect(find.text('1 episode'), findsOneWidget);
  });

  testWidgets('a movie has no seasons section', (tester) async {
    when(() => repo.fetchTitleDetail(2)).thenAnswer((_) async => const TitleDetail(
          title: MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception'),
          seasons: [],
        ));

    await tester.pumpWidget(appWith(const TitleDetailPage(titleId: 2, titleName: 'Inception')));
    await tester.pumpAndSettle();

    expect(find.text('Movie'), findsOneWidget);
    expect(find.text('Seasons'), findsNothing);
  });

  testWidgets('shows a specific message when the title is gone', (tester) async {
    when(() => repo.fetchTitleDetail(9)).thenThrow(const CatalogNotFoundException('Title 9 does not exist'));

    await tester.pumpWidget(appWith(const TitleDetailPage(titleId: 9, titleName: 'Old title')));
    await tester.pumpAndSettle();

    expect(find.text('This title no longer exists'), findsOneWidget);
  });

  testWidgets('tapping a season opens its episodes', (tester) async {
    when(() => repo.fetchTitleDetail(1)).thenAnswer((_) async => const TitleDetail(
          title: MediaTitle(id: 1, kind: TitleKind.show, name: 'Breaking Bad'),
          seasons: [SeasonSummary(seasonNumber: 1, name: 'Season 1', episodeCount: 1)],
        ));
    when(() => repo.fetchEpisodes(1, 1)).thenAnswer((_) async => [
          Episode(id: 10, episodeNumber: 1, name: 'Pilot', airDate: DateTime(2008, 1, 20), runtimeMinutes: 58),
        ]);

    await tester.pumpWidget(appWith(const TitleDetailPage(titleId: 1, titleName: 'Breaking Bad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Season 1'));
    await tester.pumpAndSettle();

    expect(find.byType(SeasonEpisodesPage), findsOneWidget);
    expect(find.text('Pilot'), findsOneWidget);
    expect(find.text('2008-01-20 · 58 min'), findsOneWidget);
  });
}
