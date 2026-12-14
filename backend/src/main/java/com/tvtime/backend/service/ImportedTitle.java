package com.tvtime.backend.service;

import com.tvtime.backend.domain.TitleKind;

import java.time.LocalDate;
import java.util.List;

/** A title as we want to store it, already translated from TMDB's format and cleaned up. */
record ImportedTitle(TitleKind kind, String externalId, String name, String overview, LocalDate releaseDate,
		String posterPath, String backdropPath, List<String> genres, List<Season> seasons) {

	record Season(int number, String name, List<Episode> episodes) {
	}

	record Episode(int number, String name, LocalDate airDate, Integer runtimeMinutes) {
	}

}
