-- M7: catalog search, filters and genres.

-- Genres are shared by many titles and a title has many genres: a many-to-many relationship, stored as a
-- link table with one row per (title, genre) pair. Genre names come from TMDB.
CREATE TABLE genres (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE title_genres (
    title_id BIGINT NOT NULL REFERENCES titles (id) ON DELETE CASCADE,
    genre_id BIGINT NOT NULL REFERENCES genres (id) ON DELETE CASCADE,
    PRIMARY KEY (title_id, genre_id)
);
-- The primary key index starts with title_id ("genres of a title"); filtering by genre needs the other direction.
CREATE INDEX idx_title_genres_genre ON title_genres (genre_id);

-- Trigram search: pg_trgm splits text into 3-letter pieces, so "ofice" still shares most pieces with "office".
-- A GIN index on those pieces serves both LIKE '%text%' and the <% (word similarity) operator. It indexes
-- lower(name), so queries must compare against lower(name) to use it.
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX idx_titles_name_trgm ON titles USING gin (lower(name) gin_trgm_ops);

-- B-tree indexes for the year filter (a date range) and the "newest" / "recently added" sorts.
CREATE INDEX idx_titles_release_date ON titles (release_date);
CREATE INDEX idx_titles_created_at ON titles (created_at);
