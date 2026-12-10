import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tv_time_mobile/data/library/http_library_repository.dart';
import 'package:tv_time_mobile/domain/library/watch_status.dart';
import 'package:tv_time_mobile/domain/title/catalog_exception.dart';
import 'package:tv_time_mobile/domain/title/media_title.dart';

void main() {
  late List<http.Request> sent;

  HttpLibraryRepository repoReplying(int status, Object? body) => HttpLibraryRepository(
        baseUrl: 'http://api',
        client: MockClient((request) async {
          sent.add(request);
          return http.Response(body == null ? '' : jsonEncode(body), status);
        }),
      );

  const tracking = {'titleId': 1, 'status': 'WATCHING', 'watchedEpisodes': 3, 'totalEpisodes': 5};

  setUp(() => sent = []);

  test('maps library entries', () async {
    final entries = await repoReplying(200, [
      {
        'titleId': 1,
        'kind': 'SHOW',
        'name': 'Breaking Bad',
        'releaseDate': '2008-01-20',
        'status': 'WATCHING',
        'addedAt': '2026-12-10T10:00:00Z',
        'watchedEpisodes': 3,
        'totalEpisodes': 5,
      },
    ]).fetchLibrary();

    expect(sent.single.url.path, '/api/v1/me/library');
    final entry = entries.single;
    expect(entry.title.name, 'Breaking Bad');
    expect(entry.title.kind, TitleKind.show);
    expect(entry.status, WatchStatus.watching);
    expect(entry.progress, 0.6);
  });

  test('setStatus sends a PUT with the status as JSON', () async {
    final state = await repoReplying(200, tracking).setStatus(1, WatchStatus.dropped);

    expect(sent.single.method, 'PUT');
    expect(sent.single.url.path, '/api/v1/me/library/1');
    expect(jsonDecode(sent.single.body), {'status': 'DROPPED'});
    expect(state.status, WatchStatus.watching);
  });

  test('watching a season is a PUT, unwatching an episode is a DELETE', () async {
    final repo = repoReplying(200, tracking);

    await repo.setSeasonWatched(1, 2, watched: true);
    final state = await repo.setEpisodeWatched(10, watched: false);

    expect(sent.map((r) => '${r.method} ${r.url.path}'), [
      'PUT /api/v1/me/library/1/seasons/2/watched',
      'DELETE /api/v1/me/episodes/10/watched',
    ]);
    expect(state.watchedEpisodes, 3);
  });

  test('a null status means the title is not in the library', () async {
    final state = await repoReplying(200, {...tracking, 'status': null}).setTitleWatched(1, watched: false);

    expect(state.status, isNull);
  });

  test('404 becomes CatalogNotFoundException', () {
    expect(repoReplying(404, null).setEpisodeWatched(99, watched: true), throwsA(isA<CatalogNotFoundException>()));
  });
}
