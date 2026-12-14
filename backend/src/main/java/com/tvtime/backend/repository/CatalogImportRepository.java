package com.tvtime.backend.repository;

import com.tvtime.backend.domain.TitleKind;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;

/**
 * Catalog writes for TMDB imports, as plain SQL upserts through JdbcClient.
 * JPA's "find, then insert or update" would need a query per row and would fail when two users import the same
 * title at the same moment (both find nothing, both insert, one hits the unique constraint). An upsert
 * (INSERT ... ON CONFLICT DO UPDATE) is one atomic statement per row and cannot race.
 * JdbcClient joins the surrounding @Transactional transaction, so a whole import commits or rolls back together.
 */
@Repository
public class CatalogImportRepository {

	private final JdbcClient jdbc;

	public CatalogImportRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	public long upsertTitle(TitleKind kind, String externalId, String name, String overview, LocalDate releaseDate,
			String posterPath, String backdropPath) {
		return jdbc.sql("""
						insert into titles (kind, external_id, name, overview, release_date, poster_path, backdrop_path, last_synced_at)
						values (:kind, :externalId, :name, :overview, :releaseDate, :posterPath, :backdropPath, now())
						on conflict (kind, external_id) do update set
						    name = excluded.name,
						    overview = excluded.overview,
						    release_date = excluded.release_date,
						    poster_path = excluded.poster_path,
						    backdrop_path = excluded.backdrop_path,
						    last_synced_at = excluded.last_synced_at
						returning id""")
				.param("kind", kind.name())
				.param("externalId", externalId)
				.param("name", name)
				.param("overview", overview)
				.param("releaseDate", releaseDate)
				.param("posterPath", posterPath)
				.param("backdropPath", backdropPath)
				.query(Long.class)
				.single();
	}

	/** Makes the title's genres exactly {@code names}: creates unknown genres, links new ones, unlinks dropped ones. */
	public void replaceGenres(long titleId, List<String> names) {
		if (names.isEmpty()) {
			jdbc.sql("delete from title_genres where title_id = :titleId").param("titleId", titleId).update();
			return;
		}
		for (String name : names) {
			jdbc.sql("insert into genres (name) values (:name) on conflict (name) do nothing").param("name", name).update();
		}
		// A collection parameter expands to one placeholder per element: name in (?, ?, ?).
		jdbc.sql("""
						delete from title_genres
						where title_id = :titleId and genre_id not in (select id from genres where name in (:names))""")
				.param("titleId", titleId)
				.param("names", names)
				.update();
		jdbc.sql("""
						insert into title_genres (title_id, genre_id)
						select :titleId, id from genres where name in (:names)
						on conflict do nothing""")
				.param("titleId", titleId)
				.param("names", names)
				.update();
	}

	public long upsertSeason(long titleId, int seasonNumber, String name) {
		return jdbc.sql("""
						insert into seasons (title_id, season_number, name)
						values (:titleId, :seasonNumber, :name)
						on conflict (title_id, season_number) do update set name = excluded.name
						returning id""")
				.param("titleId", titleId)
				.param("seasonNumber", seasonNumber)
				.param("name", name)
				.query(Long.class)
				.single();
	}

	// Existing episodes keep their id, so users' watch checkmarks (episode_watches) survive a re-import.
	public void upsertEpisode(long seasonId, int episodeNumber, String name, LocalDate airDate, Integer runtimeMinutes) {
		jdbc.sql("""
						insert into episodes (season_id, episode_number, name, air_date, runtime_minutes)
						values (:seasonId, :episodeNumber, :name, :airDate, :runtime)
						on conflict (season_id, episode_number) do update set
						    name = excluded.name,
						    air_date = excluded.air_date,
						    runtime_minutes = excluded.runtime_minutes""")
				.param("seasonId", seasonId)
				.param("episodeNumber", episodeNumber)
				.param("name", name)
				.param("airDate", airDate)
				.param("runtime", runtimeMinutes)
				.update();
	}

}
