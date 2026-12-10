package com.tvtime.backend.domain;

import jakarta.persistence.Column;
import jakarta.persistence.EmbeddedId;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

import java.time.Instant;

/**
 * One title in a user's library ({@code user_titles}, V3). Rows are written with a native upsert in
 * {@code UserTitleRepository}, so this entity is used for reads and queries only.
 */
@Entity
@Table(name = "user_titles")
public class UserTitle {

	@EmbeddedId
	private UserTitleId id;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 20)
	private WatchStatus status;

	@Column(insertable = false, updatable = false)
	private Instant addedAt;

	// Read-only view of title_id (the column is owned by the id) so JPQL can join to the title.
	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "title_id", insertable = false, updatable = false)
	private Title title;

	protected UserTitle() {
	}

	public UserTitleId getId() {
		return id;
	}

	public WatchStatus getStatus() {
		return status;
	}

	public Instant getAddedAt() {
		return addedAt;
	}

	public Title getTitle() {
		return title;
	}

}
