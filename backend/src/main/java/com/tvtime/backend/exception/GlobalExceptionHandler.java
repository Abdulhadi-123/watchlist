package com.tvtime.backend.exception;

import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.HandlerMethodValidationException;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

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

	@ExceptionHandler({TitleNotFoundException.class, SeasonNotFoundException.class, EpisodeNotFoundException.class})
	ProblemDetail handleNotFound(RuntimeException e) {
		return ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, e.getMessage());
	}

	// Path variables that fail their constraints (@Positive) or cannot be parsed (/titles/abc).
	@ExceptionHandler({HandlerMethodValidationException.class, MethodArgumentTypeMismatchException.class})
	ProblemDetail handleBadPathVariable(Exception e) {
		return ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, "Invalid path parameter");
	}

}
