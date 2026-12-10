package com.tvtime.backend.dto;

import com.tvtime.backend.domain.WatchStatus;

/**
 * Returned by every tracking change, so the client learns the resulting status (which may have changed
 * automatically) without a second request. {@code status} is null when the title is not in the library.
 */
public record TrackingResponse(long titleId, WatchStatus status, long watchedEpisodes, long totalEpisodes) {
}
