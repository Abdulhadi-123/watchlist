import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/library/library_entry.dart';
import '../../domain/library/library_repository.dart';
import '../../domain/library/watch_status.dart';
import '../../domain/title/catalog_exception.dart';
import '../../domain/title/media_title.dart';
import 'watch_status_codec.dart';

class HttpLibraryRepository implements LibraryRepository {
  HttpLibraryRepository({required this.baseUrl, required this.client});

  final String baseUrl;
  final http.Client client;

  @override
  Future<List<LibraryEntry>> fetchLibrary() async {
    final response = _check(await client.get(_uri('/api/v1/me/library')));
    return (jsonDecode(response.body) as List<dynamic>)
        .map((e) => e as Map<String, dynamic>)
        .map((e) => LibraryEntry(
              title: MediaTitle(
                id: e['titleId'] as int,
                kind: e['kind'] == 'MOVIE' ? TitleKind.movie : TitleKind.show,
                name: e['name'] as String,
                releaseDate: e['releaseDate'] == null ? null : DateTime.parse(e['releaseDate'] as String),
              ),
              status: watchStatusFromJson(e['status'])!,
              watchedEpisodes: e['watchedEpisodes'] as int,
              totalEpisodes: e['totalEpisodes'] as int,
            ))
        .toList();
  }

  @override
  Future<TrackingState> setStatus(int titleId, WatchStatus status) async => _tracking(await client.put(
        _uri('/api/v1/me/library/$titleId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'status': watchStatusToJson(status)}),
      ));

  @override
  Future<void> remove(int titleId) async => _check(await client.delete(_uri('/api/v1/me/library/$titleId')));

  @override
  Future<TrackingState> setTitleWatched(int titleId, {required bool watched}) =>
      _toggle('/api/v1/me/library/$titleId/watched', watched);

  @override
  Future<TrackingState> setSeasonWatched(int titleId, int seasonNumber, {required bool watched}) =>
      _toggle('/api/v1/me/library/$titleId/seasons/$seasonNumber/watched', watched);

  @override
  Future<TrackingState> setEpisodeWatched(int episodeId, {required bool watched}) =>
      _toggle('/api/v1/me/episodes/$episodeId/watched', watched);

  // "Watched" is a resource that exists or not: PUT creates it, DELETE removes it. Both are idempotent.
  Future<TrackingState> _toggle(String path, bool watched) async =>
      _tracking(watched ? await client.put(_uri(path)) : await client.delete(_uri(path)));

  TrackingState _tracking(http.Response response) {
    final json = jsonDecode(_check(response).body) as Map<String, dynamic>;
    return TrackingState(
      titleId: json['titleId'] as int,
      status: watchStatusFromJson(json['status']),
      watchedEpisodes: json['watchedEpisodes'] as int,
      totalEpisodes: json['totalEpisodes'] as int,
    );
  }

  http.Response _check(http.Response response) {
    if (response.statusCode == 404) {
      throw const CatalogNotFoundException('That title, season or episode no longer exists');
    }
    if (response.statusCode >= 300) {
      throw Exception('Request failed: HTTP ${response.statusCode}');
    }
    return response;
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');
}
