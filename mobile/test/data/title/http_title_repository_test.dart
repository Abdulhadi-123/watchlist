import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tv_time_mobile/data/title/http_title_repository.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';

void main() {
  test('maps the API JSON into domain titles', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(), 'http://test/api/v1/titles');
      return http.Response(
        '[{"id":1,"kind":"SHOW","name":"Breaking Bad","overview":null,"releaseDate":"2008-01-20"},'
        '{"id":2,"kind":"MOVIE","name":"Inception","overview":"Dreams","releaseDate":null}]',
        200,
      );
    });
    final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

    final titles = await repo.fetchTitles();

    expect(titles, hasLength(2));
    expect(titles[0].kind, TitleKind.show);
    expect(titles[0].releaseDate, DateTime(2008, 1, 20));
    expect(titles[0].overview, isNull);
    expect(titles[1].kind, TitleKind.movie);
    expect(titles[1].releaseDate, isNull);
    expect(titles[1].overview, 'Dreams');
  });

  test('throws when the server returns an error status', () async {
    final client = MockClient((_) async => http.Response('boom', 500));
    final repo = HttpTitleRepository(baseUrl: 'http://test', client: client);

    expect(repo.fetchTitles(), throwsException);
  });
}
