package com.tvtime.backend;

import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.WatchStatus;
import com.tvtime.backend.dto.EpisodeResponse;
import com.tvtime.backend.dto.LibraryEntryResponse;
import com.tvtime.backend.dto.RegisterRequest;
import com.tvtime.backend.dto.SeasonSummaryResponse;
import com.tvtime.backend.dto.StatusRequest;
import com.tvtime.backend.dto.TitleDetailResponse;
import com.tvtime.backend.dto.PageResponse;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.dto.TokenResponse;
import com.tvtime.backend.dto.TrackingResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Import;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.UUID;

import static com.tvtime.backend.domain.WatchStatus.COMPLETED;
import static com.tvtime.backend.domain.WatchStatus.DROPPED;
import static com.tvtime.backend.domain.WatchStatus.WATCHING;
import static com.tvtime.backend.domain.WatchStatus.WATCHLIST;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Library and watch progress against the dev seed. Breaking Bad has 5 episodes (season 1: 3, season 2: 2).
 * Every test registers a fresh user, so tests never see each other's data.
 */
@Import(TestcontainersConfiguration.class)
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = "JWT_SECRET=test-only-secret-key-at-least-32-characters")
@ActiveProfiles("dev")
class TrackingApiTest {

	@LocalServerPort
	int port;

	RestClient client;
	long breakingBad;
	long inception;

	@BeforeEach
	void setUp() {
		client = newUser();
		breakingBad = idOf("Breaking Bad");
		inception = idOf("Inception");
	}

	@Test
	void libraryStartsEmptyAndSettingAStatusAddsTheTitle() {
		assertThat(library(client)).isEmpty();

		TrackingResponse response = client.put().uri("/api/v1/me/library/{id}", inception)
				.body(new StatusRequest(WATCHLIST)).retrieve().body(TrackingResponse.class);

		assertThat(response).isEqualTo(new TrackingResponse(inception, WATCHLIST, 0, 0));
		assertThat(library(client)).singleElement().satisfies(entry -> {
			assertThat(entry.name()).isEqualTo("Inception");
			assertThat(entry.kind()).isEqualTo(TitleKind.MOVIE);
			assertThat(entry.status()).isEqualTo(WATCHLIST);
		});
	}

	@Test
	void watchingTheFirstEpisodeAddsTheShowAsWatching() {
		long pilot = episodes(1).getFirst().id();

		assertThat(put("/api/v1/me/episodes/{id}/watched", pilot)).isEqualTo(new TrackingResponse(breakingBad, WATCHING, 1, 5));
		assertThat(library(client)).singleElement().satisfies(entry -> {
			assertThat(entry.status()).isEqualTo(WATCHING);
			assertThat(entry.watchedEpisodes()).isEqualTo(1);
			assertThat(entry.totalEpisodes()).isEqualTo(5);
		});
		assertThat(episodes(1)).extracting(EpisodeResponse::watched).containsExactly(true, false, false);
	}

	@Test
	void watchingTheLastEpisodeCompletesAndUnwatchingReopens() {
		assertThat(put("/api/v1/me/library/{id}/seasons/{n}/watched", breakingBad, 1).status()).isEqualTo(WATCHING);
		assertThat(put("/api/v1/me/library/{id}/seasons/{n}/watched", breakingBad, 2))
				.isEqualTo(new TrackingResponse(breakingBad, COMPLETED, 5, 5));

		long lastEpisode = episodes(2).getLast().id();
		assertThat(delete("/api/v1/me/episodes/{id}/watched", lastEpisode))
				.isEqualTo(new TrackingResponse(breakingBad, WATCHING, 4, 5));
	}

	@Test
	void markAllWatchedIsIdempotentAndShowsInTheDetail() {
		put("/api/v1/me/library/{id}/watched", breakingBad);
		assertThat(put("/api/v1/me/library/{id}/watched", breakingBad)).isEqualTo(new TrackingResponse(breakingBad, COMPLETED, 5, 5));

		TitleDetailResponse detail = client.get().uri("/api/v1/titles/{id}", breakingBad).retrieve().body(TitleDetailResponse.class);
		assertThat(detail.libraryStatus()).isEqualTo(COMPLETED);
		assertThat(detail.seasons()).extracting(SeasonSummaryResponse::watchedCount).containsExactly(3L, 2L);
	}

	@Test
	void unwatchingASeasonOnlyClearsThatSeason() {
		put("/api/v1/me/library/{id}/watched", breakingBad);

		assertThat(delete("/api/v1/me/library/{id}/seasons/{n}/watched", breakingBad, 2))
				.isEqualTo(new TrackingResponse(breakingBad, WATCHING, 3, 5));
	}

