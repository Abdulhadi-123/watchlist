import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/health/health_repository.dart';

class HttpHealthRepository implements HealthRepository {
  HttpHealthRepository({required this.baseUrl, required this.client});

  final String baseUrl;
  final http.Client client;

  @override
  Future<String> fetchStatus() async {
    final response = await client.get(Uri.parse('$baseUrl/actuator/health'));
    if (response.statusCode != 200 && response.statusCode != 503) {
      throw Exception('Health check failed: HTTP ${response.statusCode}');
    }
    // Spring returns 503 with a JSON body when a component is DOWN, so parse both.
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return body['status'] as String;
  }
}
