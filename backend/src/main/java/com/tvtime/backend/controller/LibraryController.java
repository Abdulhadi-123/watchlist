package com.tvtime.backend.controller;

import com.tvtime.backend.dto.LibraryEntryResponse;
import com.tvtime.backend.dto.StatusRequest;
import com.tvtime.backend.dto.TrackingResponse;
import com.tvtime.backend.service.TrackingService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.PositiveOrZero;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * The caller's own library under /me. There is no user id in any URL, so one user cannot address another
 * user's data (no IDOR). PUT and DELETE are idempotent: repeating a request leaves the same state.
 */
@RestController
@RequestMapping("/api/v1/me")
public class LibraryController {

	private final TrackingService tracking;

	public LibraryController(TrackingService tracking) {
		this.tracking = tracking;
	}

	@GetMapping("/library")
	public List<LibraryEntryResponse> library(@AuthenticationPrincipal Jwt jwt) {
		return tracking.library(CurrentUser.id(jwt));
	}

	@PutMapping("/library/{titleId}")
	public TrackingResponse setStatus(@PathVariable @Positive long titleId, @Valid @RequestBody StatusRequest request,
			@AuthenticationPrincipal Jwt jwt) {
		return tracking.setStatus(CurrentUser.id(jwt), titleId, request.status());
	}

	@DeleteMapping("/library/{titleId}")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	public void remove(@PathVariable @Positive long titleId, @AuthenticationPrincipal Jwt jwt) {
		tracking.remove(CurrentUser.id(jwt), titleId);
	}

	@PutMapping("/library/{titleId}/watched")
	public TrackingResponse watchTitle(@PathVariable @Positive long titleId, @AuthenticationPrincipal Jwt jwt) {
		return tracking.watchTitle(CurrentUser.id(jwt), titleId);
	}

	@DeleteMapping("/library/{titleId}/watched")
	public TrackingResponse unwatchTitle(@PathVariable @Positive long titleId, @AuthenticationPrincipal Jwt jwt) {
		return tracking.unwatchTitle(CurrentUser.id(jwt), titleId);
	}

	@PutMapping("/library/{titleId}/seasons/{seasonNumber}/watched")
	public TrackingResponse watchSeason(@PathVariable @Positive long titleId, @PathVariable @PositiveOrZero int seasonNumber,
			@AuthenticationPrincipal Jwt jwt) {
		return tracking.watchSeason(CurrentUser.id(jwt), titleId, seasonNumber);
	}

	@DeleteMapping("/library/{titleId}/seasons/{seasonNumber}/watched")
	public TrackingResponse unwatchSeason(@PathVariable @Positive long titleId, @PathVariable @PositiveOrZero int seasonNumber,
			@AuthenticationPrincipal Jwt jwt) {
		return tracking.unwatchSeason(CurrentUser.id(jwt), titleId, seasonNumber);
	}

	@PutMapping("/episodes/{episodeId}/watched")
	public TrackingResponse watchEpisode(@PathVariable @Positive long episodeId, @AuthenticationPrincipal Jwt jwt) {
		return tracking.watchEpisode(CurrentUser.id(jwt), episodeId);
	}

	@DeleteMapping("/episodes/{episodeId}/watched")
	public TrackingResponse unwatchEpisode(@PathVariable @Positive long episodeId, @AuthenticationPrincipal Jwt jwt) {
		return tracking.unwatchEpisode(CurrentUser.id(jwt), episodeId);
	}

}
