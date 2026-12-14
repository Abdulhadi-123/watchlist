import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/title/catalog_exception.dart';
import '../../domain/title/title_detail.dart';
import '../../domain/title/title_page.dart';
import '../../domain/title/title_query.dart';
import '../../domain/title/title_repository.dart';
import '../library/watch_status_codec.dart';
import 'title_json.dart';

class HttpTitleRepository implements TitleRepository {
  HttpTitleRepository({required this.baseUrl, required this.client});

  static const pageSize = 20;

  final String baseUrl;
  final http.Client client;

  @override
  Future<TitlePage> fetchTitles(TitleQuery query, {int page = 0}) async {
    final params = <String, String>{
      'q': ?query.text,
      if (query.kind case final kind?) 'kind': titleKindToJson(kind),
      'genre': ?query.genre,
      if (query.year case final year?) 'year': '$year',
      if (query.sort case final sort?) 'sort': sort.name.toUpperCase(),
      'page': '$page',
      'size': '$pageSize',
    };
    final json = await _getJson('/api/v1/titles', params) as Map<String, dynamic>;
    return TitlePage(
      items: (json['items'] as List<dynamic>).map((t) => titleFromJson(t as Map<String, dynamic>)).toList(),
      page: json['page'] as int,
      totalPages: json['totalPages'] as int,
      totalItems: json['totalItems'] as int,
    );
  }

  @override
  Future<List<String>> fetchGenres() async {
    final list = await _getJson('/api/v1/genres') as List<dynamic>;
    return list.cast<String>();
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
      title: titleFromJson(json),
      genres: (json['genres'] as List<dynamic>? ?? const []).cast<String>(),
      seasons: seasons,
      libraryStatus: watchStatusFromJson(json['libraryStatus']),
      backdropUrl: json['backdropUrl'] as String?,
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
              airDate: parseDate(e['airDate']),
              runtimeMinutes: e['runtimeMinutes'] as int?,
              watched: e['watched'] as bool? ?? false,
            ))
        .toList();
  }

  // Query parameters go through Uri, which percent-encodes them ("Sci-Fi & Fantasy" stays one value).
  Future<Object?> _getJson(String path, [Map<String, String>? params]) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = await client.get(params == null ? uri : uri.replace(queryParameters: params));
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
}
