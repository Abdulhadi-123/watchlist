package com.tvtime.backend.controller;

import com.tvtime.backend.service.TitleService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/genres")
public class GenreController {

	private final TitleService titleService;

	public GenreController(TitleService titleService) {
		this.titleService = titleService;
	}

	/** Names of the genres used by at least one title, alphabetically. */
	@GetMapping
	public List<String> list() {
		return titleService.listGenres();
	}

}
