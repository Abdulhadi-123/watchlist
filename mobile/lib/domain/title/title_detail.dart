import 'media_title.dart';

class SeasonSummary {
  const SeasonSummary({required this.seasonNumber, this.name, required this.episodeCount});

  final int seasonNumber;
  final String? name;
  final int episodeCount;

  String get displayName => name ?? 'Season $seasonNumber';
}

/// A title plus its seasons. Movies always have an empty [seasons] list.
class TitleDetail {
  const TitleDetail({required this.title, required this.seasons});

  final MediaTitle title;
  final List<SeasonSummary> seasons;
}

class Episode {
  const Episode({
    required this.id,
    required this.episodeNumber,
    required this.name,
    this.airDate,
    this.runtimeMinutes,
  });

  final int id;
  final int episodeNumber;
  final String name;
  final DateTime? airDate;
  final int? runtimeMinutes;
}