	@Test
	void aMovieTogglesBetweenCompletedAndWatchlist() {
		assertThat(put("/api/v1/me/library/{id}/watched", inception)).isEqualTo(new TrackingResponse(inception, COMPLETED, 0, 0));
		assertThat(delete("/api/v1/me/library/{id}/watched", inception)).isEqualTo(new TrackingResponse(inception, WATCHLIST, 0, 0));
	}

	@Test
	void aDroppedShowResumesWhenAnEpisodeIsWatched() {
		client.put().uri("/api/v1/me/library/{id}", breakingBad).body(new StatusRequest(DROPPED)).retrieve().toBodilessEntity();

		assertThat(put("/api/v1/me/episodes/{id}/watched", episodes(1).getFirst().id()).status()).isEqualTo(WATCHING);
	}

	@Test
	void removingFromTheLibraryForgetsProgress() {
		put("/api/v1/me/library/{id}/seasons/{n}/watched", breakingBad, 1);

		client.delete().uri("/api/v1/me/library/{id}", breakingBad).retrieve().toBodilessEntity();

		assertThat(library(client)).isEmpty();
		TitleDetailResponse detail = client.get().uri("/api/v1/titles/{id}", breakingBad).retrieve().body(TitleDetailResponse.class);
		assertThat(detail.libraryStatus()).isNull();
		assertThat(detail.seasons()).extracting(SeasonSummaryResponse::watchedCount).containsOnly(0L);
	}

	@Test
	void usersOnlySeeTheirOwnProgress() {
		put("/api/v1/me/library/{id}/watched", breakingBad);

		RestClient other = newUser();
		assertThat(library(other)).isEmpty();
		TitleDetailResponse detail = other.get().uri("/api/v1/titles/{id}", breakingBad).retrieve().body(TitleDetailResponse.class);
		assertThat(detail.libraryStatus()).isNull();
		assertThat(detail.seasons()).extracting(SeasonSummaryResponse::watchedCount).containsOnly(0L);
	}

	@Test
	void unknownTargetsAreNotFound() {
		assertStatus(() -> put("/api/v1/me/episodes/{id}/watched", 999999), 404);
		assertStatus(() -> put("/api/v1/me/library/{id}/seasons/{n}/watched", breakingBad, 9), 404);
		assertStatus(() -> client.put().uri("/api/v1/me/library/999999").body(new StatusRequest(WATCHLIST))
				.retrieve().toBodilessEntity(), 404);
	}

	@Test
	void invalidStatusIsBadRequest() {
		assertStatus(() -> client.put().uri("/api/v1/me/library/{id}", inception).contentType(MediaType.APPLICATION_JSON)
				.body("{\"status\":\"FINISHED\"}").retrieve().toBodilessEntity(), 400);
		assertStatus(() -> client.put().uri("/api/v1/me/library/{id}", inception).contentType(MediaType.APPLICATION_JSON)
				.body("{}").retrieve().toBodilessEntity(), 400);
	}

	@Test
	void trackingRequiresAuthentication() {
		RestClient anonymous = RestClient.create("http://localhost:" + port);
		assertStatus(() -> anonymous.get().uri("/api/v1/me/library").retrieve().toBodilessEntity(), 401);
	}

	private RestClient newUser() {
		TokenResponse tokens = RestClient.create("http://localhost:" + port).post().uri("/api/v1/auth/register")
				.body(new RegisterRequest("user-" + UUID.randomUUID() + "@example.com", "correct-horse-battery", "Tracker"))
				.retrieve().body(TokenResponse.class);
		return RestClient.builder().baseUrl("http://localhost:" + port)
				.defaultHeader(HttpHeaders.AUTHORIZATION, "Bearer " + tokens.accessToken())
				.build();
	}

	private TrackingResponse put(String uri, Object... vars) {
		return client.put().uri(uri, vars).retrieve().body(TrackingResponse.class);
	}

	private TrackingResponse delete(String uri, Object... vars) {
		return client.delete().uri(uri, vars).retrieve().body(TrackingResponse.class);
	}

	private static List<LibraryEntryResponse> library(RestClient as) {
		return as.get().uri("/api/v1/me/library").retrieve().body(new ParameterizedTypeReference<>() {
		});
	}

	private List<EpisodeResponse> episodes(int season) {
		return client.get().uri("/api/v1/titles/{id}/seasons/{n}/episodes", breakingBad, season)
				.retrieve().body(new ParameterizedTypeReference<>() {
				});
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
