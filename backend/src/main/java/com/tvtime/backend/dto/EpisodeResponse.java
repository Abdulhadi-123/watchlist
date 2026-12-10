package com.tvtime.backend.dto;

import com.tvtime.backend.domain.Episode;

import java.time.LocalDate;

public record EpisodeResponse(Long id, int episodeNumber, String name, LocalDate airDate, Integer runtimeMinutes) {

	public static EpisodeResponse from(Episode episode) {
		return new EpisodeResponse(episode.getId(), episode.getEpisodeNumber(), episode.getName(),
				episode.getAirDate(), episode.getRuntimeMinutes());
	}

}
