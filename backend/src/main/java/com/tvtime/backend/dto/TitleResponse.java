package com.tvtime.backend.dto;

import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;

import java.time.LocalDate;

/** Public API shape of a title. Deliberately omits internal fields such as createdAt and externalId. */
public record TitleResponse(Long id, TitleKind kind, String name, String overview, LocalDate releaseDate) {

	public static TitleResponse from(Title title) {
		return new TitleResponse(title.getId(), title.getKind(), title.getName(), title.getOverview(), title.getReleaseDate());
	}

}
