package com.tvtime.backend.service;

import com.tvtime.backend.domain.Season;
import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.UserTitle;
import com.tvtime.backend.domain.UserTitleId;
import com.tvtime.backend.domain.WatchStatus;
import com.tvtime.backend.dto.EpisodeResponse;
import com.tvtime.backend.dto.SeasonSummaryResponse;
import com.tvtime.backend.dto.TitleDetailResponse;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.exception.SeasonNotFoundException;
import com.tvtime.backend.exception.TitleNotFoundException;
import com.tvtime.backend.repository.EpisodeRepository;
import com.tvtime.backend.repository.EpisodeWatchRepository;
import com.tvtime.backend.repository.SeasonRepository;
import com.tvtime.backend.repository.TitleRepository;
import com.tvtime.backend.repository.UserTitleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** Catalog reads, enriched with the calling user's tracking state. */
@Service
public class TitleService {

	private final TitleRepository titles;
	private final SeasonRepository seasons;
	private final EpisodeRepository episodes;
	private final UserTitleRepository library;
	private final EpisodeWatchRepository watches;

	public TitleService(TitleRepository titles, SeasonRepository seasons, EpisodeRepository episodes,
			UserTitleRepository library, EpisodeWatchRepository watches) {
		this.titles = titles;
		this.seasons = seasons;
		this.episodes = episodes;
		this.library = library;
		this.watches = watches;
	}

	@Transactional(readOnly = true)
	public List<TitleResponse> listTitles() {
		return titles.findAllByOrderByNameAsc().stream().map(TitleResponse::from).toList();
	}

	@Transactional(readOnly = true)
	public TitleDetailResponse getTitle(long id, long userId) {
		Title title = titles.findById(id).orElseThrow(() -> new TitleNotFoundException(id));
		List<SeasonSummaryResponse> seasonSummaries =
				title.getKind() == TitleKind.MOVIE ? List.of() : seasons.findSummariesByTitleId(id, userId);
		WatchStatus status = library.findById(new UserTitleId(userId, id)).map(UserTitle::getStatus).orElse(null);
		return TitleDetailResponse.from(title, seasonSummaries, status);
	}

	@Transactional(readOnly = true)
	public List<EpisodeResponse> listEpisodes(long titleId, int seasonNumber, long userId) {
		if (!titles.existsById(titleId)) {
			throw new TitleNotFoundException(titleId);
		}
		Season season = seasons.findByTitleIdAndSeasonNumber(titleId, seasonNumber)
				.orElseThrow(() -> new SeasonNotFoundException(titleId, seasonNumber));
		// Two queries total: the episodes, and the set of those this user watched.
		Set<Long> watched = new HashSet<>(watches.findWatchedEpisodeIdsInSeason(userId, season.getId()));
		return episodes.findBySeasonIdOrderByEpisodeNumberAsc(season.getId()).stream()
				.map(e -> EpisodeResponse.from(e, watched.contains(e.getId())))
				.toList();
	}

}
