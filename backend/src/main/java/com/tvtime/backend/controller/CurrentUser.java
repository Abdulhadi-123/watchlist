package com.tvtime.backend.controller;

import org.springframework.security.oauth2.jwt.Jwt;

/** The user id is the JWT subject (see TokenService). It always comes from the verified token, never from the URL. */
final class CurrentUser {

	private CurrentUser() {
	}

	static long id(Jwt jwt) {
		return Long.parseLong(jwt.getSubject());
	}

}
