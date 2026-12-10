package com.tvtime.backend.service;

import com.tvtime.backend.domain.Season;
import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.UserTitle;
import com.tvtime.backend.domain.UserTitleId;
import com.tvtime.backend.domain.WatchStatus;
import com.tvtime.backend.domain.WatchStatusRules;
import com.tvtime.backend.dto.LibraryEntryResponse;
import com.tvtime.backend.dto.TrackingResponse;
import com.tvtime.backend.exception.EpisodeNotFoundException;
import com.tvtime.backend.exception.SeasonNotFoundException;
import com.tvtime.backend.exception.TitleNotFoundException;
import com.tvtime.backend.repository.EpisodeRepository;
import com.tvtime.backend.repository.EpisodeWatchRepository;
import com.tvtime.backend.repository.SeasonRepository;
import com.tvtime.backend.repository.TitleRepository;
import com.tvtime.backend.repository.UserTitleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * A user's library and watch progress. Every change runs in one transaction: the watches change, then the
 * status is recomputed from the new counts (WatchStatusRules), so the two can never disagree.
 */
@Service
public class TrackingService {

	private final TitleRepository titles;
	private final SeasonRepository seasons;
	private final EpisodeRepository episodes;
	private final UserTitleRepository library;
	private final EpisodeWatchRepository watches;

	public TrackingService(TitleRepository titles, SeasonRepository seasons, EpisodeRepository episodes,
			UserTitleRepository library, EpisodeWatchRepository watches) {
		this.titles = titles;
		this.seasons = seasons;
		this.episodes = episodes;
		this.library = library;
		this.watches = watches;
	}

	@Transactional(readOnly = true)
	public List<LibraryEntryResponse> library(long userId) {
		return library.findEntries(userId);
	}

	/** Manual status change. Watches are left untouched. */
	@Transactional
	public TrackingResponse setStatus(long userId, long titleId, WatchStatus status) {
		requireTitle(titleId);
		library.upsertStatus(userId, titleId, status.name());
		return progress(userId, titleId, status);
	}

	/** Removes the title and forgets its watch history. Idempotent: removing a missing entry is fine. */
	@Transactional
	public void remove(long userId, long titleId) {
		watches.deleteAllInTitle(userId, titleId);
		library.deleteEntry(userId, titleId);
	}

	@Transactional
	public TrackingResponse watchEpisode(long userId, long episodeId) {
		long titleId = titleIdOfEpisode(episodeId);
		watches.insertOne(userId, episodeId);
		return afterWatching(userId, titleId);
	}

	@Transactional
	public TrackingResponse unwatchEpisode(long userId, long episodeId) {
		long titleId = titleIdOfEpisode(episodeId);
		watches.deleteOne(userId, episodeId);
		return afterUnwatching(userId, requireTitle(titleId));
	}

	@Transactional
	public TrackingResponse watchSeason(long userId, long titleId, int seasonNumber) {
		Season season = requireSeason(titleId, seasonNumber);
		watches.insertAllInSeason(userId, season.getId());
		return afterWatching(userId, titleId);
	}

	@Transactional
	public TrackingResponse unwatchSeason(long userId, long titleId, int seasonNumber) {
		Season season = requireSeason(titleId, seasonNumber);
		watches.deleteAllInSeason(userId, season.getId());
		return afterUnwatching(userId, requireTitle(titleId));
	}

	/** "Mark all watched": every episode of a show, or the movie itself. Always ends COMPLETED. */
	@Transactional
	public TrackingResponse watchTitle(long userId, long titleId) {
		Title title = requireTitle(titleId);
		if (title.getKind() == TitleKind.SHOW) {
			watches.insertAllInTitle(userId, titleId);
		}
		library.upsertStatus(userId, titleId, WatchStatus.COMPLETED.name());
		return progress(userId, titleId, WatchStatus.COMPLETED);
	}

	@Transactional
	public TrackingResponse unwatchTitle(long userId, long titleId) {
		Title title = requireTitle(titleId);
		if (title.getKind() == TitleKind.SHOW) {
			watches.deleteAllInTitle(userId, titleId);
		}
		return afterUnwatching(userId, title);
	}

	private TrackingResponse afterWatching(long userId, long titleId) {
		long watched = watches.countInTitle(userId, titleId);
		long total = episodes.countBySeasonTitleId(titleId);
		WatchStatus status = WatchStatusRules.afterWatching(watched, total);
		library.upsertStatus(userId, titleId, status.name());
		return new TrackingResponse(titleId, status, watched, total);
	}

	private TrackingResponse afterUnwatching(long userId, Title title) {
		WatchStatus current = library.findById(new UserTitleId(userId, title.getId())).map(UserTitle::getStatus).orElse(null);
		WatchStatus next = WatchStatusRules.afterUnwatching(current, title.getKind());
		if (next != null && next != current) {
			library.upsertStatus(userId, title.getId(), next.name());
		}
		return progress(userId, title.getId(), next);
	}

	private TrackingResponse progress(long userId, long titleId, WatchStatus status) {
		return new TrackingResponse(titleId, status, watches.countInTitle(userId, titleId), episodes.countBySeasonTitleId(titleId));
	}

	private Title requireTitle(long titleId) {
		return titles.findById(titleId).orElseThrow(() -> new TitleNotFoundException(titleId));
	}

	private Season requireSeason(long titleId, int seasonNumber) {
		requireTitle(titleId);
		return seasons.findByTitleIdAndSeasonNumber(titleId, seasonNumber)
				.orElseThrow(() -> new SeasonNotFoundException(titleId, seasonNumber));
	}

	private long titleIdOfEpisode(long episodeId) {
		return episodes.findById(episodeId).orElseThrow(() -> new EpisodeNotFoundException(episodeId))
				.getSeason().getTitle().getId();
	}

}
