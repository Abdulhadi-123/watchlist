package com.tvtime.backend.dto;

import com.tvtime.backend.domain.TitleKind;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

/** The kind is required because TMDB ids are only unique per kind (movie 1396 is not show 1396). */
public record ImportRequest(@NotNull TitleKind kind, @Positive long tmdbId) {
}
