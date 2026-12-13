-- M6: titles imported from TMDB.
-- TMDB numbers movies and shows separately (movie 1396 and show 1396 are different titles),
-- so an external id is only unique together with the kind.
ALTER TABLE titles DROP CONSTRAINT titles_external_id_key;
ALTER TABLE titles ADD CONSTRAINT titles_kind_external_id_unique UNIQUE (kind, external_id);

-- Path part of the TMDB poster URL (e.g. /ggFHVNu6YYI5L9pCfOacjizRGt.jpg). The API builds the full URL.
ALTER TABLE titles ADD COLUMN poster_path VARCHAR(100);

-- When the title was last refreshed from TMDB. NULL for titles that never came from TMDB.
ALTER TABLE titles ADD COLUMN last_synced_at TIMESTAMPTZ;
