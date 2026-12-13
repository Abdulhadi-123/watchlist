package com.tvtime.backend.dto;

import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.tmdb.TmdbImages;
import com.tvtime.backend.tmdb.TmdbModels;

import java.time.LocalDate;

/** A TMDB search result. {@code titleId} is our catalog id if it was imported already, otherwise null. */
public record DiscoverResultResponse(
		long tmdbId,
		TitleKind kind,
		String name,
		String overview,
		LocalDate releaseDate,
		String posterUrl,
		Long titleId
) {

	public static DiscoverResultResponse from(TmdbModels.ListItem item, Long titleId) {
		return new DiscoverResultResponse(item.id(), item.kind(), item.displayName(), item.overview(), item.date(),
				TmdbImages.posterUrl(item.posterPath()), titleId);
	}

}
