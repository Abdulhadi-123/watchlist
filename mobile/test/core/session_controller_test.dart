import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/auth/session_controller.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/auth/auth_exception.dart';
import 'package:tv_time_mobile/domain/auth/auth_repository.dart';
import 'package:tv_time_mobile/domain/auth/auth_session.dart';
import 'package:tv_time_mobile/domain/auth/session_store.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MemorySessionStore implements SessionStore {
  MemorySessionStore([this.token]);

  String? token;

  @override
  Future<String?> readRefreshToken() async => token;

  @override
  Future<void> saveRefreshToken(String token) async => this.token = token;

  @override
  Future<void> clear() async => token = null;
}

void main() {
  late MockAuthRepository repo;
  late MemorySessionStore store;
  late ProviderContainer container;

  // Notifiers build lazily, so the restore on startup only begins at the first read. Reading here mirrors AuthGate.
  ProviderContainer makeContainer({String? storedToken}) {
    store = MemorySessionStore(storedToken);
    final container = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      sessionStoreProvider.overrideWithValue(store),
    ]);
    container.read(sessionControllerProvider);
    return container;
  }

  setUp(() {
    repo = MockAuthRepository();
  });

  tearDown(() => container.dispose());

  test('signs out when there is no stored refresh token', () async {
    container = makeContainer();

    await Future<void>.delayed(Duration.zero);

    expect(container.read(sessionControllerProvider), AuthStatus.signedOut);
    verifyNever(() => repo.refresh(any()));
  });

  test('restores the session from a stored refresh token on startup', () async {
    when(() => repo.refresh('stored')).thenAnswer((_) async => const AuthSession(accessToken: 'a2', refreshToken: 'r2'));
    container = makeContainer(storedToken: 'stored');

    await Future<void>.delayed(Duration.zero);

    expect(container.read(sessionControllerProvider), AuthStatus.signedIn);
    expect(store.token, 'r2');
    expect(container.read(sessionControllerProvider.notifier).accessToken, 'a2');
  });

  test('a rejected stored token signs the user out and clears it', () async {
    when(() => repo.refresh('stale')).thenThrow(const AuthException('Refresh token is invalid'));
    container = makeContainer(storedToken: 'stale');

    await Future<void>.delayed(Duration.zero);

    expect(container.read(sessionControllerProvider), AuthStatus.signedOut);
    expect(store.token, isNull);
  });

  test('concurrent refreshes share one request, so rotation does not look like reuse', () async {
    final gate = Completer<AuthSession>();
    when(() => repo.refresh(any())).thenAnswer((_) => gate.future);
    container = makeContainer(storedToken: 'stored');
    final controller = container.read(sessionControllerProvider.notifier);

    final first = controller.refreshAccessToken();
    final second = controller.refreshAccessToken();
    gate.complete(const AuthSession(accessToken: 'a3', refreshToken: 'r3'));

    expect(await first, isTrue);
    expect(await second, isTrue);
    verify(() => repo.refresh('stored')).called(1);
  });

  test('a failed sign-in keeps the user signed out and surfaces the message', () async {
    when(() => repo.login(email: any(named: 'email'), password: any(named: 'password')))
        .thenThrow(const AuthException('Invalid email or password'));
    container = makeContainer();
    await Future<void>.delayed(Duration.zero);
    final controller = container.read(sessionControllerProvider.notifier);

    await expectLater(
      controller.signIn(email: 'a@example.com', password: 'wrong'),
      throwsA(isA<AuthException>()),
    );
    expect(container.read(sessionControllerProvider), AuthStatus.signedOut);
  });
}
