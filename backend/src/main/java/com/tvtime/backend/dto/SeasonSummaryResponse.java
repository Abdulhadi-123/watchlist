package com.tvtime.backend.dto;

/** A season as shown on a title's detail page. Built directly by a JPQL constructor expression (SeasonRepository). */
public record SeasonSummaryResponse(int seasonNumber, String name, long episodeCount) {
}
