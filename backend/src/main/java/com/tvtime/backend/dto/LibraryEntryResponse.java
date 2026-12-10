package com.tvtime.backend.dto;

import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.WatchStatus;

import java.time.Instant;
import java.time.LocalDate;

public record LibraryEntryResponse(
		Long titleId,
		TitleKind kind,
		String name,
		LocalDate releaseDate,
		WatchStatus status,
		Instant addedAt,
		long watchedEpisodes,
		long totalEpisodes
) {
}
