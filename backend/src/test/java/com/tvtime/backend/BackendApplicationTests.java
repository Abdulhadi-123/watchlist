package com.tvtime.backend;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;

@Import(TestcontainersConfiguration.class)
@SpringBootTest(properties = "JWT_SECRET=test-only-secret-key-at-least-32-characters")
class BackendApplicationTests {

	@Test
	void contextLoads() {
	}

}
