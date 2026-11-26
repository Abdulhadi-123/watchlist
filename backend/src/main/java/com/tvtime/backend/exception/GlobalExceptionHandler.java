package com.tvtime.backend.exception;

import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/** Maps domain exceptions to RFC 9457 problem responses. Controllers and services stay free of HTTP status codes. */
@RestControllerAdvice
public class GlobalExceptionHandler {

	@ExceptionHandler({InvalidCredentialsException.class, InvalidRefreshTokenException.class})
	ProblemDetail handleUnauthorized(RuntimeException e) {
		return ProblemDetail.forStatusAndDetail(HttpStatus.UNAUTHORIZED, e.getMessage());
	}

	@ExceptionHandler(EmailAlreadyRegisteredException.class)
	ProblemDetail handleConflict(EmailAlreadyRegisteredException e) {
		return ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT, e.getMessage());
	}

}
