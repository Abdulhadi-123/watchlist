package com.tvtime.backend.exception;

/** TMDB could not be reached or answered with an error. Mapped to 502 Bad Gateway: the fault is upstream, not ours. */
public class TmdbUnavailableException extends RuntimeException {

	public TmdbUnavailableException(String message) {
		super(message);
	}

}
