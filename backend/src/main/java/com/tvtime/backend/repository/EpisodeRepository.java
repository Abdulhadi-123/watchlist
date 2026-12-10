package com.tvtime.backend.repository;

import com.tvtime.backend.domain.Episode;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface EpisodeRepository extends JpaRepository<Episode, Long> {

	List<Episode> findBySeasonIdOrderByEpisodeNumberAsc(long seasonId);

	// Derived query: the name walks episode.season.title.id.
	long countBySeasonTitleId(long titleId);

}
