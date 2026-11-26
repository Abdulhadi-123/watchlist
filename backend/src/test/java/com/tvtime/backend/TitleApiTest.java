package com.tvtime.backend;

import com.tvtime.backend.dto.RegisterRequest;
import com.tvtime.backend.dto.TokenResponse;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@Import(TestcontainersConfiguration.class)
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = "JWT_SECRET=test-only-secret-key-at-least-32-characters")
@ActiveProfiles("dev")
class TitleApiTest {

	@LocalServerPort
	int port;

	@Test
	void listsSeededTitlesAlphabetically() {
		RestClient client = RestClient.create("http://localhost:" + port);

		String json = client.get().uri("/api/v1/titles")
				.header(HttpHeaders.AUTHORIZATION, "Bearer " + registerAndGetAccessToken(client))
				.retrieve().body(String.class);

		assertThat(json).contains("\"name\":\"Breaking Bad\"", "\"kind\":\"SHOW\"", "\"name\":\"Inception\"", "\"kind\":\"MOVIE\"");
		assertThat(json.indexOf("Breaking Bad")).isLessThan(json.indexOf("Inception"));
		assertThat(json).doesNotContain("externalId", "createdAt");
	}

	@Test
	void titlesRequireAuthentication() {
		RestClient client = RestClient.create("http://localhost:" + port);

		assertThatThrownBy(() -> client.get().uri("/api/v1/titles").retrieve().body(String.class))
				.isInstanceOfSatisfying(HttpClientErrorException.class,
						e -> assertThat(e.getStatusCode().value()).isEqualTo(401));
	}

	private static String registerAndGetAccessToken(RestClient client) {
		TokenResponse tokens = client.post().uri("/api/v1/auth/register")
				.body(new RegisterRequest("user-" + UUID.randomUUID() + "@example.com", "correct-horse-battery", "Title Tester"))
				.retrieve().body(TokenResponse.class);
		return tokens.accessToken();
	}

}
