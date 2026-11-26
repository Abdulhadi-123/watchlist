-- User's library: which titles a user follows, and their status for each.
-- Composite primary key: a user can have a given title only once.
CREATE TABLE user_titles (
    user_id  BIGINT      NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    title_id BIGINT      NOT NULL REFERENCES titles (id) ON DELETE CASCADE,
    status   VARCHAR(20) NOT NULL CHECK (status IN ('WATCHLIST', 'WATCHING', 'COMPLETED', 'DROPPED')),
    added_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, title_id)
);

-- One row per (user, episode) watched. The primary key already indexes lookups by user_id first;
-- this extra index serves the reverse lookup "who watched this episode".
CREATE TABLE episode_watches (
    user_id    BIGINT      NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    episode_id BIGINT      NOT NULL REFERENCES episodes (id) ON DELETE CASCADE,
    watched_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, episode_id)
);

CREATE INDEX idx_episode_watches_episode ON episode_watches (episode_id);
