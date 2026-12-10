package com.tvtime.backend.service;

import com.tvtime.backend.domain.Season;
import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.dto.EpisodeResponse;
import com.tvtime.backend.dto.SeasonSummaryResponse;
import com.tvtime.backend.dto.TitleDetailResponse;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.exception.SeasonNotFoundException;
import com.tvtime.backend.exception.TitleNotFoundException;
import com.tvtime.backend.repository.EpisodeRepository;
import com.tvtime.backend.repository.SeasonRepository;
import com.tvtime.backend.repository.TitleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/** Read-only catalog queries. Writes arrive with the TMDB import in M6 (ADR-0009). */
@Service
public class TitleService {

	private final TitleRepository titles;
	private final SeasonRepository seasons;
	private final EpisodeRepository episodes;

	public TitleService(TitleRepository titles, SeasonRepository seasons, EpisodeRepository episodes) {
		this.titles = titles;
		this.seasons = seasons;
		this.episodes = episodes;
	}

	// readOnly lets Postgres and Hibernate skip dirty-checking work for this read.
	@Transactional(readOnly = true)
	public List<TitleResponse> listTitles() {
		return titles.findAllByOrderByNameAsc().stream().map(TitleResponse::from).toList();
	}

	@Transactional(readOnly = true)
	public TitleDetailResponse getTitle(long id) {
		Title title = titles.findById(id).orElseThrow(() -> new TitleNotFoundException(id));
		List<SeasonSummaryResponse> seasonSummaries =
				title.getKind() == TitleKind.MOVIE ? List.of() : seasons.findSummariesByTitleId(id);
		return TitleDetailResponse.from(title, seasonSummaries);
	}

	@Transactional(readOnly = true)
	public List<EpisodeResponse> listEpisodes(long titleId, int seasonNumber) {
		// Checked separately so the client can tell "no such title" from "no such season".
		if (!titles.existsById(titleId)) {
			throw new TitleNotFoundException(titleId);
		}
		Season season = seasons.findByTitleIdAndSeasonNumber(titleId, seasonNumber)
				.orElseThrow(() -> new SeasonNotFoundException(titleId, seasonNumber));
		return episodes.findBySeasonIdOrderByEpisodeNumberAsc(season.getId()).stream().map(EpisodeResponse::from).toList();
	}

}
