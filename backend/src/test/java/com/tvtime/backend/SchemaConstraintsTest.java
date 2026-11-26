package com.tvtime.backend;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Checks that the database itself rejects bad data. Application validation can be bypassed
 * (another service, a manual SQL fix), so the schema is the last line of defence.
 */
@Import(TestcontainersConfiguration.class)
@SpringBootTest(properties = "JWT_SECRET=test-only-secret-key-at-least-32-characters")
@ActiveProfiles("dev")
@Transactional
class SchemaConstraintsTest {

	@Autowired
	JdbcTemplate jdbc;

	@Test
	void rejectsUnknownTitleKind() {
		assertThatThrownBy(() -> jdbc.update("INSERT INTO titles (kind, name) VALUES ('BOOK', 'Dune')"))
				.isInstanceOf(DataIntegrityViolationException.class);
	}

	@Test
	void rejectsDuplicateEpisodeNumberWithinSeason() {
		Long seasonId = jdbc.queryForObject(
				"SELECT s.id FROM seasons s JOIN titles t ON t.id = s.title_id WHERE t.external_id = '1396' AND s.season_number = 1",
				Long.class);

		assertThatThrownBy(() -> jdbc.update(
				"INSERT INTO episodes (season_id, episode_number, name) VALUES (?, 1, 'Duplicate')", seasonId))
				.isInstanceOf(DataIntegrityViolationException.class);
	}

	@Test
	void rejectsDuplicateUserTitlePair() {
		jdbc.update("INSERT INTO users (email, password_hash, display_name) VALUES ('a@example.com', 'x', 'A')");
		jdbc.update("INSERT INTO user_titles (user_id, title_id, status) SELECT u.id, t.id, 'WATCHLIST' FROM users u, titles t WHERE u.email = 'a@example.com' AND t.external_id = '27205'");

		assertThatThrownBy(() -> jdbc.update(
				"INSERT INTO user_titles (user_id, title_id, status) SELECT u.id, t.id, 'WATCHING' FROM users u, titles t WHERE u.email = 'a@example.com' AND t.external_id = '27205'"))
				.isInstanceOf(DataIntegrityViolationException.class);
	}

}
