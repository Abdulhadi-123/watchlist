package com.tvtime.backend.service;

import com.tvtime.backend.repository.CatalogImportRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * The database half of an import, in its own bean so its @Transactional works: Spring applies transactions through
 * a proxy, and a call from one method to another inside the same class skips the proxy.
 * The TMDB requests happen before this runs, so no database connection is held while waiting on the network.
 */
@Service
class CatalogWriter {

	private final CatalogImportRepository catalog;

	CatalogWriter(CatalogImportRepository catalog) {
		this.catalog = catalog;
	}

	@Transactional
	long save(ImportedTitle title) {
		long titleId = catalog.upsertTitle(title.kind(), title.externalId(), title.name(), title.overview(),
				title.releaseDate(), title.posterPath(), title.backdropPath());
		catalog.replaceGenres(titleId, title.genres());
		for (ImportedTitle.Season season : title.seasons()) {
			long seasonId = catalog.upsertSeason(titleId, season.number(), season.name());
			for (ImportedTitle.Episode episode : season.episodes()) {
				catalog.upsertEpisode(seasonId, episode.number(), episode.name(), episode.airDate(), episode.runtimeMinutes());
			}
		}
		return titleId;
	}

}
