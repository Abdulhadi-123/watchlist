import 'package:http/http.dart' as http;

import '../../domain/auth/auth_exception.dart';

/// Gives the HTTP layer access to the current token and a way to renew it. Implemented by the
/// session controller, so this file does not depend on Riverpod.
abstract class TokenRefresher {
  String? get accessToken;

  /// Returns true if a new access token is available afterwards.
  Future<bool> refreshAccessToken();
}

/// Decorator over an [http.Client] (the decorator pattern). Adds the bearer token to every request.
/// On a 401 it renews the token once and retries, so screens never handle token expiry themselves.
///
/// Only [http.Request] can be replayed (multipart/streamed requests cannot). That covers every call the app makes,
/// including the PUT/DELETE tracking calls and the POST import: their small bodies are copied byte for byte. Replaying them is safe
/// because they are idempotent.
class AuthorizedHttpClient extends http.BaseClient {
  AuthorizedHttpClient({required this.inner, required this.tokens});

  final http.Client inner;
  final TokenRefresher tokens;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final first = await inner.send(_copyWithToken(request));
    if (first.statusCode != 401) {
      return first;
    }
    await first.stream.drain<void>();
    if (!await tokens.refreshAccessToken()) {
      throw const AuthException('Your session has ended. Please sign in again.');
    }
    return inner.send(_copyWithToken(request));
  }

  // A request can only be sent once, so each attempt needs a fresh copy that carries the current token.
  http.Request _copyWithToken(http.BaseRequest request) {
    final original = request as http.Request;
    final copy = http.Request(original.method, original.url)
      ..headers.addAll(original.headers)
      ..bodyBytes = original.bodyBytes;
    final token = tokens.accessToken;
    if (token != null) {
      copy.headers['Authorization'] = 'Bearer $token';
    }
    return copy;
  }
}
