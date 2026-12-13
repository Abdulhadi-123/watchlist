package com.tvtime.backend.controller;

import com.tvtime.backend.dto.EpisodeResponse;
import com.tvtime.backend.dto.ImportRequest;
import com.tvtime.backend.dto.TitleDetailResponse;
import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.service.CatalogImportService;
import com.tvtime.backend.service.TitleService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.PositiveOrZero;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/titles")
public class TitleController {

	private final TitleService titleService;
	private final CatalogImportService importService;

	public TitleController(TitleService titleService, CatalogImportService importService) {
		this.titleService = titleService;
		this.importService = importService;
	}

	@GetMapping
	public List<TitleResponse> list() {
		return titleService.listTitles();
	}

	@GetMapping("/{id}")
	public TitleDetailResponse get(@PathVariable @Positive long id, @AuthenticationPrincipal Jwt jwt) {
		return titleService.getTitle(id, CurrentUser.id(jwt));
	}

	// Seasons are addressed by their number (natural key), not their database id: /titles/1/seasons/2/episodes.
	@GetMapping("/{id}/seasons/{seasonNumber}/episodes")
	public List<EpisodeResponse> episodes(@PathVariable @Positive long id, @PathVariable @PositiveOrZero int seasonNumber,
			@AuthenticationPrincipal Jwt jwt) {
		return titleService.listEpisodes(id, seasonNumber, CurrentUser.id(jwt));
	}

	// POST because it is an action ("import this") rather than a resource at a known URL. It is still safe to repeat:
	// importing the same TMDB title again refreshes the existing row (ADR-0011).
	@PostMapping("/import")
	public TitleResponse importFromTmdb(@Valid @RequestBody ImportRequest request) {
		return importService.importTitle(request.kind(), request.tmdbId());
	}

}
