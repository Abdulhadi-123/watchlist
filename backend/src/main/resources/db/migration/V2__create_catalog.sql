-- Catalog: shows and movies are "titles". Shows have seasons, seasons have episodes.
-- Movies have no seasons or episodes (enforced in the service layer from M4).

CREATE TABLE titles (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kind         VARCHAR(10)  NOT NULL CHECK (kind IN ('SHOW', 'MOVIE')),
    name         VARCHAR(255) NOT NULL,
    overview     VARCHAR(2000),
    release_date DATE,
    external_id  VARCHAR(50) UNIQUE,  -- TMDB id; NULL for titles added by hand (M6)
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE seasons (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title_id      BIGINT NOT NULL REFERENCES titles (id) ON DELETE CASCADE,
    season_number INT    NOT NULL CHECK (season_number >= 0),
    name          VARCHAR(255),
    CONSTRAINT seasons_title_number_unique UNIQUE (title_id, season_number)
);

CREATE TABLE episodes (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    season_id       BIGINT       NOT NULL REFERENCES seasons (id) ON DELETE CASCADE,
    episode_number  INT          NOT NULL CHECK (episode_number >= 1),
    name            VARCHAR(255) NOT NULL,
    air_date        DATE,
    runtime_minutes INT CHECK (runtime_minutes > 0),
    CONSTRAINT episodes_season_number_unique UNIQUE (season_id, episode_number)
);

-- Used by the "upcoming episodes" query in M8. Indexes are chosen for queries we know we will run.
CREATE INDEX idx_episodes_air_date ON episodes (air_date);
