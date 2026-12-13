package com.tvtime.backend.repository;

import com.tvtime.backend.domain.TitleKind;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;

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
			String posterPath) {
		return jdbc.sql("""
						insert into titles (kind, external_id, name, overview, release_date, poster_path, last_synced_at)
						values (:kind, :externalId, :name, :overview, :releaseDate, :posterPath, now())
						on conflict (kind, external_id) do update set
						    name = excluded.name,
						    overview = excluded.overview,
						    release_date = excluded.release_date,
						    poster_path = excluded.poster_path,
						    last_synced_at = excluded.last_synced_at
						returning id""")
				.param("kind", kind.name())
				.param("externalId", externalId)
				.param("name", name)
				.param("overview", overview)
				.param("releaseDate", releaseDate)
				.param("posterPath", posterPath)
				.query(Long.class)
				.single();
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
