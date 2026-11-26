import '../../domain/auth/session_store.dart';

/// Keeps the refresh token in memory only. Used on Linux desktop, where no keyring service is
/// guaranteed. The user signs in again after each launch.
class MemorySessionStore implements SessionStore {
  String? _token;

  @override
  Future<String?> readRefreshToken() async => _token;

  @override
  Future<void> saveRefreshToken(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
