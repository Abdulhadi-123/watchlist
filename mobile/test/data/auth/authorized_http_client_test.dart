import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tv_time_mobile/data/auth/authorized_http_client.dart';
import 'package:tv_time_mobile/domain/auth/auth_exception.dart';

class FakeTokens implements TokenRefresher {
  FakeTokens({this.token = 'old', this.refreshResult = true});

  String? token;
  final bool refreshResult;
  int refreshCalls = 0;

  @override
  String? get accessToken => token;

  @override
  Future<bool> refreshAccessToken() async {
    refreshCalls++;
    if (refreshResult) token = 'new';
    return refreshResult;
  }
}

void main() {
  test('adds the bearer token to requests', () async {
    String? seenAuth;
    final inner = MockClient((request) async {
      seenAuth = request.headers['Authorization'];
      return http.Response('[]', 200);
    });
    final client = AuthorizedHttpClient(inner: inner, tokens: FakeTokens());

    await client.get(Uri.parse('http://test/api/v1/titles'));

    expect(seenAuth, 'Bearer old');
  });

  test('on 401, refreshes once and retries with the new token', () async {
    final seen = <String?>[];
    final inner = MockClient((request) async {
      seen.add(request.headers['Authorization']);
      return seen.length == 1 ? http.Response('', 401) : http.Response('[]', 200);
    });
    final tokens = FakeTokens();
    final client = AuthorizedHttpClient(inner: inner, tokens: tokens);

    final response = await client.get(Uri.parse('http://test/api/v1/titles'));

    expect(response.statusCode, 200);
    expect(seen, ['Bearer old', 'Bearer new']);
    expect(tokens.refreshCalls, 1);
  });

  test('throws AuthException when the refresh fails', () async {
    final inner = MockClient((_) async => http.Response('', 401));
    final client = AuthorizedHttpClient(inner: inner, tokens: FakeTokens(refreshResult: false));

    expect(
      client.get(Uri.parse('http://test/api/v1/titles')),
      throwsA(isA<AuthException>()),
    );
  });
}
