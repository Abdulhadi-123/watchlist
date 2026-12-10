package com.tvtime.backend.domain;

import jakarta.persistence.Column;
import jakarta.persistence.EmbeddedId;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

import java.time.Instant;

/** "User X watched episode Y" ({@code episode_watches}, V3). Written with native inserts, read through JPQL. */
@Entity
@Table(name = "episode_watches")
public class EpisodeWatch {

	@EmbeddedId
	private EpisodeWatchId id;

	@Column(insertable = false, updatable = false)
	private Instant watchedAt;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "episode_id", insertable = false, updatable = false)
	private Episode episode;

	protected EpisodeWatch() {
	}

	public EpisodeWatchId getId() {
		return id;
	}

	public Instant getWatchedAt() {
		return watchedAt;
	}

	public Episode getEpisode() {
		return episode;
	}

}
