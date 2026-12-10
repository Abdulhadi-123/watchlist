package com.tvtime.backend.exception;

public class TitleNotFoundException extends RuntimeException {

	public TitleNotFoundException(long titleId) {
		super("Title " + titleId + " does not exist");
	}

}
