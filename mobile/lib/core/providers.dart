import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/health/http_health_repository.dart';
import '../data/title/http_title_repository.dart';
import '../domain/health/health_repository.dart';
import '../domain/title/media_title.dart';
import '../domain/title/title_repository.dart';
import 'config/app_config.dart';

/// Composition root: the only place that decides which concrete classes are used.
/// Widgets read these providers and never construct repositories themselves.
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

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
    client: ref.watch(httpClientProvider),
  ),
);

final titlesProvider = FutureProvider<List<MediaTitle>>(
  (ref) => ref.watch(titleRepositoryProvider).fetchTitles(),
);
