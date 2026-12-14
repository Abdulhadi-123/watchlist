package com.tvtime.backend.service;

import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.repository.TitleRepository;
import com.tvtime.backend.tmdb.TmdbClient;
import com.tvtime.backend.tmdb.TmdbModels;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Objects;

/**
 * Imports a TMDB title into our catalog. Importing is idempotent: the title is keyed by (kind, TMDB id), so importing
 * again refreshes it (new episodes, corrected names, genres) instead of creating a copy.
 */
@Service
public class CatalogImportService {

	private static final int MAX_GENRE_LENGTH = 50;

	private final TmdbClient tmdb;
	private final CatalogWriter writer;
	private final TitleRepository titles;

	public CatalogImportService(TmdbClient tmdb, CatalogWriter writer, TitleRepository titles) {
		this.tmdb = tmdb;
		this.writer = writer;
		this.titles = titles;
	}

	public TitleResponse importTitle(TitleKind kind, long tmdbId) {
		ImportedTitle imported = kind == TitleKind.MOVIE ? fromMovie(tmdb.movie(tmdbId)) : fromShow(tmdb.show(tmdbId));
		long id = writer.save(imported);
		return titles.findById(id).map(TitleResponse::from).orElseThrow();
	}

	/** For background jobs: skips titles refreshed within {@code maxAge}. Returns true if it imported. */
	public boolean importIfStale(TitleKind kind, long tmdbId, Duration maxAge) {
		Instant freshAfter = Instant.now().minus(maxAge);
		boolean fresh = titles.findByKindAndExternalId(kind, String.valueOf(tmdbId))
				.map(Title::getLastSyncedAt)
				.filter(synced -> synced.isAfter(freshAfter))
				.isPresent();
		if (fresh) {
			return false;
		}
		importTitle(kind, tmdbId);
		return true;
	}

	private static ImportedTitle fromMovie(TmdbModels.Movie movie) {
		return new ImportedTitle(TitleKind.MOVIE, String.valueOf(movie.id()), titleName(movie.title()), movie.overview(),
				TmdbModels.date(movie.releaseDate()), movie.posterPath(), movie.backdropPath(), genres(movie.genres()), List.of());
	}

	private ImportedTitle fromShow(TmdbModels.Show show) {
		// Season 0 is TMDB's "Specials". It is skipped: otherwise nobody could reach Completed without watching extras.
		List<Integer> seasonNumbers = show.seasons() == null ? List.of() : show.seasons().stream()
				.map(TmdbModels.SeasonSummary::seasonNumber)
				.filter(n -> n > 0)
				.toList();
		List<ImportedTitle.Season> seasons = tmdb.seasons(show.id(), seasonNumbers).stream()
				.map(CatalogImportService::season)
				.toList();
		return new ImportedTitle(TitleKind.SHOW, String.valueOf(show.id()), titleName(show.name()), show.overview(),
				TmdbModels.date(show.firstAirDate()), show.posterPath(), show.backdropPath(), genres(show.genres()), seasons);
	}

	private static ImportedTitle.Season season(TmdbModels.Season season) {
		List<ImportedTitle.Episode> episodes = season.episodes() == null ? List.of() : season.episodes().stream()
				.filter(e -> e.episodeNumber() >= 1)
				.map(e -> new ImportedTitle.Episode(
						e.episodeNumber(),
						limit(isBlank(e.name()) ? "Episode " + e.episodeNumber() : e.name()),
						TmdbModels.date(e.airDate()),
						// The schema requires a positive runtime; TMDB uses 0 or null for unknown.
						e.runtime() == null || e.runtime() <= 0 ? null : e.runtime()))
				.toList();
		String name = isBlank(season.name()) ? "Season " + season.seasonNumber() : limit(season.name());
		return new ImportedTitle.Season(season.seasonNumber(), name, episodes);
	}

	private static List<String> genres(List<TmdbModels.Genre> genres) {
		return genres == null ? List.of() : genres.stream()
				.map(TmdbModels.Genre::name)
				.filter(name -> !isBlank(name))
				.map(String::trim)
				.map(name -> name.length() <= MAX_GENRE_LENGTH ? name : name.substring(0, MAX_GENRE_LENGTH))
				.distinct()
				.toList();
	}

	private static String titleName(String name) {
		return limit(Objects.requireNonNullElse(name, "Untitled"));
	}

	// Our name columns are VARCHAR(255); TMDB has no such limit.
	private static String limit(String value) {
		return value.length() <= 255 ? value : value.substring(0, 255);
	}

	private static boolean isBlank(String value) {
		return value == null || value.isBlank();
	}

}
