package com.tvtime.backend.dto;

import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.tmdb.TmdbImages;

import java.time.LocalDate;

/** Public API shape of a title. Deliberately omits internal fields such as createdAt and externalId. */
public record TitleResponse(Long id, TitleKind kind, String name, String overview, LocalDate releaseDate, String posterUrl) {

	public static TitleResponse from(Title title) {
		return new TitleResponse(title.getId(), title.getKind(), title.getName(), title.getOverview(), title.getReleaseDate(),
				TmdbImages.posterUrl(title.getPosterPath()));
	}

}
