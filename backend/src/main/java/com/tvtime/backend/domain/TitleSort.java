package com.tvtime.backend.domain;

/** Orders for the catalog list. RELEVANCE (best match first) only applies when there is a search text. */
public enum TitleSort {
	RELEVANCE,
	NAME,
	NEWEST,
	ADDED
}
