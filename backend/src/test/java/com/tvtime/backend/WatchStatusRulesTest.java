package com.tvtime.backend;

import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.WatchStatus;
import com.tvtime.backend.domain.WatchStatusRules;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

/** Plain unit tests: the rules are pure functions, so no Spring context or database is needed. */
class WatchStatusRulesTest {

	@Test
	void partialProgressIsWatching() {
		assertThat(WatchStatusRules.afterWatching(1, 5)).isEqualTo(WatchStatus.WATCHING);
	}

	@Test
	void allEpisodesWatchedIsCompleted() {
		assertThat(WatchStatusRules.afterWatching(5, 5)).isEqualTo(WatchStatus.COMPLETED);
	}

	@Test
	void showWithoutEpisodesIsNeverAutoCompleted() {
		assertThat(WatchStatusRules.afterWatching(0, 0)).isEqualTo(WatchStatus.WATCHING);
	}

	@Test
	void unwatchingReopensCompletedTitles() {
		assertThat(WatchStatusRules.afterUnwatching(WatchStatus.COMPLETED, TitleKind.SHOW)).isEqualTo(WatchStatus.WATCHING);
		assertThat(WatchStatusRules.afterUnwatching(WatchStatus.COMPLETED, TitleKind.MOVIE)).isEqualTo(WatchStatus.WATCHLIST);
	}

	@Test
	void unwatchingKeepsOtherStatuses() {
		assertThat(WatchStatusRules.afterUnwatching(WatchStatus.DROPPED, TitleKind.SHOW)).isEqualTo(WatchStatus.DROPPED);
		assertThat(WatchStatusRules.afterUnwatching(WatchStatus.WATCHING, TitleKind.SHOW)).isEqualTo(WatchStatus.WATCHING);
		assertThat(WatchStatusRules.afterUnwatching(null, TitleKind.SHOW)).isNull();
	}

}
