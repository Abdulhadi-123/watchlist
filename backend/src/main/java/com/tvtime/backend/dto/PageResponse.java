package com.tvtime.backend.dto;

import java.util.List;

/** One page of a longer list. {@code page} is zero-based; the client asks for the next page until page + 1 == totalPages. */
public record PageResponse<T>(List<T> items, int page, int size, long totalItems, int totalPages) {

	public static <T> PageResponse<T> of(List<T> items, int page, int size, long totalItems) {
		return new PageResponse<>(items, page, size, totalItems, (int) ((totalItems + size - 1) / size));
	}

}
