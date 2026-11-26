package com.tvtime.backend.service;

import com.tvtime.backend.domain.RefreshToken;
import com.tvtime.backend.domain.User;
import com.tvtime.backend.dto.LoginRequest;
import com.tvtime.backend.dto.RegisterRequest;
import com.tvtime.backend.dto.TokenResponse;
import com.tvtime.backend.exception.EmailAlreadyRegisteredException;
import com.tvtime.backend.exception.InvalidCredentialsException;
import com.tvtime.backend.exception.InvalidRefreshTokenException;
import com.tvtime.backend.repository.RefreshTokenRepository;
import com.tvtime.backend.repository.UserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Locale;
import java.util.UUID;

@Service
public class AuthService {

	private final UserRepository users;
	private final RefreshTokenRepository refreshTokens;
	private final PasswordEncoder passwordEncoder;
	private final TokenService tokenService;

	public AuthService(UserRepository users, RefreshTokenRepository refreshTokens, PasswordEncoder passwordEncoder, TokenService tokenService) {
		this.users = users;
		this.refreshTokens = refreshTokens;
		this.passwordEncoder = passwordEncoder;
		this.tokenService = tokenService;
	}

	@Transactional
	public TokenResponse register(RegisterRequest request) {
		String email = normalizeEmail(request.email());
		if (users.existsByEmail(email)) {
			throw new EmailAlreadyRegisteredException();
		}
		User user = users.save(new User(email, passwordEncoder.encode(request.password()), request.displayName().trim()));
		return issueTokens(user, UUID.randomUUID());
	}

	@Transactional
	public TokenResponse login(LoginRequest request) {
		// Same error for unknown email and wrong password, so the endpoint does not reveal which emails are registered.
		User user = users.findByEmail(normalizeEmail(request.email()))
				.filter(candidate -> passwordEncoder.matches(request.password(), candidate.getPasswordHash()))
				.orElseThrow(InvalidCredentialsException::new);
		return issueTokens(user, UUID.randomUUID());
	}

	/**
	 * Rotation: each refresh token works once. Reusing an already-revoked token means it was probably
	 * stolen, so the whole family is revoked. noRollbackFor is essential: the revocation must commit
	 * even though the request is rejected with an exception.
	 */
	@Transactional(noRollbackFor = InvalidRefreshTokenException.class)
	public TokenResponse refresh(String rawRefreshToken) {
		Instant now = Instant.now();
		RefreshToken stored = refreshTokens.findByTokenHash(TokenService.hash(rawRefreshToken))
				.orElseThrow(InvalidRefreshTokenException::new);
		if (stored.isRevoked()) {
			refreshTokens.findAllByFamilyIdAndRevokedAtIsNull(stored.getFamilyId()).forEach(token -> token.revoke(now));
			throw new InvalidRefreshTokenException();
		}
		if (stored.isExpired(now)) {
			throw new InvalidRefreshTokenException();
		}
		stored.revoke(now);
		return issueTokens(stored.getUser(), stored.getFamilyId());
	}

	/** Idempotent: an unknown or already revoked token is not an error. */
	@Transactional
	public void logout(String rawRefreshToken) {
		refreshTokens.findByTokenHash(TokenService.hash(rawRefreshToken)).ifPresent(token -> token.revoke(Instant.now()));
	}

	private TokenResponse issueTokens(User user, UUID familyId) {
		String accessToken = tokenService.createAccessToken(user);
		String refreshToken = tokenService.createRefreshToken(user, familyId);
		return new TokenResponse(accessToken, refreshToken, "Bearer", tokenService.accessTokenTtlSeconds());
	}

	private static String normalizeEmail(String email) {
		return email.trim().toLowerCase(Locale.ROOT);
	}

}
