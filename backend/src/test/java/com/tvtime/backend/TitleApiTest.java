package com.tvtime.backend;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.web.client.RestClient;

import static org.assertj.core.api.Assertions.assertThat;

@Import(TestcontainersConfiguration.class)
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("dev")
class TitleApiTest {

	@LocalServerPort
	int port;

	@Test
	void listsSeededTitlesAlphabetically() {
		RestClient client = RestClient.create("http://localhost:" + port);

		String json = client.get().uri("/api/v1/titles").retrieve().body(String.class);

		assertThat(json).contains("\"name\":\"Breaking Bad\"", "\"kind\":\"SHOW\"", "\"name\":\"Inception\"", "\"kind\":\"MOVIE\"");
		assertThat(json.indexOf("Breaking Bad")).isLessThan(json.indexOf("Inception"));
		assertThat(json).doesNotContain("externalId", "createdAt");
	}

}
