package com.tvtime.backend.tmdb;

/** We store TMDB's poster path; clients get a full image URL so they need no TMDB knowledge. */
public final class TmdbImages {

	// w342 is a TMDB-provided width that looks sharp in lists and on the detail screen.
	private static final String POSTER_BASE = "https://image.tmdb.org/t/p/w342";
	// w1280 is the TMDB backdrop width meant for full-width banners.
	private static final String BACKDROP_BASE = "https://image.tmdb.org/t/p/w1280";

	private TmdbImages() {
	}

	public static String posterUrl(String path) {
		return url(POSTER_BASE, path);
	}

	public static String backdropUrl(String path) {
		return url(BACKDROP_BASE, path);
	}

	private static String url(String base, String path) {
		if (path == null || path.isBlank()) {
			return null;
		}
		return path.startsWith("http") ? path : base + path;
	}

}
