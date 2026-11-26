package com.tvtime.backend.dto;

/** expiresIn is the access token lifetime in seconds, as in OAuth 2.0 (RFC 6749, section 5.1). */
public record TokenResponse(String accessToken, String refreshToken, String tokenType, long expiresIn) {
}
