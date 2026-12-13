import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tv_time_mobile/data/discover/http_discover_repository.dart';
import 'package:tv_time_mobile/domain/discover/discover_repository.dart';
import 'package:tv_time_mobile/domain/title/catalog_exception.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';

void main() {
  test('search encodes the query and maps the results', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/discover/search');
      expect(request.url.queryParameters['query'], 'tom & jerry');
      return http.Response(
        '[{"tmdbId":1396,"kind":"SHOW","name":"Breaking Bad","overview":null,"releaseDate":"2008-01-20",'
        '"posterUrl":"https://image.tmdb.org/t/p/w342/bb.jpg","titleId":1},'
        '{"tmdbId":27205,"kind":"MOVIE","name":"Inception","overview":"Dreams","releaseDate":null,'
        '"posterUrl":null,"titleId":null}]',
        200,
      );
    });
    final repo = HttpDiscoverRepository(baseUrl: 'http://test', client: client);

    final results = await repo.search('tom & jerry');

    expect(results, hasLength(2));
    expect(results[0].kind, TitleKind.show);
    expect(results[0].imported, isTrue);
    expect(results[0].posterUrl, 'https://image.tmdb.org/t/p/w342/bb.jpg');
    expect(results[0].releaseDate, DateTime(2008, 1, 20));
    expect(results[1].kind, TitleKind.movie);
    expect(results[1].imported, isFalse);
  });

  test('importTitle posts kind and TMDB id and maps the title', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.toString(), 'http://test/api/v1/titles/import');
      expect(jsonDecode(request.body), {'kind': 'SHOW', 'tmdbId': 1396});
      return http.Response(
        '{"id":7,"kind":"SHOW","name":"Breaking Bad","overview":null,"releaseDate":null,"posterUrl":"https://x/p.jpg"}',
        200,
      );
    });
    final repo = HttpDiscoverRepository(baseUrl: 'http://test', client: client);

    final title = await repo.importTitle(TitleKind.show, 1396);

    expect(title.id, 7);
    expect(title.posterUrl, 'https://x/p.jpg');
  });

  test('502 and 503 become DiscoverUnavailableException with the server message', () async {
    final client = MockClient((_) async => http.Response('{"detail":"TMDB is rate limiting requests."}', 503));
    final repo = HttpDiscoverRepository(baseUrl: 'http://test', client: client);

    expect(
      repo.search('x'),
      throwsA(isA<DiscoverUnavailableException>().having((e) => e.message, 'message', 'TMDB is rate limiting requests.')),
    );
  });

  test('404 on import becomes CatalogNotFoundException', () async {
    final client = MockClient((_) async => http.Response('{"detail":"That title does not exist on TMDB"}', 404));
    final repo = HttpDiscoverRepository(baseUrl: 'http://test', client: client);

    expect(repo.importTitle(TitleKind.movie, 1), throwsA(isA<CatalogNotFoundException>()));
  });
}
