-- Wide TMDB image for the title page banner (M8). Filled by the next import of each title.
ALTER TABLE titles ADD COLUMN backdrop_path VARCHAR(100);
