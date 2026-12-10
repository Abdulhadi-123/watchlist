package com.tvtime.backend.repository;

import com.tvtime.backend.domain.Season;
import com.tvtime.backend.dto.SeasonSummaryResponse;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface SeasonRepository extends JpaRepository<Season, Long> {

	// One query returns every season with its episode count. Loading each season's episodes and counting
	// them in Java would run one extra query per season (the N+1 problem). See docs/milestones/04.
	@Query("""
			select new com.tvtime.backend.dto.SeasonSummaryResponse(s.seasonNumber, s.name, count(e))
			from Season s left join Episode e on e.season = s
			where s.title.id = :titleId
			group by s.id, s.seasonNumber, s.name
			order by s.seasonNumber""")
	List<SeasonSummaryResponse> findSummariesByTitleId(@Param("titleId") long titleId);

	Optional<Season> findByTitleIdAndSeasonNumber(long titleId, int seasonNumber);

}
