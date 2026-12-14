package com.tvtime.backend;

import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.domain.WatchStatus;
import com.tvtime.backend.dto.DiscoverResultResponse;
import com.tvtime.backend.dto.ImportRequest;
import com.tvtime.backend.dto.RegisterRequest;
import com.tvtime.backend.dto.SeasonSummaryResponse;
import com.tvtime.backend.dto.TitleDetailResponse;
import com.tvtime.backend.dto.PageResponse;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.dto.TokenResponse;
import com.tvtime.backend.dto.TrackingResponse;
import com.tvtime.backend.service.PopularTitlesJob;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.cache.CacheManager;
import org.springframework.context.annotation.Import;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.function.Consumer;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * TMDB search, import and the popular-titles job against FakeTmdb. The dev seed already holds Breaking Bad
 * (show 1396) and Inception (movie 27205). Tests share one database, so each uses its own TMDB ids.
 */
@Import(TestcontainersConfiguration.class)
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = {
		"JWT_SECRET=test-only-secret-key-at-least-32-characters",
		"app.tmdb.api-token=" + FakeTmdb.TOKEN,
		"app.tmdb.popular-cron=-",
		"app.tmdb.sync-on-startup=false"})
@ActiveProfiles("dev")
class TmdbApiTest {

	static final FakeTmdb tmdb = FakeTmdb.start();

	@DynamicPropertySource
	static void tmdbUrl(DynamicPropertyRegistry registry) {
		registry.add("app.tmdb.base-url", tmdb::baseUrl);
	}

	@LocalServerPort
	int port;

	@Autowired
	CacheManager caches;

	@Autowired
	PopularTitlesJob popularJob;

	RestClient client;

	@BeforeEach
	void setUp() {
		tmdb.reset();
		clearCaches();
		client = newUser();
	}

	@Test
	void searchReturnsMoviesAndShowsAndMarksImportedOnes() {
		tmdb.json("/search/multi?query=breaking&page=1&include_adult=false", """
				{"page":1,"total_pages":1,"results":[
				  {"id":1396,"media_type":"tv","name":"Breaking Bad","first_air_date":"2008-01-20","poster_path":"/bb.jpg"},
				  {"id":95396,"media_type":"movie","title":"Same Number as Severance","release_date":""},
				  {"id":17419,"media_type":"person","name":"Bryan Cranston"}]}""");

		List<DiscoverResultResponse> results = search("breaking");

		assertThat(results).hasSize(2);
		assertThat(results.get(0)).isEqualTo(new DiscoverResultResponse(1396, TitleKind.SHOW, "Breaking Bad", null,
				LocalDate.of(2008, 1, 20), "https://image.tmdb.org/t/p/w342/bb.jpg", idOf("Breaking Bad")));
		// Movie 95396 is a different title from show 95396 (Severance), so it is not "already imported".
		assertThat(results.get(1).kind()).isEqualTo(TitleKind.MOVIE);
		assertThat(results.get(1).titleId()).isNull();
		assertThat(results.get(1).releaseDate()).isNull();
	}

	@Test
	void repeatedSearchesAreServedFromTheCache() {
		tmdb.json("/search/multi?query=cached&page=1&include_adult=false", "{\"page\":1,\"total_pages\":1,\"results\":[]}");

		search("cached");
		search("cached");

		assertThat(tmdb.hits("/search/multi?query=cached&page=1&include_adult=false")).isEqualTo(1);
	}

	@Test
	void importingAShowStoresSeasonsAndEpisodesButNotSpecials() {
		stubShow(500, "Fake Show", 2, 1);

		TitleResponse imported = importTitle(TitleKind.SHOW, 500);

		assertThat(imported.kind()).isEqualTo(TitleKind.SHOW);
		assertThat(imported.name()).isEqualTo("Fake Show");
		assertThat(imported.posterUrl()).isEqualTo("https://image.tmdb.org/t/p/w342/500.jpg");
		TitleDetailResponse detail = detail(imported.id());
		assertThat(detail.seasons()).extracting(SeasonSummaryResponse::seasonNumber).containsExactly(1, 2);
		assertThat(detail.seasons()).extracting(SeasonSummaryResponse::episodeCount).containsExactly(2L, 1L);
		assertThat(detail.seasons().get(1).name()).isEqualTo("Season 2");
		assertThat(detail.genres()).containsExactly("Comedy", "Drama");
		assertThat(detail.backdropUrl()).isEqualTo("https://image.tmdb.org/t/p/w1280/wide-500-1.jpg");
		// One request for the show, one for all its seasons.
		assertThat(tmdb.hits("/tv/500")).isEqualTo(1);
		assertThat(tmdb.hits("/tv/500?append_to_response=season/1,season/2")).isEqualTo(1);
	}

