package com.tvtime.backend.exception;

import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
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

	@ExceptionHandler({TitleNotFoundException.class, SeasonNotFoundException.class, EpisodeNotFoundException.class,
			TmdbNotFoundException.class})
	ProblemDetail handleNotFound(RuntimeException e) {
		return ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, e.getMessage());
	}

	// Path variables or query parameters that fail their constraints (@Positive, @NotBlank) or cannot be parsed (/titles/abc).
	@ExceptionHandler({HandlerMethodValidationException.class, MethodArgumentTypeMismatchException.class})
	ProblemDetail handleBadParameter(Exception e) {
		return ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, "Invalid request parameter");
	}

	// Spring picks the most specific handler, so rate limiting (a subclass) gets 503 and other TMDB failures 502.
	@ExceptionHandler(TmdbRateLimitedException.class)
	ResponseEntity<ProblemDetail> handleRateLimited(TmdbRateLimitedException e) {
		return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
				.header(HttpHeaders.RETRY_AFTER, String.valueOf(Math.max(1, e.getRetryAfter().toSeconds())))
				.body(ProblemDetail.forStatusAndDetail(HttpStatus.SERVICE_UNAVAILABLE, e.getMessage()));
	}

	@ExceptionHandler(TmdbUnavailableException.class)
	ProblemDetail handleTmdbUnavailable(TmdbUnavailableException e) {
		return ProblemDetail.forStatusAndDetail(HttpStatus.BAD_GATEWAY, e.getMessage());
	}

	@ExceptionHandler(TmdbNotConfiguredException.class)
	ProblemDetail handleTmdbNotConfigured(TmdbNotConfiguredException e) {
		return ProblemDetail.forStatusAndDetail(HttpStatus.SERVICE_UNAVAILABLE, e.getMessage());
	}

}
