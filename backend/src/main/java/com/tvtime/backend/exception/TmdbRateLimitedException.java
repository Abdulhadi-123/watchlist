package com.tvtime.backend.exception;

import java.time.Duration;

/** TMDB answered 429 Too Many Requests. Mapped to 503 with a Retry-After header. */
public class TmdbRateLimitedException extends TmdbUnavailableException {

	private final Duration retryAfter;

	public TmdbRateLimitedException(Duration retryAfter) {
		super("TMDB is rate limiting requests. Try again shortly.");
		this.retryAfter = retryAfter;
	}

	public Duration getRetryAfter() {
		return retryAfter;
	}

}
