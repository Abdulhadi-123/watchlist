import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/title/catalog_exception.dart';
import '../../domain/title/media_title.dart';
import '../../domain/title/title_detail.dart';
import '../../domain/title/title_repository.dart';
import '../library/watch_status_codec.dart';

class HttpTitleRepository implements TitleRepository {
  HttpTitleRepository({required this.baseUrl, required this.client});

  final String baseUrl;
  final http.Client client;

  @override
  Future<List<MediaTitle>> fetchTitles() async {
    final list = await _getJson('/api/v1/titles') as List<dynamic>;
    return list.map((json) => _titleFromJson(json as Map<String, dynamic>)).toList();
  }

  @override
  Future<TitleDetail> fetchTitleDetail(int titleId) async {
    final json = await _getJson('/api/v1/titles/$titleId') as Map<String, dynamic>;
    final seasons = (json['seasons'] as List<dynamic>)
        .map((s) => s as Map<String, dynamic>)
        .map((s) => SeasonSummary(
              seasonNumber: s['seasonNumber'] as int,
              name: s['name'] as String?,
              episodeCount: s['episodeCount'] as int,
              watchedCount: s['watchedCount'] as int? ?? 0,
            ))
        .toList();
    return TitleDetail(
      title: _titleFromJson(json),
      seasons: seasons,
      libraryStatus: watchStatusFromJson(json['libraryStatus']),
    );
  }

  @override
  Future<List<Episode>> fetchEpisodes(int titleId, int seasonNumber) async {
    final list = await _getJson('/api/v1/titles/$titleId/seasons/$seasonNumber/episodes') as List<dynamic>;
    return list
        .map((e) => e as Map<String, dynamic>)
        .map((e) => Episode(
              id: e['id'] as int,
              episodeNumber: e['episodeNumber'] as int,
              name: e['name'] as String,
              airDate: _date(e['airDate']),
              runtimeMinutes: e['runtimeMinutes'] as int?,
              watched: e['watched'] as bool? ?? false,
            ))
        .toList();
  }

  Future<Object?> _getJson(String path) async {
    final response = await client.get(Uri.parse('$baseUrl$path'));
    if (response.statusCode == 404) {
      throw CatalogNotFoundException(_problemDetail(response.body) ?? 'Not found');
    }
    if (response.statusCode != 200) {
      throw Exception('Request failed: HTTP ${response.statusCode}');
    }
    return jsonDecode(response.body);
  }

  // The backend answers errors with RFC 9457 problem JSON; "detail" holds the readable message.
  String? _problemDetail(String body) {
    try {
      return (jsonDecode(body) as Map<String, dynamic>)['detail'] as String?;
    } on Object {
      return null;
    }
  }

  // Mapping lives in the data layer: the wire format (SHOW, 2008-01-20) is
  // translated into domain types here and nowhere else.
  MediaTitle _titleFromJson(Map<String, dynamic> json) => MediaTitle(
        id: json['id'] as int,
        kind: json['kind'] == 'MOVIE' ? TitleKind.movie : TitleKind.show,
        name: json['name'] as String,
        overview: json['overview'] as String?,
        releaseDate: _date(json['releaseDate']),
      );

  DateTime? _date(Object? value) => value == null ? null : DateTime.parse(value as String);
}
