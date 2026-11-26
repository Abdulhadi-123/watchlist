import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/auth/auth_exception.dart';
import '../../domain/auth/auth_repository.dart';
import '../../domain/auth/auth_session.dart';

class HttpAuthRepository implements AuthRepository {
  HttpAuthRepository({required this.baseUrl, required this.client});

  final String baseUrl;
  final http.Client client;

  @override
  Future<AuthSession> register({
    required String email,
    required String password,
    required String displayName,
  }) =>
      _tokens('register', {'email': email, 'password': password, 'displayName': displayName});

  @override
  Future<AuthSession> login({required String email, required String password}) =>
      _tokens('login', {'email': email, 'password': password});

  @override
  Future<AuthSession> refresh(String refreshToken) => _tokens('refresh', {'refreshToken': refreshToken});

  @override
  Future<void> logout(String refreshToken) async {
    await _post('logout', {'refreshToken': refreshToken});
  }

  Future<AuthSession> _tokens(String action, Map<String, String> body) async {
    final json = jsonDecode((await _post(action, body)).body) as Map<String, dynamic>;
    return AuthSession(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
    );
  }

  Future<http.Response> _post(String action, Map<String, String> body) async {
    final response = await client.post(
      Uri.parse('$baseUrl/api/v1/auth/$action'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (response.statusCode >= 400) {
      throw AuthException(_problemDetail(response));
    }
    return response;
  }

  // The backend returns RFC 9457 problem details. Its "detail" field is safe to show to the user.
  String _problemDetail(http.Response response) {
    final fallback = 'Request failed (HTTP ${response.statusCode})';
    try {
      return (jsonDecode(response.body) as Map<String, dynamic>)['detail'] as String? ?? fallback;
    } on FormatException {
      return fallback;
    }
  }
}
