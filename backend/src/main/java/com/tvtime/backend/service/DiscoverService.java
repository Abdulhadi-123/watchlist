package com.tvtime.backend.service;

import com.tvtime.backend.domain.Title;
import com.tvtime.backend.dto.DiscoverResultResponse;
import com.tvtime.backend.repository.TitleRepository;
import com.tvtime.backend.tmdb.TmdbClient;
import com.tvtime.backend.tmdb.TmdbModels;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/** Search on TMDB, telling the app which results are already in our catalog. */
@Service
public class DiscoverService {

	private final TmdbClient tmdb;
	private final TitleRepository titles;

	public DiscoverService(TmdbClient tmdb, TitleRepository titles) {
		this.tmdb = tmdb;
		this.titles = titles;
	}

	// Deliberately not @Transactional: a transaction would hold a database connection during the TMDB call.
	public List<DiscoverResultResponse> search(String query) {
		List<TmdbModels.ListItem> items = tmdb.search(query.trim(), 1).results().stream()
				.filter(item -> item.kind() != null)
				.toList();
		// One query for all results instead of one per result.
		Map<String, Long> imported = titles.findByExternalIdIn(items.stream().map(i -> String.valueOf(i.id())).toList())
				.stream()
				.collect(Collectors.toMap(t -> key(t.getKind().name(), t.getExternalId()), Title::getId));
		return items.stream()
				.map(item -> DiscoverResultResponse.from(item, imported.get(key(item.kind().name(), String.valueOf(item.id())))))
				.toList();
	}

	private static String key(String kind, String externalId) {
		return kind + ":" + externalId;
	}

}
