package com.tvtime.backend;

import com.tvtime.backend.dto.EpisodeResponse;
import com.tvtime.backend.dto.RegisterRequest;
import com.tvtime.backend.dto.SeasonSummaryResponse;
import com.tvtime.backend.dto.TitleDetailResponse;
import com.tvtime.backend.dto.PageResponse;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.dto.TokenResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Import;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpHeaders;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** End-to-end tests of the read-only catalog against the dev seed data (R__dev_seed.sql). */
@Import(TestcontainersConfiguration.class)
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = "JWT_SECRET=test-only-secret-key-at-least-32-characters")
@ActiveProfiles("dev")
class CatalogApiTest {

	@LocalServerPort
	int port;

	RestClient client;

	@BeforeEach
	void signIn() {
		RestClient anonymous = RestClient.create("http://localhost:" + port);
		TokenResponse tokens = anonymous.post().uri("/api/v1/auth/register")
				.body(new RegisterRequest("user-" + UUID.randomUUID() + "@example.com", "correct-horse-battery", "Catalog Tester"))
				.retrieve().body(TokenResponse.class);
		client = RestClient.builder().baseUrl("http://localhost:" + port)
				.defaultHeader(HttpHeaders.AUTHORIZATION, "Bearer " + tokens.accessToken())
				.build();
	}

	@Test
	void showDetailListsSeasonsWithEpisodeCounts() {
		TitleDetailResponse detail = client.get().uri("/api/v1/titles/{id}", idOf("Breaking Bad"))
				.retrieve().body(TitleDetailResponse.class);

		assertThat(detail.name()).isEqualTo("Breaking Bad");
		assertThat(detail.seasons()).containsExactly(
				new SeasonSummaryResponse(1, "Season 1", 3, 0),
				new SeasonSummaryResponse(2, "Season 2", 2, 0));
	}

	@Test
	void movieDetailHasNoSeasons() {
		TitleDetailResponse detail = client.get().uri("/api/v1/titles/{id}", idOf("Inception"))
				.retrieve().body(TitleDetailResponse.class);

		assertThat(detail.releaseDate()).isEqualTo(LocalDate.of(2010, 7, 16));
		assertThat(detail.seasons()).isEmpty();
	}

	@Test
	void listsEpisodesOfOneSeasonInOrder() {
		List<EpisodeResponse> episodes = client.get()
				.uri("/api/v1/titles/{id}/seasons/{n}/episodes", idOf("Breaking Bad"), 1)
				.retrieve().body(new ParameterizedTypeReference<>() {
				});

		assertThat(episodes).extracting(EpisodeResponse::episodeNumber).containsExactly(1, 2, 3);
		assertThat(episodes.getFirst().name()).isEqualTo("Pilot");
		assertThat(episodes.getFirst().runtimeMinutes()).isEqualTo(58);
	}

	@Test
	void unknownTitleIsNotFound() {
		assertStatus(() -> client.get().uri("/api/v1/titles/999999").retrieve().body(String.class), 404);
		assertStatus(() -> client.get().uri("/api/v1/titles/999999/seasons/1/episodes").retrieve().body(String.class), 404);
	}

	@Test
	void unknownSeasonIsNotFound() {
		assertStatus(() -> client.get().uri("/api/v1/titles/{id}/seasons/9/episodes", idOf("Breaking Bad"))
				.retrieve().body(String.class), 404);
	}

	@Test
	void invalidPathParametersAreBadRequests() {
		assertStatus(() -> client.get().uri("/api/v1/titles/0").retrieve().body(String.class), 400);
		assertStatus(() -> client.get().uri("/api/v1/titles/abc").retrieve().body(String.class), 400);
		assertStatus(() -> client.get().uri("/api/v1/titles/{id}/seasons/-1/episodes", idOf("Breaking Bad"))
				.retrieve().body(String.class), 400);
	}

	@Test
	void detailRequiresAuthentication() {
		RestClient anonymous = RestClient.create("http://localhost:" + port);
		assertStatus(() -> anonymous.get().uri("/api/v1/titles/1").retrieve().body(String.class), 401);
	}

	@Test
	void discoverWithoutTmdbTokenIsServiceUnavailable() {
		// The default test config has no TMDB_API_TOKEN: the feature is off, not broken.
		assertThatThrownBy(() -> client.get().uri("/api/v1/discover/search?query=x").retrieve().toBodilessEntity())
				.isInstanceOfSatisfying(org.springframework.web.client.HttpServerErrorException.class,
						e -> assertThat(e.getStatusCode().value()).isEqualTo(503));
	}

	private long idOf(String name) {
		List<TitleResponse> titles = client.get().uri("/api/v1/titles?size=50").retrieve().body(new ParameterizedTypeReference<PageResponse<TitleResponse>>() {
		}).items();
		return titles.stream().filter(t -> t.name().equals(name)).findFirst().orElseThrow().id();
	}

	private static void assertStatus(Runnable call, int status) {
		assertThatThrownBy(call::run).isInstanceOfSatisfying(HttpClientErrorException.class,
				e -> assertThat(e.getStatusCode().value()).isEqualTo(status));
	}

}
