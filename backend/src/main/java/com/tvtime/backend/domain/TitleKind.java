package com.tvtime.backend.domain;

/** Must match the CHECK constraint on titles.kind in V2__create_catalog.sql. */
public enum TitleKind {
	SHOW,
	MOVIE
}
