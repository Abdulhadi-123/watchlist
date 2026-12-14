package com.tvtime.backend.dto;

import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.WatchStatus;
import com.tvtime.backend.tmdb.TmdbImages;

import java.time.LocalDate;
import java.util.List;

/** {@code libraryStatus} is the caller's status, or null when the title is not in their library. */
public record TitleDetailResponse(
		Long id,
		TitleKind kind,
		String name,
		String overview,
		LocalDate releaseDate,
		String posterUrl,
		String backdropUrl,
		List<String> genres,
		List<SeasonSummaryResponse> seasons,
		WatchStatus libraryStatus
) {

	public static TitleDetailResponse from(Title title, List<String> genres, List<SeasonSummaryResponse> seasons,
			WatchStatus libraryStatus) {
		return new TitleDetailResponse(title.getId(), title.getKind(), title.getName(), title.getOverview(),
				title.getReleaseDate(), TmdbImages.posterUrl(title.getPosterPath()),
				TmdbImages.backdropUrl(title.getBackdropPath()), genres, seasons, libraryStatus);
	}

}
