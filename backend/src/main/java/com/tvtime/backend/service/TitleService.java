package com.tvtime.backend.service;

import com.tvtime.backend.dto.TitleResponse;
import com.tvtime.backend.repository.TitleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class TitleService {

	private final TitleRepository titles;

	public TitleService(TitleRepository titles) {
		this.titles = titles;
	}

	// readOnly lets Postgres and Hibernate skip dirty-checking work for this read.
	@Transactional(readOnly = true)
	public List<TitleResponse> listTitles() {
		return titles.findAllByOrderByNameAsc().stream().map(TitleResponse::from).toList();
	}

}
