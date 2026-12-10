package com.tvtime.backend.exception;

public class EpisodeNotFoundException extends RuntimeException {

	public EpisodeNotFoundException(long episodeId) {
		super("Episode " + episodeId + " does not exist");
	}

}
