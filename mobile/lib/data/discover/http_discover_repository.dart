import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/discover/discover_repository.dart';
import '../../domain/discover/discover_result.dart';
import '../../domain/title/catalog_exception.dart';
import '../../domain/title/media_title.dart';
import '../title/title_json.dart';

class HttpDiscoverRepository implements DiscoverRepository {
  HttpDiscoverRepository({required this.baseUrl, required this.client});

  final String baseUrl;
  final http.Client client;

  @override
  Future<List<DiscoverResult>> search(String query) async {
    // replace(queryParameters:) encodes the text, so spaces and & in a query cannot break the URL.
    final uri = Uri.parse('$baseUrl/api/v1/discover/search').replace(queryParameters: {'query': query});
    final list = jsonDecode(_check(await client.get(uri)).body) as List<dynamic>;
    return list
        .map((r) => r as Map<String, dynamic>)
        .map((r) => DiscoverResult(
              tmdbId: r['tmdbId'] as int,
              kind: titleKindFromJson(r['kind']),
              name: r['name'] as String,
              overview: r['overview'] as String?,
              releaseDate: parseDate(r['releaseDate']),
              posterUrl: r['posterUrl'] as String?,
              titleId: r['titleId'] as int?,
            ))
        .toList();
  }

  @override
  Future<MediaTitle> importTitle(TitleKind kind, int tmdbId) async {
    final response = await client.post(
      Uri.parse('$baseUrl/api/v1/titles/import'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'kind': titleKindToJson(kind), 'tmdbId': tmdbId}),
    );
    return titleFromJson(jsonDecode(_check(response).body) as Map<String, dynamic>);
  }

  http.Response _check(http.Response response) {
    final status = response.statusCode;
    if (status == 200) {
      return response;
    }
    final detail = _problemDetail(response.body);
    if (status == 404) {
      throw CatalogNotFoundException(detail ?? 'Not found on TMDB');
    }
    if (status == 502 || status == 503) {
      throw DiscoverUnavailableException(detail ?? 'TMDB is unavailable right now');
    }
    throw Exception('Request failed: HTTP $status');
  }

  String? _problemDetail(String body) {
    try {
      return (jsonDecode(body) as Map<String, dynamic>)['detail'] as String?;
    } on Object {
      return null;
    }
  }
}
