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

import java.time.LocalDate;

/** JPA entity mapped to the {@code episodes} table. */
@Entity
@Table(name = "episodes")
public class Episode {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	private Long id;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "season_id", nullable = false)
	private Season season;

	@Column(nullable = false)
	private int episodeNumber;

	@Column(nullable = false)
	private String name;

	private LocalDate airDate;

	private Integer runtimeMinutes;

	protected Episode() {
	}

	public Episode(Season season, int episodeNumber, String name, LocalDate airDate, Integer runtimeMinutes) {
		this.season = season;
		this.episodeNumber = episodeNumber;
		this.name = name;
		this.airDate = airDate;
		this.runtimeMinutes = runtimeMinutes;
	}

	public Long getId() {
		return id;
	}

	public Season getSeason() {
		return season;
	}

	public int getEpisodeNumber() {
		return episodeNumber;
	}

	public String getName() {
		return name;
	}

	public LocalDate getAirDate() {
		return airDate;
	}

	public Integer getRuntimeMinutes() {
		return runtimeMinutes;
	}

}
