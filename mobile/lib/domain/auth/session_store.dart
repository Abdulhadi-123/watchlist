/// Persists the refresh token across app restarts. Only the refresh token is stored; the
/// short-lived access token stays in memory.
abstract class SessionStore {
  Future<String?> readRefreshToken();

  Future<void> saveRefreshToken(String token);

  Future<void> clear();
}
