/// The tokens returned by a successful login, registration, or refresh.
class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}
