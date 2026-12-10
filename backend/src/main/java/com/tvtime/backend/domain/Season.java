package com.tvtime.backend.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

/** JPA entity mapped to the {@code seasons} table. Shows have seasons; movies never do. */
@Entity
@Table(name = "seasons")
public class Season {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	private Long id;

	// LAZY: loading a season does not load its title unless the code calls getTitle().
	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "title_id", nullable = false)
	private Title title;

	@Column(nullable = false)
	private int seasonNumber;

	private String name;

	protected Season() {
	}

	public Season(Title title, int seasonNumber, String name) {
		this.title = title;
		this.seasonNumber = seasonNumber;
		this.name = name;
	}

	public Long getId() {
		return id;
	}

	public Title getTitle() {
		return title;
	}

	public int getSeasonNumber() {
		return seasonNumber;
	}

	public String getName() {
		return name;
	}

}
