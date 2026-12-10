package com.tvtime.backend.repository;

import com.tvtime.backend.domain.Season;
import com.tvtime.backend.dto.SeasonSummaryResponse;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface SeasonRepository extends JpaRepository<Season, Long> {

	// One query for every season of a title, with its episode count and how many of those this user watched.
	// Left joins keep seasons with no episodes or no watches (count 0). Avoids one query per season (N+1).
	// count(w.watchedAt), not count(w): with the composite id, count(w) returned the episode count here (seen in
	// tests). A NOT NULL column of w is null exactly when the left join found no watch, so it counts correctly.
	@Query("""
			select new com.tvtime.backend.dto.SeasonSummaryResponse(s.seasonNumber, s.name, count(e), count(w.watchedAt))
			from Season s
			left join Episode e on e.season = s
			left join EpisodeWatch w on w.episode = e and w.id.userId = :userId
			where s.title.id = :titleId
			group by s.id, s.seasonNumber, s.name
			order by s.seasonNumber""")
	List<SeasonSummaryResponse> findSummariesByTitleId(@Param("titleId") long titleId, @Param("userId") long userId);

	Optional<Season> findByTitleIdAndSeasonNumber(long titleId, int seasonNumber);

}
