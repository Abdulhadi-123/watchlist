package com.tvtime.backend.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import org.hibernate.annotations.CreationTimestamp;

import java.time.Instant;
import java.time.LocalDate;

/**
 * JPA entity mapped to the {@code titles} table (see V2__create_catalog.sql, V6__tmdb_sync.sql).
 * Entities are mutable and carry database identity; API responses use DTOs instead.
 * TMDB imports write this table with SQL upserts (CatalogImportRepository), so there are no setters.
 */
@Entity
@Table(name = "titles")
public class Title {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	private Long id;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 10)
	private TitleKind kind;

	@Column(nullable = false)
	private String name;

	@Column(columnDefinition = "TEXT")
	private String overview;

	private LocalDate releaseDate;

	// TMDB id. Unique together with kind, not alone (V6).
	@Column(length = 50)
	private String externalId;

	@Column(length = 100)
	private String posterPath;

	@Column(length = 100)
	private String backdropPath;

	private Instant lastSyncedAt;

	@CreationTimestamp
	@Column(nullable = false, updatable = false)
	private Instant createdAt;

	// JPA requires a no-arg constructor. Protected keeps it out of application code.
	protected Title() {
	}

	public Title(TitleKind kind, String name, String overview, LocalDate releaseDate, String externalId) {
		this.kind = kind;
		this.name = name;
		this.overview = overview;
		this.releaseDate = releaseDate;
		this.externalId = externalId;
	}

	public Long getId() {
		return id;
	}

	public TitleKind getKind() {
		return kind;
	}

	public String getName() {
		return name;
	}

	public String getOverview() {
		return overview;
	}

	public LocalDate getReleaseDate() {
		return releaseDate;
	}

	public String getExternalId() {
		return externalId;
	}

	public String getPosterPath() {
		return posterPath;
	}

	public String getBackdropPath() {
		return backdropPath;
	}

	public Instant getLastSyncedAt() {
		return lastSyncedAt;
	}

	public Instant getCreatedAt() {
		return createdAt;
	}

}
