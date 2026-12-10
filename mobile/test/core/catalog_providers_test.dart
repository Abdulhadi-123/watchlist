import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/title/catalog_exception.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';

class MockTitleRepository extends Mock implements TitleRepository {}

/// Provider logic tested without any widget: a ProviderContainer is the whole app's state, minus the UI.
void main() {
  late MockTitleRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = MockTitleRepository();
    container = ProviderContainer(overrides: [titleRepositoryProvider.overrideWithValue(repo)]);
  });

  tearDown(() => container.dispose());

  test('equal record keys share one cached request', () async {
    when(() => repo.fetchEpisodes(1, 2)).thenAnswer((_) async => []);

    // Two separately built records with the same fields: records compare by value, so both reads hit one provider.
    final first = container.listen(episodesProvider((titleId: 1, seasonNumber: 2)), (_, _) {});
    final second = container.listen(episodesProvider((titleId: 1, seasonNumber: 2)), (_, _) {});
    await container.read(episodesProvider((titleId: 1, seasonNumber: 2)).future);

    verify(() => repo.fetchEpisodes(1, 2)).called(1);
    first.close();
    second.close();
  });

  test('different keys are independent providers', () async {
    when(() => repo.fetchEpisodes(any(), any())).thenAnswer((_) async => []);

    final a = container.listen(episodesProvider((titleId: 1, seasonNumber: 1)), (_, _) {});
    final b = container.listen(episodesProvider((titleId: 1, seasonNumber: 2)), (_, _) {});
    await container.read(episodesProvider((titleId: 1, seasonNumber: 1)).future);
    await container.read(episodesProvider((titleId: 1, seasonNumber: 2)).future);

    verify(() => repo.fetchEpisodes(1, 1)).called(1);
    verify(() => repo.fetchEpisodes(1, 2)).called(1);
    a.close();
    b.close();
  });

  test('a missing title is not retried', () async {
    when(() => repo.fetchTitleDetail(9)).thenThrow(const CatalogNotFoundException('gone'));

    final sub = container.listen(titleDetailProvider(9), (_, _) {});
    await expectLater(container.read(titleDetailProvider(9).future), throwsA(isA<CatalogNotFoundException>()));
    await Future<void>.delayed(const Duration(seconds: 1));

    verify(() => repo.fetchTitleDetail(9)).called(1);
    sub.close();
  });
}
