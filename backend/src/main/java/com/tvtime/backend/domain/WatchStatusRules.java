package com.tvtime.backend.domain;

/**
 * Automatic status transitions (ADR-0010). Pure functions with no Spring or database access, so every rule is
 * unit-tested directly. Manual status changes bypass these rules.
 */
public final class WatchStatusRules {

	private WatchStatusRules() {
	}

	/** After episodes were marked watched: all watched means COMPLETED, anything else (even from DROPPED) WATCHING. */
	public static WatchStatus afterWatching(long watchedEpisodes, long totalEpisodes) {
		return totalEpisodes > 0 && watchedEpisodes >= totalEpisodes ? WatchStatus.COMPLETED : WatchStatus.WATCHING;
	}

	/**
	 * After something was unmarked: a COMPLETED show goes back to WATCHING, a COMPLETED movie back to WATCHLIST.
	 * Other statuses stay as they are, and a title outside the library ({@code null}) stays outside.
	 */
	public static WatchStatus afterUnwatching(WatchStatus current, TitleKind kind) {
		if (current != WatchStatus.COMPLETED) {
			return current;
		}
		return kind == TitleKind.MOVIE ? WatchStatus.WATCHLIST : WatchStatus.WATCHING;
	}

}
