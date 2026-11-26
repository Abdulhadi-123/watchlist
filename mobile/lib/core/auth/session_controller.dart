import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth/authorized_http_client.dart';
import '../../domain/auth/auth_exception.dart';
import '../../domain/auth/auth_session.dart';
import '../providers.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Owns the session: sign-in, sign-out, restoring after a restart, and renewing access tokens.
class SessionController extends Notifier<AuthStatus> implements TokenRefresher {
  String? _accessToken;
  Future<bool>? _inFlightRefresh;

  @override
  AuthStatus build() {
    Future.microtask(_restore);
    return AuthStatus.unknown;
  }

  @override
  String? get accessToken => _accessToken;

  Future<void> signIn({required String email, required String password}) async {
    final session = await ref.read(authRepositoryProvider).login(email: email, password: password);
    await _adopt(session);
  }

  Future<void> register({required String email, required String password, required String displayName}) async {
    final session = await ref.read(authRepositoryProvider).register(
          email: email,
          password: password,
          displayName: displayName,
        );
    await _adopt(session);
  }

  Future<void> signOut() async {
    final refreshToken = await ref.read(sessionStoreProvider).readRefreshToken();
    await _endSession();
    if (refreshToken != null) {
      // Best effort. The local session is already cleared, so a network failure here is not worth showing.
      try {
        await ref.read(authRepositoryProvider).logout(refreshToken);
      } catch (_) {}
    }
  }

  /// Concurrent 401s share one refresh. Refresh tokens rotate, so two parallel refreshes with the same
  /// token would look like reuse to the backend, which would revoke the whole session.
  @override
  Future<bool> refreshAccessToken() => _inFlightRefresh ??= _refreshOnce().whenComplete(() => _inFlightRefresh = null);

  Future<bool> _refreshOnce() async {
    final refreshToken = await ref.read(sessionStoreProvider).readRefreshToken();
    if (refreshToken == null) {
      await _endSession();
      return false;
    }
    try {
      await _adopt(await ref.read(authRepositoryProvider).refresh(refreshToken));
      return true;
    } on AuthException {
      // The backend rejected the refresh token. A network error is not caught here, so the stored token survives it.
      await _endSession();
      return false;
    }
  }

  Future<void> _restore() async {
    try {
      await refreshAccessToken();
    } catch (_) {
      state = AuthStatus.signedOut;
    }
  }

  Future<void> _adopt(AuthSession session) async {
    _accessToken = session.accessToken;
    await ref.read(sessionStoreProvider).saveRefreshToken(session.refreshToken);
    state = AuthStatus.signedIn;
  }

  Future<void> _endSession() async {
    _accessToken = null;
    await ref.read(sessionStoreProvider).clear();
    ref.invalidate(titlesProvider);
    state = AuthStatus.signedOut;
  }
}
