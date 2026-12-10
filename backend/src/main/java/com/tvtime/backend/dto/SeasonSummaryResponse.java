package com.tvtime.backend.dto;

/** {@code watchedCount} is for the calling user only. */
public record SeasonSummaryResponse(int seasonNumber, String name, long episodeCount, long watchedCount) {
}
