package com.tvtime.backend.exception;

public class TmdbNotFoundException extends RuntimeException {

	public TmdbNotFoundException() {
		super("That title does not exist on TMDB");
	}

}
