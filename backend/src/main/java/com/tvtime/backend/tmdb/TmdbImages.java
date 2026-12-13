package com.tvtime.backend.tmdb;

/** We store TMDB's poster path; clients get a full image URL so they need no TMDB knowledge. */
public final class TmdbImages {

	// w342 is a TMDB-provided width that looks sharp in lists and on the detail screen.
	private static final String POSTER_BASE = "https://image.tmdb.org/t/p/w342";

	private TmdbImages() {
	}

	public static String posterUrl(String path) {
		if (path == null || path.isBlank()) {
			return null;
		}
		return path.startsWith("http") ? path : POSTER_BASE + path;
	}

}
