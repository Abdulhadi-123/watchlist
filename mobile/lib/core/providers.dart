import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/auth/authorized_http_client.dart';
import '../data/auth/http_auth_repository.dart';
import '../data/auth/memory_session_store.dart';
import '../data/auth/secure_session_store.dart';
import '../data/health/http_health_repository.dart';
import '../data/title/http_title_repository.dart';
import '../domain/auth/auth_repository.dart';
import '../domain/auth/session_store.dart';
import '../domain/health/health_repository.dart';
import '../domain/title/media_title.dart';
import '../domain/title/title_repository.dart';
import 'auth/session_controller.dart';
import 'config/app_config.dart';

/// Composition root: the only place that decides which concrete classes are used.
/// Widgets read these providers and never construct repositories themselves.
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

// Linux desktop has no guaranteed keyring service (libsecret crashes without one), so it keeps the session in memory. See ADR-0007.
final sessionStoreProvider = Provider<SessionStore>(
  (ref) => defaultTargetPlatform == TargetPlatform.linux ? MemorySessionStore() : SecureSessionStore(),
);

final sessionControllerProvider = NotifierProvider<SessionController, AuthStatus>(SessionController.new);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => HttpAuthRepository(
    baseUrl: AppConfig.apiBaseUrl,
    client: ref.watch(httpClientProvider),
  ),
);

/// Adds the bearer token and refreshes it on 401. Used for every call that needs a logged-in user.
final authorizedClientProvider = Provider<http.Client>(
  (ref) => AuthorizedHttpClient(
    inner: ref.watch(httpClientProvider),
    tokens: ref.read(sessionControllerProvider.notifier),
  ),
);

final healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => HttpHealthRepository(
    baseUrl: AppConfig.apiBaseUrl,
    client: ref.watch(httpClientProvider),
  ),
);

final backendHealthProvider = FutureProvider<String>(
  (ref) => ref.watch(healthRepositoryProvider).fetchStatus(),
);

final titleRepositoryProvider = Provider<TitleRepository>(
  (ref) => HttpTitleRepository(
    baseUrl: AppConfig.apiBaseUrl,
    client: ref.watch(authorizedClientProvider),
  ),
);

final titlesProvider = FutureProvider<List<MediaTitle>>(
  (ref) => ref.watch(titleRepositoryProvider).fetchTitles(),
);
