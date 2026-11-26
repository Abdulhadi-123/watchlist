package com.tvtime.backend.config;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

import java.time.Duration;

/**
 * Bound from app.jwt.* in application.properties. The secret has no default: the app refuses to
 * start without JWT_SECRET, so a forgotten secret cannot silently sign tokens with a known key.
 */
@Validated
@ConfigurationProperties(prefix = "app.jwt")
public record JwtProperties(
		@NotBlank @Size(min = 32) String secret,
		Duration accessTokenTtl,
		Duration refreshTokenTtl
) {
}