	@Test
	void reimportingRefreshesTheTitleAndKeepsWatches() {
		stubShow(600, "Old Name", 2, 1);
		long id = importTitle(TitleKind.SHOW, 600).id();
		client.put().uri("/api/v1/me/library/{id}/seasons/1/watched", id).retrieve().body(TrackingResponse.class);

		// TMDB now knows a new episode and a corrected name.
		stubShow(600, "New Name", 2, 2);
		clearCaches();
		TitleResponse again = importTitle(TitleKind.SHOW, 600);

		assertThat(again.id()).isEqualTo(id);
		assertThat(again.name()).isEqualTo("New Name");
		TitleDetailResponse detail = detail(id);
		assertThat(detail.seasons()).extracting(SeasonSummaryResponse::episodeCount).containsExactly(2L, 2L);
		assertThat(detail.seasons()).extracting(SeasonSummaryResponse::watchedCount).containsExactly(2L, 0L);
		assertThat(detail.libraryStatus()).isEqualTo(WatchStatus.WATCHING);
		// The new import replaces the backdrop too.
		assertThat(detail.backdropUrl()).isEqualTo("https://image.tmdb.org/t/p/w1280/wide-600-2.jpg");
	}

	@Test
	void moviesAreKeyedByKindAndTmdbId() {
		tmdb.json("/movie/27205", """
				{"id":27205,"title":"Inception","overview":"Dreams.","release_date":"2010-07-15","poster_path":"/inc.jpg"}""");
		tmdb.json("/movie/1396", "{\"id\":1396,\"title\":\"Same Number, Different Title\",\"release_date\":\"\"}");

		TitleResponse inception = importTitle(TitleKind.MOVIE, 27205);
		TitleResponse other = importTitle(TitleKind.MOVIE, 1396);

		assertThat(inception.id()).isEqualTo(idOf("Inception"));
		assertThat(inception.posterUrl()).isEqualTo("https://image.tmdb.org/t/p/w342/inc.jpg");
		assertThat(other.id()).isNotEqualTo(idOf("Breaking Bad"));
		assertThat(other.kind()).isEqualTo(TitleKind.MOVIE);
	}

	@Test
	void aRateLimitIsRetriedOnce() {
		String path = "/search/multi?query=busy&page=1&include_adult=false";
		tmdb.replies(path, tooManyRequests(), new FakeTmdb.Reply(200, "{\"page\":1,\"total_pages\":1,\"results\":[]}", Map.of()));

		assertThat(search("busy")).isEmpty();
		assertThat(tmdb.hits(path)).isEqualTo(2);
	}

	@Test
	void aRepeatedRateLimitIsServiceUnavailable() {
		String path = "/search/multi?query=overloaded&page=1&include_adult=false";
		tmdb.replies(path, tooManyRequests());

		assertFailure(() -> search("overloaded"), e -> {
			assertThat(e.getStatusCode().value()).isEqualTo(503);
			assertThat(e.getResponseHeaders().getFirst(HttpHeaders.RETRY_AFTER)).isNotNull();
		});
		assertThat(tmdb.hits(path)).isEqualTo(2);
	}

	@Test
	void tmdbErrorsAreBadGateway() {
		tmdb.replies("/search/multi?query=down&page=1&include_adult=false", new FakeTmdb.Reply(500, "{}", Map.of()));

		assertFailure(() -> search("down"), e -> assertThat(e.getStatusCode().value()).isEqualTo(502));
	}

	@Test
	void unknownTmdbIdsAreNotFound() {
		assertFailure(() -> importTitle(TitleKind.MOVIE, 424242), e -> assertThat(e.getStatusCode().value()).isEqualTo(404));
	}

	@Test
	void invalidRequestsAreBadRequest() {
		assertFailure(() -> search(" "), e -> assertThat(e.getStatusCode().value()).isEqualTo(400));
		assertFailure(() -> client.post().uri("/api/v1/titles/import").contentType(MediaType.APPLICATION_JSON)
				.body("{\"kind\":\"SHOW\"}").retrieve().toBodilessEntity(), e -> assertThat(e.getStatusCode().value()).isEqualTo(400));
	}

	@Test
	void discoverRequiresAuthentication() {
		RestClient anonymous = RestClient.create("http://localhost:" + port);
		assertFailure(() -> anonymous.get().uri("/api/v1/discover/search?query=x").retrieve().toBodilessEntity(),
				e -> assertThat(e.getStatusCode().value()).isEqualTo(401));
	}

