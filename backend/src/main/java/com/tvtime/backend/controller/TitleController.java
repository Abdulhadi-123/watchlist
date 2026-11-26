package com.tvtime.backend.controller;

import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.service.TitleService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/titles")
public class TitleController {

	private final TitleService titleService;

	public TitleController(TitleService titleService) {
		this.titleService = titleService;
	}

	@GetMapping
	public List<TitleResponse> list() {
		return titleService.listTitles();
	}

}
