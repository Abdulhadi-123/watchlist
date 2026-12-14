-- Dev-only sample data. Loaded only with the "dev" profile (see application-dev.properties).
-- Repeatable migration (R__): Flyway re-runs it when this file changes, so every statement is idempotent.

INSERT INTO titles (kind, name, overview, release_date, external_id) VALUES
    ('SHOW',  'Breaking Bad', 'A chemistry teacher turns to making methamphetamine.', '2008-01-20', '1396'),
    ('SHOW',  'Severance',    'Office workers have their memories surgically divided.', '2022-02-18', '95396'),
    ('MOVIE', 'Inception',    'A thief enters dreams to steal secrets.', '2010-07-16', '27205')
ON CONFLICT (kind, external_id) DO NOTHING;

INSERT INTO seasons (title_id, season_number, name)
SELECT t.id, s.season_number, s.name
FROM titles t
JOIN (VALUES
    ('1396',  1, 'Season 1'),
    ('1396',  2, 'Season 2'),
    ('95396', 1, 'Season 1')
) AS s (external_id, season_number, name) ON s.external_id = t.external_id AND t.kind = 'SHOW'
ON CONFLICT (title_id, season_number) DO NOTHING;

INSERT INTO episodes (season_id, episode_number, name, air_date, runtime_minutes)
SELECT s.id, e.episode_number, e.name, e.air_date, e.runtime_minutes
FROM seasons s
JOIN titles t ON t.id = s.title_id
JOIN (VALUES
    ('1396',  1, 1, 'Pilot',                        DATE '2008-01-20', 58),
    ('1396',  1, 2, 'Cat''s in the Bag...',         DATE '2008-01-27', 48),
    ('1396',  1, 3, '...And the Bag''s in the River', DATE '2008-02-10', 48),
    ('1396',  2, 1, 'Seven Thirty-Seven',           DATE '2009-03-08', 47),
    ('1396',  2, 2, 'Grilled',                      DATE '2009-03-15', 46),
    ('95396', 1, 1, 'Good News About Hell',         DATE '2022-02-18', 57),
    ('95396', 1, 2, 'Half Loop',                    DATE '2022-02-18', 53)
) AS e (external_id, season_number, episode_number, name, air_date, runtime_minutes)
    ON e.external_id = t.external_id AND e.season_number = s.season_number
ON CONFLICT (season_id, episode_number) DO NOTHING;

-- Genres (M7), named as TMDB names them.
INSERT INTO genres (name) VALUES
    ('Drama'), ('Crime'), ('Mystery'), ('Sci-Fi & Fantasy'), ('Action'), ('Science Fiction')
ON CONFLICT (name) DO NOTHING;

INSERT INTO title_genres (title_id, genre_id)
SELECT t.id, g.id
FROM titles t
JOIN (VALUES
    ('SHOW',  '1396',  'Drama'),
    ('SHOW',  '1396',  'Crime'),
    ('SHOW',  '95396', 'Drama'),
    ('SHOW',  '95396', 'Mystery'),
    ('SHOW',  '95396', 'Sci-Fi & Fantasy'),
    ('MOVIE', '27205', 'Action'),
    ('MOVIE', '27205', 'Science Fiction')
) AS v (kind, external_id, genre) ON v.kind = t.kind AND v.external_id = t.external_id
JOIN genres g ON g.name = v.genre
ON CONFLICT DO NOTHING;
