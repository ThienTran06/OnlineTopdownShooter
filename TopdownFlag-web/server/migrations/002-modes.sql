ALTER TABLE matches ADD COLUMN mode TEXT NOT NULL DEFAULT 'bots' CHECK(mode IN ('bots','pvp','sample'));
UPDATE matches SET mode='sample' WHERE source='sample';
ALTER TABLE matches ADD COLUMN team INTEGER NOT NULL DEFAULT 0 CHECK(team IN (0,1));
ALTER TABLE matches ADD COLUMN roster TEXT;
CREATE INDEX matches_modes ON matches(user_id,mode,status,finished_at DESC,id DESC);
