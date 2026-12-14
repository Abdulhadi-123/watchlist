import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/library/library_entry.dart';
import 'package:tv_time_mobile/domain/library/library_repository.dart';
import 'package:tv_time_mobile/domain/library/watch_status.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/presentation/common/poster_card.dart';
import 'package:tv_time_mobile/presentation/library/library_page.dart';

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late MockLibraryRepository library;

  setUp(() => library = MockLibraryRepository());

  Widget app() => ProviderScope(
        overrides: [libraryRepositoryProvider.overrideWithValue(library)],
        child: const MaterialApp(home: LibraryPage()),
      );

  testWidgets('lists entries with progress and filters by status', (tester) async {
    when(() => library.fetchLibrary()).thenAnswer((_) async => const [
          LibraryEntry(
            title: MediaTitle(id: 1, kind: TitleKind.show, name: 'Breaking Bad'),
            status: WatchStatus.watching,
            watchedEpisodes: 3,
            totalEpisodes: 5,
          ),
          LibraryEntry(
            title: MediaTitle(id: 2, kind: TitleKind.movie, name: 'Inception'),
            status: WatchStatus.completed,
            watchedEpisodes: 0,
            totalEpisodes: 0,
          ),
        ]);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('3/5 episodes'), findsOneWidget);
    expect(find.descendant(of: find.byType(PosterCard), matching: find.text('Watching')), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Inception'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Breaking Bad'), findsNothing);
    expect(find.text('Inception'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Dropped'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing in Dropped'), findsOneWidget);
  });

  testWidgets('explains an empty library', (tester) async {
    when(() => library.fetchLibrary()).thenAnswer((_) async => []);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Your library is empty. Open a title to add it.'), findsOneWidget);
  });
}
