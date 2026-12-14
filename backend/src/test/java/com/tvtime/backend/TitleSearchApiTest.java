package com.tvtime.backend;

import com.tvtime.backend.dto.PageResponse;
import com.tvtime.backend.dto.RegisterRequest;
import com.tvtime.backend.dto.TitleDetailResponse;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.dto.TokenResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Import;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpHeaders;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * GET /api/v1/titles filters, paging and sorting, and genres. The tests share the dev-seeded database with other
 * test classes, so they create titles with made-up names and always search for those names.
 */
@Import(TestcontainersConfiguration.class)
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = "JWT_SECRET=test-only-secret-key-at-least-32-characters")
@ActiveProfiles("dev")
class TitleSearchApiTest {

	@LocalServerPort
	int port;

	@Autowired
	JdbcClient jdbc;

	RestClient client;

	@BeforeEach
	void setUp() {
		addTitle("SHOW", "search-1", "Zorblax Station", "2019-03-01", "2026-01-02T00:00:00Z", "Comedy", "Zz Test Genre");
		addTitle("MOVIE", "search-2", "Zorblax Returns", "2021-06-01", "2026-01-01T00:00:00Z", "Comedy");
		addTitle("SHOW", "search-3", "Quillbrook Manor", "2021-01-01", "2026-01-03T00:00:00Z", "Drama");
		RestClient anonymous = RestClient.create("http://localhost:" + port);
		TokenResponse tokens = anonymous.post().uri("/api/v1/auth/register")
				.body(new RegisterRequest("search-" + UUID.randomUUID() + "@example.com", "correct-horse-battery", "Searcher"))
				.retrieve().body(TokenResponse.class);
		client = RestClient.builder().baseUrl("http://localhost:" + port)
				.defaultHeader(HttpHeaders.AUTHORIZATION, "Bearer " + tokens.accessToken())
				.build();
	}

	@Test
	void searchMatchesPartOfTheNameIgnoringCase() {
		PageResponse<TitleResponse> page = titles("q=ZORBLAX");

		assertThat(names(page)).containsExactlyInAnyOrder("Zorblax Station", "Zorblax Returns");
		assertThat(page.totalItems()).isEqualTo(2);
	}

	@Test
	void searchToleratesTypos() {
		assertThat(names(titles("q=quilbrook"))).containsExactly("Quillbrook Manor");
	}

	@Test
	void likeWildcardsInTheSearchAreLiteralText() {
		assertThat(titles("q=zor%25lax").items()).isEmpty();
	}

	@Test
	void filtersCombine() {
		assertThat(names(titles("q=zorblax&kind=MOVIE"))).containsExactly("Zorblax Returns");
		assertThat(names(titles("q=zorblax&year=2019"))).containsExactly("Zorblax Station");
		assertThat(names(titles("genre=zz test genre"))).containsExactly("Zorblax Station");
		assertThat(names(titles("year=2021&genre=Comedy"))).containsExactly("Zorblax Returns");
		assertThat(titles("q=zorblax&kind=MOVIE&year=2019").items()).isEmpty();
	}

	@Test
	void pagesSplitTheResults() {
		PageResponse<TitleResponse> first = titles("q=zorblax&sort=NAME&size=1&page=0");
		PageResponse<TitleResponse> second = titles("q=zorblax&sort=NAME&size=1&page=1");
		PageResponse<TitleResponse> beyond = titles("q=zorblax&sort=NAME&size=1&page=5");

		assertThat(names(first)).containsExactly("Zorblax Returns");
		assertThat(names(second)).containsExactly("Zorblax Station");
		assertThat(first.totalItems()).isEqualTo(2);
		assertThat(first.totalPages()).isEqualTo(2);
		assertThat(beyond.items()).isEmpty();
		assertThat(beyond.totalItems()).isEqualTo(2);
	}

	@Test
	void sortOrders() {
		assertThat(names(titles("q=zorblax&sort=NAME"))).containsExactly("Zorblax Returns", "Zorblax Station");
		assertThat(names(titles("q=zorblax&sort=NEWEST"))).containsExactly("Zorblax Returns", "Zorblax Station");
		assertThat(names(titles("q=zorblax&sort=ADDED"))).containsExactly("Zorblax Station", "Zorblax Returns");
	}

	@Test
	void withoutFiltersEverythingIsListedByName() {
		PageResponse<TitleResponse> page = titles("size=50");

		assertThat(names(page)).contains("Breaking Bad", "Inception", "Zorblax Station");
		assertThat(names(page)).isSortedAccordingTo(String.CASE_INSENSITIVE_ORDER);
		assertThat(page.size()).isEqualTo(50);
	}

	@Test
	void invalidParametersAreBadRequest() {
		for (String query : List.of("size=51", "size=0", "page=-1", "kind=PERSON", "sort=POPULAR", "year=1700", "year=abc")) {
			assertThatThrownBy(() -> titles(query))
					.as(query)
					.isInstanceOfSatisfying(HttpClientErrorException.class, e -> assertThat(e.getStatusCode().value()).isEqualTo(400));
		}
	}

	@Test
	void genresListsTheGenresInUse() {
		List<String> genres = client.get().uri("/api/v1/genres").retrieve().body(new ParameterizedTypeReference<>() {
		});

		// Ordered by the database collation, which differs from Java's String order for punctuation, so only membership is checked.
		assertThat(genres).contains("Comedy", "Drama", "Zz Test Genre");
	}

	@Test
	void titleDetailIncludesGenres() {
		long id = titles("q=zorblax station&sort=NAME").items().getFirst().id();

		TitleDetailResponse detail = client.get().uri("/api/v1/titles/{id}", id).retrieve().body(TitleDetailResponse.class);

		assertThat(detail.genres()).containsExactly("Comedy", "Zz Test Genre");
	}

	private PageResponse<TitleResponse> titles(String query) {
		return client.get().uri("/api/v1/titles?" + query).retrieve().body(new ParameterizedTypeReference<>() {
		});
	}

	private static List<String> names(PageResponse<TitleResponse> page) {
		return page.items().stream().map(TitleResponse::name).toList();
	}

	private void addTitle(String kind, String externalId, String name, String releaseDate, String createdAt, String... genres) {
		long id = jdbc.sql("""
						insert into titles (kind, external_id, name, release_date, created_at)
						values (:kind, :externalId, :name, cast(:releaseDate as date), cast(:createdAt as timestamptz))
						on conflict (kind, external_id) do update set name = excluded.name
						returning id""")
				.param("kind", kind).param("externalId", externalId).param("name", name)
				.param("releaseDate", releaseDate).param("createdAt", createdAt)
				.query(Long.class).single();
		for (String genre : genres) {
			jdbc.sql("insert into genres (name) values (:name) on conflict (name) do nothing").param("name", genre).update();
			jdbc.sql("""
							insert into title_genres (title_id, genre_id) select :id, id from genres where name = :name
							on conflict do nothing""")
					.param("id", id).param("name", genre).update();
		}
	}

}
