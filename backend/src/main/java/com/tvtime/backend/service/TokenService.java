package com.tvtime.backend.service;

import com.tvtime.backend.config.JwtProperties;
import com.tvtime.backend.domain.RefreshToken;
import com.tvtime.backend.domain.User;
import com.tvtime.backend.repository.RefreshTokenRepository;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.UUID;

@Service
public class TokenService {

	private final JwtEncoder jwtEncoder;
	private final RefreshTokenRepository refreshTokens;
	private final JwtProperties properties;
	private final SecureRandom random = new SecureRandom();

	public TokenService(JwtEncoder jwtEncoder, RefreshTokenRepository refreshTokens, JwtProperties properties) {
		this.jwtEncoder = jwtEncoder;
		this.refreshTokens = refreshTokens;
		this.properties = properties;
	}

	/** Signed JWT. Stateless: the API verifies it without a database lookup. */
	public String createAccessToken(User user) {
		Instant now = Instant.now();
		JwtClaimsSet claims = JwtClaimsSet.builder()
				.subject(String.valueOf(user.getId()))
				.claim("email", user.getEmail())
				.issuedAt(now)
				.expiresAt(now.plus(properties.accessTokenTtl()))
				.build();
		return jwtEncoder.encode(JwtEncoderParameters.from(JwsHeader.with(MacAlgorithm.HS256).build(), claims)).getTokenValue();
	}

	/** Opaque random token. Returned once to the client; only its hash is stored. */
	public String createRefreshToken(User user, UUID familyId) {
		byte[] bytes = new byte[32];
		random.nextBytes(bytes);
		String raw = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
		refreshTokens.save(new RefreshToken(user, hash(raw), familyId, Instant.now().plus(properties.refreshTokenTtl())));
		return raw;
	}

	/** SHA-256 is enough here: the input is 256 bits of randomness, so brute force is not feasible (unlike passwords). */
	public static String hash(String raw) {
		try {
			return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(raw.getBytes(StandardCharsets.UTF_8)));
		} catch (NoSuchAlgorithmException e) {
			throw new IllegalStateException("SHA-256 is required by every Java runtime", e);
		}
	}

	public long accessTokenTtlSeconds() {
		return properties.accessTokenTtl().toSeconds();
	}

}
