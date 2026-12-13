package com.tvtime.backend.controller;

import com.tvtime.backend.dto.DiscoverResultResponse;
import com.tvtime.backend.service.DiscoverService;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Finding titles outside our catalog (on TMDB). Importing one is POST /api/v1/titles/import. */
@RestController
@RequestMapping("/api/v1/discover")
public class DiscoverController {

	private final DiscoverService discover;

	public DiscoverController(DiscoverService discover) {
		this.discover = discover;
	}

	@GetMapping("/search")
	public List<DiscoverResultResponse> search(@RequestParam @NotBlank @Size(max = 100) String query) {
		return discover.search(query);
	}

}
