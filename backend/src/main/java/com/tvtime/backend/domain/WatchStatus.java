package com.tvtime.backend.domain;

/** A user's state for one title in their library. Matches the CHECK constraint on {@code user_titles.status} (V3). */
public enum WatchStatus {
	WATCHLIST,
	WATCHING,
	COMPLETED,
	DROPPED
}
