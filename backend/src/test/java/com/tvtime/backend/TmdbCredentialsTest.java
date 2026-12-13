package com.tvtime.backend;

import com.tvtime.backend.config.TmdbProperties;
import com.tvtime.backend.exception.TmdbUnavailableException;
import com.tvtime.backend.tmdb.TmdbClient;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.time.Duration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** Both TMDB credentials work: the v4 read access token as a Bearer header, the v3 API key as ?api_key=. No Spring. */
class TmdbCredentialsTest {

	static final FakeTmdb tmdb = FakeTmdb.start();

	@BeforeEach
	void setUp() {
		tmdb.reset();
		tmdb.json("/search/multi?query=dune&page=1&include_adult=false", "{\"page\":1,\"total_pages\":1,\"results\":[]}");
	}

	@Test
	void readAccessTokenIsSentAsBearerHeader() {
		assertThat(client(FakeTmdb.TOKEN).search("dune", 1).page()).isEqualTo(1);
	}

	@Test
	void apiKeyIsSentAsQueryParameter() {
		assertThat(client(FakeTmdb.API_KEY).search("dune", 1).page()).isEqualTo(1);
		assertThat(tmdb.hits("/search/multi?query=dune&page=1&include_adult=false")).isEqualTo(1);
	}

	@Test
	void wrongApiKeyIsRejected() {
		assertThatThrownBy(() -> client("ffffffffffffffffffffffffffffffff").search("dune", 1))
				.isInstanceOf(TmdbUnavailableException.class);
	}

	private static TmdbClient client(String credential) {
		return new TmdbClient(new TmdbProperties(credential, tmdb.baseUrl(), Duration.ofSeconds(1), Duration.ofSeconds(2), 1, false));
	}

}
