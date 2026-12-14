package com.tvtime.backend.tmdb;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.tvtime.backend.domain.TitleKind;

import java.time.LocalDate;
import java.util.List;

/**
 * TMDB's JSON, field for field, for the parts we use. These records describe TMDB's wire format only: the import
 * maps them into our own tables, and the API answers with our own DTOs.
 * Dates are kept as strings because TMDB sends "" for unknown dates.
 */
public final class TmdbModels {

	private TmdbModels() {
	}

	public static LocalDate date(String value) {
		return value == null || value.isBlank() ? null : LocalDate.parse(value);
	}

	@JsonIgnoreProperties(ignoreUnknown = true)
	public record Page(int page, @JsonProperty("total_pages") int totalPages, List<ListItem> results) {
	}

	/** A search or popular-list entry. Movies have title/release_date, shows have name/first_air_date. */
	@JsonIgnoreProperties(ignoreUnknown = true)
	public record ListItem(
			long id,
			@JsonProperty("media_type") String mediaType,
			String title,
			String name,
			String overview,
			@JsonProperty("release_date") String releaseDate,
			@JsonProperty("first_air_date") String firstAirDate,
			@JsonProperty("poster_path") String posterPath
	) {

		/** "movie" or "tv" in search results; null for people (and for popular lists, which have no media_type). */
		public TitleKind kind() {
			if ("movie".equals(mediaType)) {
				return TitleKind.MOVIE;
			}
			return "tv".equals(mediaType) ? TitleKind.SHOW : null;
		}

		public String displayName() {
			return title != null ? title : name;
		}

		public LocalDate date() {
			return TmdbModels.date(releaseDate != null ? releaseDate : firstAirDate);
		}
	}

	@JsonIgnoreProperties(ignoreUnknown = true)
	public record Genre(String name) {
	}

	@JsonIgnoreProperties(ignoreUnknown = true)
	public record Movie(
			long id,
			String title,
			String overview,
			@JsonProperty("release_date") String releaseDate,
			@JsonProperty("poster_path") String posterPath,
			@JsonProperty("backdrop_path") String backdropPath,
			List<Genre> genres
	) {
	}

	@JsonIgnoreProperties(ignoreUnknown = true)
	public record Show(
			long id,
			String name,
			String overview,
			@JsonProperty("first_air_date") String firstAirDate,
			@JsonProperty("poster_path") String posterPath,
			@JsonProperty("backdrop_path") String backdropPath,
			List<Genre> genres,
			List<SeasonSummary> seasons
	) {
	}

	@JsonIgnoreProperties(ignoreUnknown = true)
	public record SeasonSummary(@JsonProperty("season_number") int seasonNumber) {
	}

	@JsonIgnoreProperties(ignoreUnknown = true)
	public record Season(@JsonProperty("season_number") int seasonNumber, String name, List<Episode> episodes) {
	}

	@JsonIgnoreProperties(ignoreUnknown = true)
	public record Episode(
			@JsonProperty("episode_number") int episodeNumber,
			String name,
			@JsonProperty("air_date") String airDate,
			Integer runtime
	) {
	}

}
