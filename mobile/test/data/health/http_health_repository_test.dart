import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tv_time_mobile/data/health/http_health_repository.dart';

void main() {
  HttpHealthRepository repoReturning(int code, String body) {
    final client = MockClient((request) async {
      expect(request.url.toString(), 'http://test/actuator/health');
      return http.Response(body, code);
    });
    return HttpHealthRepository(baseUrl: 'http://test', client: client);
  }

  test('returns status from a 200 response', () async {
    final repo = repoReturning(200, '{"status":"UP"}');
    expect(await repo.fetchStatus(), 'UP');
  });

  test('returns DOWN from a 503 response (Spring uses 503 for DOWN)', () async {
    final repo = repoReturning(503, '{"status":"DOWN"}');
    expect(await repo.fetchStatus(), 'DOWN');
  });

  test('throws on unexpected status codes', () async {
    final repo = repoReturning(500, '');
    expect(repo.fetchStatus(), throwsException);
  });
}
