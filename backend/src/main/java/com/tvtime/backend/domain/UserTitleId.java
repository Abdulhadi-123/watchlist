package com.tvtime.backend.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;

import java.io.Serializable;
import java.util.Objects;

/**
 * Composite primary key of {@code user_titles}: (user_id, title_id). JPA compares ids by value, so equals and
 * hashCode must be based on both columns.
 */
@Embeddable
public class UserTitleId implements Serializable {

	@Column(name = "user_id")
	private Long userId;

	@Column(name = "title_id")
	private Long titleId;

	protected UserTitleId() {
	}

	public UserTitleId(long userId, long titleId) {
		this.userId = userId;
		this.titleId = titleId;
	}

	public Long getUserId() {
		return userId;
	}

	public Long getTitleId() {
		return titleId;
	}

	@Override
	public boolean equals(Object o) {
		return o instanceof UserTitleId other && Objects.equals(userId, other.userId) && Objects.equals(titleId, other.titleId);
	}

	@Override
	public int hashCode() {
		return Objects.hash(userId, titleId);
	}

}
