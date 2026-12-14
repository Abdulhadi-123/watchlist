import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/auth/authorized_http_client.dart';
import '../data/discover/http_discover_repository.dart';
import '../data/auth/http_auth_repository.dart';
import '../data/auth/memory_session_store.dart';
import '../data/auth/secure_session_store.dart';
import '../data/health/http_health_repository.dart';
import '../data/library/http_library_repository.dart';
import '../data/title/http_title_repository.dart';
import '../domain/auth/auth_repository.dart';
import '../domain/auth/session_store.dart';
import '../domain/discover/discover_repository.dart';
import '../domain/discover/discover_result.dart';
import '../domain/health/health_repository.dart';
import '../domain/library/library_entry.dart';
import '../domain/library/library_repository.dart';
import '../domain/title/catalog_exception.dart';
import '../domain/title/title_detail.dart';
import '../domain/title/title_query.dart';
import '../domain/title/title_repository.dart';
import 'auth/session_controller.dart';
import 'catalog/catalog_controller.dart';
import 'discover/search_query_controller.dart';
import 'library/episodes_controller.dart';
import 'library/title_detail_controller.dart';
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

/// Filter chips for the catalog list (kind, genre, year, sort).
final catalogFilterProvider = NotifierProvider<CatalogFilterController, TitleQuery>(CatalogFilterController.new);

/// The catalog pages loaded so far for the current search text and filters (see CatalogController).
final titlesProvider = AsyncNotifierProvider<CatalogController, CatalogList>(CatalogController.new);

final genresProvider = FutureProvider<List<String>>((ref) => ref.watch(titleRepositoryProvider).fetchGenres());

// Riverpod retries failed providers by default. A 404 will not fix itself, so it is not retried.
Duration? _retryUnlessNotFound(int retryCount, Object error) =>
    error is CatalogNotFoundException || retryCount >= 3 ? null : Duration(milliseconds: 200 * (1 << retryCount));

/// One controller instance per title id (family). autoDispose frees it when the detail screen closes.
final titleDetailProvider = AsyncNotifierProvider.autoDispose.family<TitleDetailController, TitleDetail, int>(
  TitleDetailController.new,
  retry: _retryUnlessNotFound,
);

/// The family key is a record: records compare by value, so equal (titleId, seasonNumber) pairs share one provider.
final episodesProvider = AsyncNotifierProvider.autoDispose.family<EpisodesController, List<Episode>, EpisodesKey>(
  EpisodesController.new,
  retry: _retryUnlessNotFound,
);

final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => HttpLibraryRepository(
    baseUrl: AppConfig.apiBaseUrl,
    client: ref.watch(authorizedClientProvider),
  ),
);

final libraryProvider = FutureProvider.autoDispose<List<LibraryEntry>>(
  (ref) => ref.watch(libraryRepositoryProvider).fetchLibrary(),
);

final discoverRepositoryProvider = Provider<DiscoverRepository>(
  (ref) => HttpDiscoverRepository(
    baseUrl: AppConfig.apiBaseUrl,
    client: ref.watch(authorizedClientProvider),
  ),
);

/// The debounced search text (see SearchQueryController).
final searchQueryProvider = NotifierProvider<SearchQueryController, String>(SearchQueryController.new);

/// Rebuilds whenever the debounced query changes. Riverpod only accepts the result of the latest build: if an older,
/// slower search finishes afterwards, its result is dropped, so stale results never replace newer ones.
/// No retry: a failed search should show its error, and the user's next keystroke tries again anyway.
final discoverResultsProvider = FutureProvider.autoDispose<List<DiscoverResult>>(
  (ref) async {
    final query = ref.watch(searchQueryProvider);
    if (query.length < 2) {
      return const [];
    }
    return ref.watch(discoverRepositoryProvider).search(query);
  },
  retry: (_, _) => null,
);
