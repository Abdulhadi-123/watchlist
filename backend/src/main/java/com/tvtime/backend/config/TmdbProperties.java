package com.tvtime.backend.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.time.Duration;

/**
 * Bound from app.tmdb.* in application.properties. Unlike the JWT secret, the credential is optional:
 * without it the app still runs, search/import answer 503 and the popular-titles job does nothing.
 * apiToken holds either TMDB credential: the v4 "API Read Access Token" (a JWT, sent as a Bearer header) or the
 * v3 "API Key" (32 hex characters, sent as ?api_key=).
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

	/** A read access token is a JWT (three dot-separated parts); a v3 API key has no dots. */
	public boolean usesReadAccessToken() {
		return isConfigured() && apiToken.contains(".");
	}

}
