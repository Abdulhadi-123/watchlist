import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/title/media_title.dart';
import '../../domain/title/title_repository.dart';

class HttpTitleRepository implements TitleRepository {
  HttpTitleRepository({required this.baseUrl, required this.client});

  final String baseUrl;
  final http.Client client;

  @override
  Future<List<MediaTitle>> fetchTitles() async {
    final response = await client.get(Uri.parse('$baseUrl/api/v1/titles'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load titles: HTTP ${response.statusCode}');
    }
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((json) => _fromJson(json as Map<String, dynamic>)).toList();
  }

  // Mapping lives in the data layer: the wire format (SHOW, 2008-01-20) is
  // translated into domain types here and nowhere else.
  MediaTitle _fromJson(Map<String, dynamic> json) => MediaTitle(
        id: json['id'] as int,
        kind: json['kind'] == 'MOVIE' ? TitleKind.movie : TitleKind.show,
        name: json['name'] as String,
        overview: json['overview'] as String?,
        releaseDate: json['releaseDate'] == null
            ? null
            : DateTime.parse(json['releaseDate'] as String),
      );
}
