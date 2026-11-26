-- TMDB overviews can be longer than 2000 characters, and Postgres TEXT has no length limit.
-- Changing the type does not rewrite data in Postgres, so this is cheap even on a large table.
ALTER TABLE titles ALTER COLUMN overview TYPE TEXT;
