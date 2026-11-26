import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tv_time_mobile/data/auth/http_auth_repository.dart';
import 'package:tv_time_mobile/domain/auth/auth_exception.dart';

void main() {
  test('login returns the tokens from the response', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(), 'http://test/api/v1/auth/login');
      return http.Response('{"accessToken":"a1","refreshToken":"r1","tokenType":"Bearer","expiresIn":900}', 200);
    });
    final repo = HttpAuthRepository(baseUrl: 'http://test', client: client);

    final session = await repo.login(email: 'a@example.com', password: 'secret123');

    expect(session.accessToken, 'a1');
    expect(session.refreshToken, 'r1');
  });

  test('a rejected login shows the server detail message', () async {
    final client = MockClient((_) async => http.Response(
          '{"title":"Unauthorized","status":401,"detail":"Invalid email or password"}',
          401,
        ));
    final repo = HttpAuthRepository(baseUrl: 'http://test', client: client);

    expect(
      repo.login(email: 'a@example.com', password: 'wrong'),
      throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Invalid email or password')),
    );
  });

  test('a non-JSON error falls back to a generic message', () async {
    final client = MockClient((_) async => http.Response('<html>oops</html>', 500));
    final repo = HttpAuthRepository(baseUrl: 'http://test', client: client);

    expect(
      repo.refresh('r1'),
      throwsA(isA<AuthException>().having((e) => e.message, 'message', 'Request failed (HTTP 500)')),
    );
  });
}
