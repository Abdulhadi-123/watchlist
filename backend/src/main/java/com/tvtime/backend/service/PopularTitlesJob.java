package com.tvtime.backend.service;

import com.tvtime.backend.config.TmdbProperties;
import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.exception.TmdbNotFoundException;
import com.tvtime.backend.exception.TmdbUnavailableException;
import com.tvtime.backend.repository.TitleRepository;
import com.tvtime.backend.tmdb.TmdbClient;
import com.tvtime.backend.tmdb.TmdbModels;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.Duration;

/**
 * Keeps the catalog stocked: once a day, imports TMDB's popular movies and shows. Titles refreshed in the last
 * 20 hours are skipped, so a restart does not re-download everything.
 */
@Component
public class PopularTitlesJob {

	private static final Logger log = LoggerFactory.getLogger(PopularTitlesJob.class);
	private static final Duration FRESH_FOR = Duration.ofHours(20);

	private final TmdbClient tmdb;
	private final CatalogImportService importer;
	private final TitleRepository titles;
	private final TmdbProperties properties;

	public PopularTitlesJob(TmdbClient tmdb, CatalogImportService importer, TitleRepository titles,
			TmdbProperties properties) {
		this.tmdb = tmdb;
		this.importer = importer;
		this.titles = titles;
		this.properties = properties;
	}

	// The cron is configurable (app.tmdb.popular-cron); "-" disables it, which the tests use.
	@Scheduled(cron = "${app.tmdb.popular-cron}", zone = "UTC")
	public void daily() {
		importPopular();
	}

	/** First run on a fresh database, in the background (@Async) so the server is usable immediately. */
	@Async
	@EventListener(ApplicationReadyEvent.class)
	public void onStartup() {
		if (properties.syncOnStartup() && tmdb.isConfigured() && !titles.existsByLastSyncedAtIsNotNull()) {
			importPopular();
		}
	}

	/** Returns how many titles were imported or refreshed. */
	public int importPopular() {
		if (!tmdb.isConfigured()) {
			log.info("No TMDB credential (TMDB_API_TOKEN or TMDB_API_KEY); skipping popular titles import");
			return 0;
		}
		int imported = 0;
		try {
			for (TitleKind kind : TitleKind.values()) {
				for (int page = 1; page <= properties.popularPages(); page++) {
					for (TmdbModels.ListItem item : tmdb.popular(kind, page).results()) {
						imported += importOne(kind, item.id()) ? 1 : 0;
					}
				}
			}
		} catch (TmdbUnavailableException e) {
			// Stop instead of hammering a failing or rate-limiting TMDB; tomorrow's run continues.
			log.warn("Stopped popular titles import after {} titles: {}", imported, e.getMessage());
			return imported;
		}
		log.info("Imported {} popular titles from TMDB", imported);
		return imported;
	}

	private boolean importOne(TitleKind kind, long tmdbId) {
		try {
			return importer.importIfStale(kind, tmdbId, FRESH_FOR);
		} catch (TmdbNotFoundException e) {
			log.warn("TMDB {} {} disappeared during import", kind, tmdbId);
			return false;
		}
	}

}
