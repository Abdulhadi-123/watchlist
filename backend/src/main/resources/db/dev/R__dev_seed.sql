-- Dev-only sample data. Loaded only with the "dev" profile (see application-dev.properties).
-- Repeatable migration (R__): Flyway re-runs it when this file changes, so every statement is idempotent.

INSERT INTO titles (kind, name, overview, release_date, external_id) VALUES
    ('SHOW',  'Breaking Bad', 'A chemistry teacher turns to making methamphetamine.', '2008-01-20', '1396'),
    ('SHOW',  'Severance',    'Office workers have their memories surgically divided.', '2022-02-18', '95396'),
    ('MOVIE', 'Inception',    'A thief enters dreams to steal secrets.', '2010-07-16', '27205')
ON CONFLICT (external_id) DO NOTHING;

INSERT INTO seasons (title_id, season_number, name)
SELECT id, 1, 'Season 1' FROM titles WHERE external_id = '1396'
ON CONFLICT (title_id, season_number) DO NOTHING;

INSERT INTO episodes (season_id, episode_number, name, air_date, runtime_minutes)
SELECT s.id, e.episode_number, e.name, e.air_date, e.runtime_minutes
FROM seasons s
JOIN titles t ON t.id = s.title_id
CROSS JOIN (VALUES
    (1, 'Pilot',           DATE '2008-01-20', 58),
    (2, 'Cat''s in the Bag...', DATE '2008-01-27', 48)
) AS e (episode_number, name, air_date, runtime_minutes)
WHERE t.external_id = '1396' AND s.season_number = 1
ON CONFLICT (season_id, episode_number) DO NOTHING;
