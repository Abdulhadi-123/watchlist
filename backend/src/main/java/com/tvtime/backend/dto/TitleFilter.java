package com.tvtime.backend.dto;

import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.TitleSort;

/**
 * What the catalog list should contain: every field except page/size is optional. Blank texts count as absent.
 * Without an explicit sort, a search is ordered by relevance and a plain listing by name.
 */
public record TitleFilter(String query, TitleKind kind, String genre, Integer year, TitleSort sort, int page, int size) {

	public TitleFilter {
		query = clean(query);
		genre = clean(genre);
		if (sort == null || (sort == TitleSort.RELEVANCE && query == null)) {
			sort = query == null ? TitleSort.NAME : TitleSort.RELEVANCE;
		}
	}

	public long offset() {
		return (long) page * size;
	}

	private static String clean(String value) {
		return value == null || value.isBlank() ? null : value.trim();
	}

}
