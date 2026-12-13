package com.tvtime.backend.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.time.Duration;

/**
 * Bound from app.tmdb.* in application.properties. Unlike the JWT secret, the token is optional:
 * without it the app still runs, search/import answer 503 and the popular-titles job does nothing.
 */
@ConfigurationProperties(prefix = "app.tmdb")
public record TmdbProperties(
		String apiToken,
		String baseUrl,
		Duration connectTimeout,
		Duration readTimeout,
		int popularPages,
		boolean syncOnStartup
) {

	public boolean isConfigured() {
		return apiToken != null && !apiToken.isBlank();
	}

}
