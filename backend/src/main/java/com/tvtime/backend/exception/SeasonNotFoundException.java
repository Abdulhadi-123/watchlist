package com.tvtime.backend.exception;

public class SeasonNotFoundException extends RuntimeException {

	public SeasonNotFoundException(long titleId, int seasonNumber) {
		super("Title " + titleId + " has no season " + seasonNumber);
	}

}
