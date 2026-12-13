package com.tvtime.backend.dto;

import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.WatchStatus;
import com.tvtime.backend.tmdb.TmdbImages;

import java.time.Instant;
import java.time.LocalDate;

public record LibraryEntryResponse(
		Long titleId,
		TitleKind kind,
		String name,
		LocalDate releaseDate,
		String posterUrl,
		WatchStatus status,
		Instant addedAt,
		long watchedEpisodes,
		long totalEpisodes
) {

	// The JPQL constructor expression passes the stored poster path; turn it into a full URL here.
	public LibraryEntryResponse {
		posterUrl = TmdbImages.posterUrl(posterUrl);
	}

}
