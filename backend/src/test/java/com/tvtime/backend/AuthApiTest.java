package com.tvtime.backend;

import com.tvtime.backend.dto.LoginRequest;
import com.tvtime.backend.dto.RefreshRequest;
import com.tvtime.backend.dto.RegisterRequest;
import com.tvtime.backend.dto.TokenResponse;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Import;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@Import(TestcontainersConfiguration.class)
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = "JWT_SECRET=test-only-secret-key-at-least-32-characters")
class AuthApiTest {

	private static final String PASSWORD = "correct-horse-battery";

	@LocalServerPort
	int port;

	@Test
	void registerLoginRefreshAndLogoutFlow() {
		RestClient client = client();
		String email = uniqueEmail();
		register(client, email);

		TokenResponse login = login(client, email, PASSWORD);
		TokenResponse rotated = refresh(client, login.refreshToken());
		assertThat(rotated.refreshToken()).isNotEqualTo(login.refreshToken());

		logout(client, rotated.refreshToken());
		assertStatus(401, () -> refresh(client, rotated.refreshToken()));
	}

	@Test
	void reusingARotatedRefreshTokenRevokesTheWholeFamily() {
		RestClient client = client();
		String email = uniqueEmail();
		register(client, email);

		TokenResponse first = login(client, email, PASSWORD);
		TokenResponse second = refresh(client, first.refreshToken());

		// The first token was already rotated. Presenting it again looks like theft, so it is rejected...
		assertStatus(401, () -> refresh(client, first.refreshToken()));
		// ...and the legitimate newer token from the same family is revoked too.
		assertStatus(401, () -> refresh(client, second.refreshToken()));
	}

	@Test
	void wrongPasswordAndUnknownEmailGiveTheSameError() {
		RestClient client = client();
		String email = uniqueEmail();
		register(client, email);

		assertStatus(401, () -> login(client, email, "wrong-password-value"));
		assertStatus(401, () -> login(client, uniqueEmail(), PASSWORD));
	}

	@Test
	void duplicateEmailIsRejected() {
		RestClient client = client();
		String email = uniqueEmail();
		register(client, email);

		assertStatus(409, () -> register(client, email));
	}

	@Test
	void emailIsCaseInsensitive() {
		RestClient client = client();
		String email = uniqueEmail();
		register(client, email);

		assertThat(login(client, email.toUpperCase(), PASSWORD).accessToken()).isNotBlank();
	}

	private RestClient client() {
		return RestClient.create("http://localhost:" + port);
	}

	private static String uniqueEmail() {
		return "user-" + UUID.randomUUID() + "@example.com";
	}

	private static TokenResponse register(RestClient client, String email) {
		return client.post().uri("/api/v1/auth/register")
				.body(new RegisterRequest(email, PASSWORD, "Test User"))
				.retrieve().body(TokenResponse.class);
	}

	private static TokenResponse login(RestClient client, String email, String password) {
		return client.post().uri("/api/v1/auth/login")
				.body(new LoginRequest(email, password))
				.retrieve().body(TokenResponse.class);
	}

	private static TokenResponse refresh(RestClient client, String refreshToken) {
		return client.post().uri("/api/v1/auth/refresh")
				.body(new RefreshRequest(refreshToken))
				.retrieve().body(TokenResponse.class);
	}

	private static void logout(RestClient client, String refreshToken) {
		client.post().uri("/api/v1/auth/logout")
				.body(new RefreshRequest(refreshToken))
				.retrieve().toBodilessEntity();
	}

	private static void assertStatus(int expected, Runnable call) {
		assertThatThrownBy(call::run)
				.isInstanceOfSatisfying(HttpClientErrorException.class,
						e -> assertThat(e.getStatusCode().value()).isEqualTo(expected));
	}

}
