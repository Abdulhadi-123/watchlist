import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tv_time_mobile/data/title/http_title_repository.dart';
import 'package:tv_time_mobile/domain/title/catalog_exception.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';
import 'package:tv_time_mobile/domain/title/title_query.dart';

void main() {
  test('maps one page of the API JSON into domain titles', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(), 'http://test/api/v1/titles?page=0&size=20');
      return http.Response(
        '{"items":[{"id":1,"kind":"SHOW","name":"Breaking Bad","overview":null,"releaseDate":"2008-01-20"},'
        '{"id":2,"kind":"MOVIE","name":"Inception","overview":"Dreams","releaseDate":null}],'
        '"page":0,"size":20,"totalItems":22,"totalPages":2}',
        200,
      );
    });
    final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

    final page = await repo.fetchTitles(const TitleQuery());

    final titles = page.items;
    expect(titles, hasLength(2));
    expect(titles[0].kind, TitleKind.show);
    expect(titles[0].releaseDate, DateTime(2008, 1, 20));
    expect(titles[0].overview, isNull);
    expect(titles[1].kind, TitleKind.movie);
    expect(titles[1].releaseDate, isNull);
    expect(titles[1].overview, 'Dreams');
    expect(page.totalItems, 22);
    expect(page.hasMore, isTrue);
  });

  test('sends every filter as an encoded query parameter', () async {
    late Uri url;
    final client = MockClient((request) async {
      url = request.url;
      return http.Response('{"items":[],"page":2,"size":20,"totalItems":0,"totalPages":0}', 200);
    });
    final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

    await repo.fetchTitles(
      const TitleQuery(text: 'the office', kind: TitleKind.show, genre: 'Sci-Fi & Fantasy', year: 2005, sort: TitleSort.newest),
      page: 2,
    );

    expect(url.queryParameters, {
      'q': 'the office',
      'kind': 'SHOW',
      'genre': 'Sci-Fi & Fantasy',
      'year': '2005',
      'sort': 'NEWEST',
      'page': '2',
      'size': '20',
    });
  });

  test('fetchGenres returns the genre names', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(), 'http://test/api/v1/genres');
      return http.Response('["Comedy","Drama"]', 200);
    });
    final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

    expect(await repo.fetchGenres(), ['Comedy', 'Drama']);
  });

  test('throws when the server returns an error status', () async {
    final client = MockClient((_) async => http.Response('boom', 500));
    final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

    expect(repo.fetchTitles(const TitleQuery()), throwsException);
  });

  group('fetchTitleDetail', () {
    test('maps the title and its season summaries', () async {
      final client = MockClient((request) async {
        expect(request.url.toString(), 'http://test/api/v1/titles/1');
        return http.Response(
          '{"id":1,"kind":"SHOW","name":"Breaking Bad","overview":"Chemistry","releaseDate":"2008-01-20","backdropUrl":"https://img/wide.jpg","genres":["Crime","Drama"],'
          '"seasons":[{"seasonNumber":1,"name":"Season 1","episodeCount":3},'
          '{"seasonNumber":2,"name":null,"episodeCount":2}]}',
          200,
        );
      });
      final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

      final detail = await repo.fetchTitleDetail(1);

      expect(detail.title.name, 'Breaking Bad');
      expect(detail.genres, ['Crime', 'Drama']);
      expect(detail.backdropUrl, 'https://img/wide.jpg');
      expect(detail.seasons, hasLength(2));
      expect(detail.seasons[0].episodeCount, 3);
      expect(detail.seasons[1].displayName, 'Season 2');
    });

    test('turns a 404 problem response into CatalogNotFoundException with its detail', () async {
      final client = MockClient((_) async => http.Response(
            '{"status":404,"detail":"Title 9 does not exist"}',
            404,
            headers: {'content-type': 'application/problem+json'},
          ));
      final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

      expect(
        repo.fetchTitleDetail(9),
        throwsA(isA<CatalogNotFoundException>().having((e) => e.message, 'message', 'Title 9 does not exist')),
      );
    });
  });

  group('fetchEpisodes', () {
    test('calls the nested season URL and maps episodes', () async {
      final client = MockClient((request) async {
        expect(request.url.toString(), 'http://test/api/v1/titles/1/seasons/2/episodes');
        return http.Response(
          '[{"id":10,"episodeNumber":1,"name":"Seven Thirty-Seven","airDate":"2009-03-08","runtimeMinutes":47},'
          '{"id":11,"episodeNumber":2,"name":"Grilled","airDate":null,"runtimeMinutes":null}]',
          200,
        );
      });
      final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

      final episodes = await repo.fetchEpisodes(1, 2);

      expect(episodes.map((e) => e.episodeNumber), [1, 2]);
      expect(episodes[0].airDate, DateTime(2009, 3, 8));
      expect(episodes[0].runtimeMinutes, 47);
      expect(episodes[1].airDate, isNull);
    });

    test('throws CatalogNotFoundException on 404 even without a problem body', () async {
      final client = MockClient((_) async => http.Response('', 404));
      final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

      expect(repo.fetchEpisodes(1, 9), throwsA(isA<CatalogNotFoundException>()));
    });
  });
}
