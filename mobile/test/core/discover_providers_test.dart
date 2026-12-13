import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/discover/discover_repository.dart';
import 'package:tv_time_mobile/domain/discover/discover_result.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';

class MockDiscoverRepository extends Mock implements DiscoverRepository {}

void main() {
  late MockDiscoverRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = MockDiscoverRepository();
    container = ProviderContainer(overrides: [discoverRepositoryProvider.overrideWithValue(repo)]);
    container.listen(discoverResultsProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  test('queries shorter than 2 characters do not call TMDB', () async {
    container.read(searchQueryProvider.notifier).submit('b');

    expect(await container.read(discoverResultsProvider.future), isEmpty);
    verifyNever(() => repo.search(any()));
  });

  test('a slow older search never overwrites a newer one', () async {
    final slow = Completer<List<DiscoverResult>>();
    final fast = Completer<List<DiscoverResult>>();
    when(() => repo.search('bre')).thenAnswer((_) => slow.future);
    when(() => repo.search('breaking')).thenAnswer((_) => fast.future);
    const newer = [DiscoverResult(tmdbId: 1396, kind: TitleKind.show, name: 'Breaking Bad')];

    container.read(searchQueryProvider.notifier).submit('bre');
    await Future<void>.delayed(Duration.zero);
    container.read(searchQueryProvider.notifier).submit('breaking');
    fast.complete(newer);
    expect(await container.read(discoverResultsProvider.future), newer);

    slow.complete(const [DiscoverResult(tmdbId: 1, kind: TitleKind.movie, name: 'Old result')]);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(discoverResultsProvider).value, newer);
  });
}
