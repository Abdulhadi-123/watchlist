import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/library/watch_status.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_detail.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';
import 'package:tv_time_mobile/presentation/auth/auth_page.dart';
import 'package:tv_time_mobile/presentation/common/poster_card.dart';
import 'package:tv_time_mobile/presentation/common/progress_bar.dart';
import 'package:tv_time_mobile/presentation/common/section_header.dart';
import 'package:tv_time_mobile/presentation/common/status_badge.dart';
import 'package:tv_time_mobile/presentation/theme/app_theme.dart';
import 'package:tv_time_mobile/presentation/title/title_detail_page.dart';

class MockTitleRepository extends Mock implements TitleRepository {}

/// Golden tests: render a widget and compare it pixel by pixel with a saved PNG in goldens/.
/// After an intended visual change, regenerate them: flutter test --update-goldens test/presentation/goldens
/// Tests use Flutter's test font (text renders as boxes), so the images check layout and color, not typography.
void main() {
  Future<void> pumpScreen(WidgetTester tester, Widget child, {Size size = const Size(800, 600)}) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [titleRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(theme: buildAppTheme(), debugShowCheckedModeBanner: false, home: child),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() => repo = MockTitleRepository());

  testWidgets('shared components', (tester) async {
    await pumpScreen(
      tester,
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Section header', padding: EdgeInsets.zero, trailing: Text('3')),
              const SizedBox(height: 16),
              Wrap(spacing: 8, children: [for (final s in WatchStatus.values) StatusBadge(status: s)]),
              const SizedBox(height: 16),
              const SizedBox(width: 300, child: ProgressBar(value: 0.6)),
              const SizedBox(height: 16),
              SizedBox(
                height: 320,
                child: Row(
                  children: [
                    for (final card in const [
                      PosterCard(title: 'Breaking Bad', subtitle: '3/5 episodes', progress: 0.6,
                          badge: StatusBadge(status: WatchStatus.watching)),
                      PosterCard(title: 'Inception', subtitle: 'Movie · 2010'),
                    ])
                      Padding(padding: const EdgeInsets.only(right: 12), child: SizedBox(width: 170, child: card)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/components.png'));
  });

  testWidgets('sign-in screen', (tester) async {
    await pumpScreen(tester, const AuthPage(), size: const Size(800, 700));

    await expectLater(find.byType(AuthPage), matchesGoldenFile('goldens/sign_in.png'));
  });

  testWidgets('title page', (tester) async {
    when(() => repo.fetchTitleDetail(1)).thenAnswer((_) async => TitleDetail(
          title: MediaTitle(
            id: 1,
            kind: TitleKind.show,
            name: 'Breaking Bad',
            overview: 'A chemistry teacher turns to crime.',
            releaseDate: DateTime(2008),
          ),
          genres: const ['Crime', 'Drama'],
          seasons: const [
            SeasonSummary(seasonNumber: 1, episodeCount: 7, watchedCount: 7),
            SeasonSummary(seasonNumber: 2, episodeCount: 13, watchedCount: 4),
            SeasonSummary(seasonNumber: 3, episodeCount: 13),
          ],
          libraryStatus: WatchStatus.watching,
        ));

    await pumpScreen(tester, const TitleDetailPage(titleId: 1, titleName: 'Breaking Bad'), size: const Size(900, 900));

    await expectLater(find.byType(TitleDetailPage), matchesGoldenFile('goldens/title_page.png'));
  });
}

late MockTitleRepository repo;
