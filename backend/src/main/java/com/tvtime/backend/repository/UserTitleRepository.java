package com.tvtime.backend.repository;

import com.tvtime.backend.domain.UserTitle;
import com.tvtime.backend.domain.UserTitleId;
import com.tvtime.backend.dto.LibraryEntryResponse;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface UserTitleRepository extends JpaRepository<UserTitle, UserTitleId> {

	// Insert-or-update in one atomic statement. Two concurrent requests cannot both insert and hit the
	// primary key, which a "find, then save" in Java would allow.
	@Modifying
	@Query(value = """
			insert into user_titles (user_id, title_id, status) values (:userId, :titleId, :status)
			on conflict (user_id, title_id) do update set status = excluded.status""", nativeQuery = true)
	void upsertStatus(@Param("userId") long userId, @Param("titleId") long titleId, @Param("status") String status);

	@Modifying
	@Query("delete from UserTitle ut where ut.id.userId = :userId and ut.id.titleId = :titleId")
	void deleteEntry(@Param("userId") long userId, @Param("titleId") long titleId);

	// Progress is derived at read time from episode_watches, never stored, so it cannot go stale.
	@Query("""
			select new com.tvtime.backend.dto.LibraryEntryResponse(t.id, t.kind, t.name, t.releaseDate, t.posterPath, ut.status, ut.addedAt,
				(select count(w) from EpisodeWatch w where w.id.userId = :userId and w.episode.season.title = t),
				(select count(e) from Episode e where e.season.title = t))
			from UserTitle ut join ut.title t
			where ut.id.userId = :userId
			order by ut.addedAt desc, t.name""")
	List<LibraryEntryResponse> findEntries(@Param("userId") long userId);

}
