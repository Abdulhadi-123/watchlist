package com.tvtime.backend.dto;

import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;

import java.time.LocalDate;
import java.util.List;

/** One title with its season summaries. Movies always have an empty season list. */
public record TitleDetailResponse(
		Long id,
		TitleKind kind,
		String name,
		String overview,
		LocalDate releaseDate,
		List<SeasonSummaryResponse> seasons
) {

	public static TitleDetailResponse from(Title title, List<SeasonSummaryResponse> seasons) {
		return new TitleDetailResponse(title.getId(), title.getKind(), title.getName(), title.getOverview(),
				title.getReleaseDate(), seasons);
	}

}
