import '../library/watch_status.dart';
import 'media_title.dart';

class SeasonSummary {
  const SeasonSummary({
    required this.seasonNumber,
    this.name,
    required this.episodeCount,
    this.watchedCount = 0,
  });

  final int seasonNumber;
  final String? name;
  final int episodeCount;
  final int watchedCount;

  String get displayName => name ?? 'Season $seasonNumber';

  bool get fullyWatched => episodeCount > 0 && watchedCount >= episodeCount;

  SeasonSummary copyWith({int? watchedCount}) => SeasonSummary(
        seasonNumber: seasonNumber,
        name: name,
        episodeCount: episodeCount,
        watchedCount: watchedCount ?? this.watchedCount,
      );
}

/// A title plus its genres and seasons. Movies always have an empty [seasons] list.
/// [libraryStatus] is null when the title is not in the user's library.
class TitleDetail {
  const TitleDetail({
    required this.title,
    this.genres = const [],
    required this.seasons,
    this.libraryStatus,
    this.backdropUrl,
  });

  final MediaTitle title;

  /// Wide banner image (TMDB), or null when the title has none.
  final String? backdropUrl;
  final List<String> genres;
  final List<SeasonSummary> seasons;
  final WatchStatus? libraryStatus;

  bool get allWatched => seasons.isNotEmpty && seasons.every((s) => s.fullyWatched);

  // Status is passed explicitly (not `status ?? this.libraryStatus`) because null is a meaningful value.
  TitleDetail copyWith({List<SeasonSummary>? seasons, required WatchStatus? libraryStatus}) =>
      TitleDetail(
        title: title,
        genres: genres,
        seasons: seasons ?? this.seasons,
        libraryStatus: libraryStatus,
        backdropUrl: backdropUrl,
      );
}

class Episode {
  const Episode({
    required this.id,
    required this.episodeNumber,
    required this.name,
    this.airDate,
    this.runtimeMinutes,
    this.watched = false,
  });

  final int id;
  final int episodeNumber;
  final String name;
  final DateTime? airDate;
  final int? runtimeMinutes;
  final bool watched;

  Episode copyWith({required bool watched}) => Episode(
        id: id,
        episodeNumber: episodeNumber,
        name: name,
        airDate: airDate,
        runtimeMinutes: runtimeMinutes,
        watched: watched,
      );
}
