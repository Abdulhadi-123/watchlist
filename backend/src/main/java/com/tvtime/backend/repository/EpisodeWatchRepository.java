package com.tvtime.backend.repository;

import com.tvtime.backend.domain.EpisodeWatch;
import com.tvtime.backend.domain.EpisodeWatchId;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

/**
 * Inserts use ON CONFLICT DO NOTHING: marking an already-watched episode is a no-op, not an error (idempotency).
 * Season and whole-show marks are one INSERT ... SELECT each, however many episodes they cover.
 */
public interface EpisodeWatchRepository extends JpaRepository<EpisodeWatch, EpisodeWatchId> {

	@Modifying
	@Query(value = "insert into episode_watches (user_id, episode_id) values (:userId, :episodeId) on conflict do nothing",
			nativeQuery = true)
	void insertOne(@Param("userId") long userId, @Param("episodeId") long episodeId);

	@Modifying
	@Query(value = """
			insert into episode_watches (user_id, episode_id)
			select :userId, e.id from episodes e where e.season_id = :seasonId
			on conflict do nothing""", nativeQuery = true)
	void insertAllInSeason(@Param("userId") long userId, @Param("seasonId") long seasonId);

	@Modifying
	@Query(value = """
			insert into episode_watches (user_id, episode_id)
			select :userId, e.id from episodes e join seasons s on s.id = e.season_id where s.title_id = :titleId
			on conflict do nothing""", nativeQuery = true)
	void insertAllInTitle(@Param("userId") long userId, @Param("titleId") long titleId);

	@Modifying
	@Query("delete from EpisodeWatch w where w.id.userId = :userId and w.id.episodeId = :episodeId")
	void deleteOne(@Param("userId") long userId, @Param("episodeId") long episodeId);

	@Modifying
	@Query("""
			delete from EpisodeWatch w where w.id.userId = :userId
			and w.id.episodeId in (select e.id from Episode e where e.season.id = :seasonId)""")
	void deleteAllInSeason(@Param("userId") long userId, @Param("seasonId") long seasonId);

	@Modifying
	@Query("""
			delete from EpisodeWatch w where w.id.userId = :userId
			and w.id.episodeId in (select e.id from Episode e where e.season.title.id = :titleId)""")
	void deleteAllInTitle(@Param("userId") long userId, @Param("titleId") long titleId);

	@Query("select count(w) from EpisodeWatch w where w.id.userId = :userId and w.episode.season.title.id = :titleId")
	long countInTitle(@Param("userId") long userId, @Param("titleId") long titleId);

	@Query("select w.id.episodeId from EpisodeWatch w where w.id.userId = :userId and w.episode.season.id = :seasonId")
	List<Long> findWatchedEpisodeIdsInSeason(@Param("userId") long userId, @Param("seasonId") long seasonId);

}
