package com.tvtime.backend.repository;

import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.dto.TitleFilter;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.tmdb.TmdbImages;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Catalog search in plain SQL. The WHERE clause is built from only the filters that are set, always with named
 * parameters (never by pasting user text into SQL), and uses PostgreSQL features JPQL does not have: the pg_trgm
 * similarity operator and its index (V7).
 */
@Repository
public class CatalogQueryRepository {

	private final JdbcClient jdbc;

	public CatalogQueryRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	public List<TitleResponse> find(TitleFilter filter) {
		Map<String, Object> params = new HashMap<>();
		String sql = "select t.id, t.kind, t.name, t.overview, t.release_date, t.poster_path from titles t"
				+ where(filter, params) + orderBy(filter) + " limit :limit offset :offset";
		params.put("limit", filter.size());
		params.put("offset", filter.offset());
		return jdbc.sql(sql).params(params)
				.query((rs, row) -> new TitleResponse(
						rs.getLong("id"),
						TitleKind.valueOf(rs.getString("kind")),
						rs.getString("name"),
						rs.getString("overview"),
						rs.getObject("release_date", LocalDate.class),
						TmdbImages.posterUrl(rs.getString("poster_path"))))
				.list();
	}

	public long count(TitleFilter filter) {
		Map<String, Object> params = new HashMap<>();
		return jdbc.sql("select count(*) from titles t" + where(filter, params)).params(params).query(Long.class).single();
	}

	public List<String> genreNames(long titleId) {
		return jdbc.sql("""
						select g.name from genres g join title_genres tg on tg.genre_id = g.id
						where tg.title_id = :titleId order by g.name""")
				.param("titleId", titleId)
				.query(String.class)
				.list();
	}

	/** Genres that at least one title has, for the filter chips. */
	public List<String> usedGenreNames() {
		return jdbc.sql("""
						select g.name from genres g
						where exists (select 1 from title_genres tg where tg.genre_id = g.id)
						order by g.name""")
				.query(String.class)
				.list();
	}

	private static String where(TitleFilter filter, Map<String, Object> params) {
		List<String> conditions = new ArrayList<>();
		if (filter.query() != null) {
			// Substring match, or close enough to a word in the name (typos). Both can use the trigram index.
			conditions.add("(lower(t.name) like :pattern or :query <% lower(t.name))");
			String query = filter.query().toLowerCase();
			params.put("query", query);
			params.put("pattern", "%" + escapeLike(query) + "%");
		}
		if (filter.kind() != null) {
			conditions.add("t.kind = :kind");
			params.put("kind", filter.kind().name());
		}
		if (filter.year() != null) {
			// A date range instead of extract(year from ...), so the release_date index can be used.
			conditions.add("t.release_date >= make_date(:year, 1, 1) and t.release_date < make_date(:year + 1, 1, 1)");
			params.put("year", filter.year());
		}
		if (filter.genre() != null) {
			conditions.add("""
					exists (select 1 from title_genres tg join genres g on g.id = tg.genre_id
					        where tg.title_id = t.id and lower(g.name) = lower(:genre))""");
			params.put("genre", filter.genre());
		}
		return conditions.isEmpty() ? "" : " where " + String.join(" and ", conditions);
	}

	// Every order ends with the id, so rows with equal names or dates keep a stable order across pages.
	private static String orderBy(TitleFilter filter) {
		return switch (filter.sort()) {
			case RELEVANCE -> " order by word_similarity(:query, lower(t.name)) desc, lower(t.name), t.id";
			case NAME -> " order by lower(t.name), t.id";
			case NEWEST -> " order by t.release_date desc nulls last, t.id desc";
			case ADDED -> " order by t.created_at desc, t.id desc";
		};
	}

	// In LIKE, % and _ are wildcards and \ is the escape character; a search for "100%" means the literal text.
	private static String escapeLike(String text) {
		return text.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
	}

}
