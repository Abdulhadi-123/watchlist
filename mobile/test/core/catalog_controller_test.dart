import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_page.dart';
import 'package:tv_time_mobile/domain/title/title_query.dart';
import 'package:tv_time_mobile/domain/title/title_repository.dart';

class MockTitleRepository extends Mock implements TitleRepository {}

MediaTitle movie(int id) =>
    MediaTitle(id: id, kind: TitleKind.movie, name: 'Movie $id');

void main() {
  late MockTitleRepository repo;
  late ProviderContainer container;

  setUpAll(() => registerFallbackValue(const TitleQuery()));

  setUp(() {
    repo = MockTitleRepository();
    container = ProviderContainer(
      overrides: [titleRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
  });

  test('loadMore appends the next page and stops at the last one', () async {
    when(() => repo.fetchTitles(const TitleQuery())).thenAnswer(
      (_) async =>
          TitlePage(items: [movie(1)], page: 0, totalPages: 2, totalItems: 2),
    );
    when(() => repo.fetchTitles(const TitleQuery(), page: 1)).thenAnswer(
      (_) async =>
          TitlePage(items: [movie(2)], page: 1, totalPages: 2, totalItems: 2),
    );
    container.listen(titlesProvider, (_, _) {});
    await container.read(titlesProvider.future);

    await container.read(titlesProvider.notifier).loadMore();
    await container.read(titlesProvider.notifier).loadMore();

    final list = container.read(titlesProvider).requireValue;
    expect(list.items.map((t) => t.id), [1, 2]);
    expect(list.hasMore, isFalse);
    verify(() => repo.fetchTitles(const TitleQuery(), page: 1)).called(1);
  });

  test(
    'changing a filter starts again from page 0 with the new filter',
    () async {
      when(() => repo.fetchTitles(any(), page: any(named: 'page'))).thenAnswer(
        (_) async =>
            TitlePage(items: [movie(1)], page: 0, totalPages: 1, totalItems: 1),
      );
      container.listen(titlesProvider, (_, _) {});
      await container.read(titlesProvider.future);

      container.read(catalogFilterProvider.notifier).setYear(2010);
      await container.read(titlesProvider.future);

      verify(() => repo.fetchTitles(const TitleQuery(year: 2010))).called(1);
    },
  );

  test('a page that arrives after the filters changed is dropped', () async {
    final slowPage = Completer<TitlePage>();
    when(() => repo.fetchTitles(const TitleQuery())).thenAnswer(
      (_) async =>
          TitlePage(items: [movie(1)], page: 0, totalPages: 2, totalItems: 2),
    );
    when(() => repo.fetchTitles(const TitleQuery(), page: 1))
        .thenAnswer((_) => slowPage.future);
    when(
      () => repo.fetchTitles(const TitleQuery(kind: TitleKind.show)),
    ).thenAnswer(
      (_) async =>
          TitlePage(items: [movie(9)], page: 0, totalPages: 1, totalItems: 1),
    );
    container.listen(titlesProvider, (_, _) {});
    await container.read(titlesProvider.future);

    final loading = container.read(titlesProvider.notifier).loadMore();
    container.read(catalogFilterProvider.notifier).setKind(TitleKind.show);
    await container.read(titlesProvider.future);
    slowPage.complete(
      TitlePage(items: [movie(2)], page: 1, totalPages: 2, totalItems: 2),
    );
    await loading;

    expect(container.read(titlesProvider).requireValue.items.map((t) => t.id), [
      9,
    ]);
  });

  test(
    'a failed next page keeps the loaded items and records the error',
    () async {
      when(() => repo.fetchTitles(const TitleQuery())).thenAnswer(
        (_) async =>
            TitlePage(items: [movie(1)], page: 0, totalPages: 2, totalItems: 2),
      );
      when(() => repo.fetchTitles(const TitleQuery(), page: 1))
          .thenThrow(Exception('offline'));
      container.listen(titlesProvider, (_, _) {});
      await container.read(titlesProvider.future);

      await container.read(titlesProvider.notifier).loadMore();

      final list = container.read(titlesProvider).requireValue;
      expect(list.items.map((t) => t.id), [1]);
      expect(list.loadMoreError, isNotNull);
      expect(list.hasMore, isTrue);
    },
  );
}
