package com.tvtime.backend.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;

import java.io.Serializable;
import java.util.Objects;

/** Composite primary key of {@code episode_watches}: (user_id, episode_id). */
@Embeddable
public class EpisodeWatchId implements Serializable {

	@Column(name = "user_id")
	private Long userId;

	@Column(name = "episode_id")
	private Long episodeId;

	protected EpisodeWatchId() {
	}

	public EpisodeWatchId(long userId, long episodeId) {
		this.userId = userId;
		this.episodeId = episodeId;
	}

	public Long getUserId() {
		return userId;
	}

	public Long getEpisodeId() {
		return episodeId;
	}

	@Override
	public boolean equals(Object o) {
		return o instanceof EpisodeWatchId other && Objects.equals(userId, other.userId) && Objects.equals(episodeId, other.episodeId);
	}

	@Override
	public int hashCode() {
		return Objects.hash(userId, episodeId);
	}

}
