import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/auth/session_store.dart';

/// Backed by the platform keychain or keystore (Android Keystore, iOS Keychain, libsecret on Linux).
class SecureSessionStore implements SessionStore {
  static const _key = 'refresh_token';

  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _key);

  @override
  Future<void> saveRefreshToken(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