	@Test
	void popularJobImportsMoviesAndShowsAndSkipsFreshOnes() {
		tmdb.json("/movie/popular?page=1", "{\"page\":1,\"total_pages\":1,\"results\":[{\"id\":700,\"title\":\"Popular Movie\"}]}");
		tmdb.json("/tv/popular?page=1", "{\"page\":1,\"total_pages\":1,\"results\":[{\"id\":800,\"name\":\"Popular Show\"}]}");
		tmdb.json("/movie/700", "{\"id\":700,\"title\":\"Popular Movie\",\"release_date\":\"2024-05-01\"}");
		stubShow(800, "Popular Show", 3, 0);

		assertThat(popularJob.importPopular()).isEqualTo(2);
		assertThat(titles()).extracting(TitleResponse::name).contains("Popular Movie", "Popular Show");
		// Both were just synced, so the next run downloads nothing.
		assertThat(popularJob.importPopular()).isZero();
		assertThat(tmdb.hits("/movie/700")).isEqualTo(1);
	}

	/** A show with seasons 0 (specials), 1 and optionally 2, with the given episode counts. */
	private static void stubShow(long id, String name, int season1Episodes, int season2Episodes) {
		boolean hasSeason2 = season2Episodes > 0;
		tmdb.json("/tv/" + id, """
				{"id":%d,"name":"%s","overview":"About %s","first_air_date":"2020-01-01","poster_path":"/%d.jpg","backdrop_path":"/wide-%d-%d.jpg","genres":[{"id":18,"name":"Drama"},{"id":35,"name":"Comedy"}],
				 "seasons":[{"season_number":0},{"season_number":1}%s]}"""
				.formatted(id, name, name, id, id, season2Episodes, hasSeason2 ? ",{\"season_number\":2}" : ""));
		String season2 = hasSeason2 ? ",\"season/2\":{\"season_number\":2,\"name\":\"\",\"episodes\":" + episodes(season2Episodes) + "}" : "";
		tmdb.json("/tv/" + id + "?append_to_response=season/1" + (hasSeason2 ? ",season/2" : ""),
				"{\"id\":%d,\"season/1\":{\"season_number\":1,\"name\":\"Season 1\",\"episodes\":%s}%s}"
						.formatted(id, episodes(season1Episodes), season2));
	}

	private static String episodes(int count) {
		StringBuilder json = new StringBuilder("[");
		for (int n = 1; n <= count; n++) {
			json.append(n > 1 ? "," : "")
					.append("{\"episode_number\":%d,\"name\":\"Episode %d\",\"air_date\":\"2020-01-0%d\",\"runtime\":%d}"
							.formatted(n, n, Math.min(n, 9), n == 1 ? 0 : 45));
		}
		return json.append("]").toString();
	}

	private static FakeTmdb.Reply tooManyRequests() {
		return new FakeTmdb.Reply(429, "{\"status_message\":\"Rate limit\"}", Map.of("Retry-After", "0"));
	}

	private void clearCaches() {
		caches.getCacheNames().forEach(name -> Objects.requireNonNull(caches.getCache(name)).clear());
	}

	private List<DiscoverResultResponse> search(String query) {
		return client.get().uri("/api/v1/discover/search?query={q}", query).retrieve().body(new ParameterizedTypeReference<>() {
		});
	}

	private TitleResponse importTitle(TitleKind kind, long tmdbId) {
		return client.post().uri("/api/v1/titles/import").body(new ImportRequest(kind, tmdbId)).retrieve().body(TitleResponse.class);
	}

	private TitleDetailResponse detail(long id) {
		return client.get().uri("/api/v1/titles/{id}", id).retrieve().body(TitleDetailResponse.class);
	}

	private List<TitleResponse> titles() {
		return client.get().uri("/api/v1/titles?size=50").retrieve().body(new ParameterizedTypeReference<PageResponse<TitleResponse>>() {
		}).items();
	}

	private long idOf(String name) {
		return titles().stream().filter(t -> t.name().equals(name)).findFirst().orElseThrow().id();
	}

	private RestClient newUser() {
		TokenResponse tokens = RestClient.create("http://localhost:" + port).post().uri("/api/v1/auth/register")
				.body(new RegisterRequest("user-" + UUID.randomUUID() + "@example.com", "correct-horse-battery", "Importer"))
				.retrieve().body(TokenResponse.class);
		return RestClient.builder().baseUrl("http://localhost:" + port)
				.defaultHeader(HttpHeaders.AUTHORIZATION, "Bearer " + tokens.accessToken())
				.build();
	}

	private static void assertFailure(Runnable call, Consumer<RestClientResponseException> check) {
		assertThatThrownBy(call::run).isInstanceOfSatisfying(RestClientResponseException.class, check::accept);
	}

}
