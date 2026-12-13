package com.tvtime.backend.exception;

/** No TMDB_API_TOKEN is set. Mapped to 503: the feature exists but is switched off on this server. */
public class TmdbNotConfiguredException extends RuntimeException {

	public TmdbNotConfiguredException() {
		super("TMDB is not configured on this server (set TMDB_API_TOKEN or TMDB_API_KEY)");
	}

}
