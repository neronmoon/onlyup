-- аналитика
CREATE TABLE IF NOT EXISTS players (pid TEXT PRIMARY KEY, first_at INTEGER, first_day TEXT, last_day TEXT, platform TEXT, tg INTEGER DEFAULT 0);
CREATE INDEX IF NOT EXISTS players_first ON players (first_day);
CREATE TABLE IF NOT EXISTS activity (pid TEXT NOT NULL, day TEXT NOT NULL, PRIMARY KEY (pid, day));
CREATE INDEX IF NOT EXISTS activity_day ON activity (day);
CREATE TABLE IF NOT EXISTS sessions (sid TEXT PRIMARY KEY, pid TEXT, day TEXT, start_at INTEGER, last_at INTEGER, platform TEXT, device TEXT, ver TEXT, runs INTEGER DEFAULT 0);
CREATE INDEX IF NOT EXISTS sessions_day ON sessions (day);
CREATE TABLE IF NOT EXISTS runs (id INTEGER PRIMARY KEY AUTOINCREMENT, pid TEXT, sid TEXT, day TEXT, at INTEGER, hero TEXT, power TEXT, mode TEXT, asc_ INTEGER,
  floor INTEGER, won INTEGER, abandoned INTEGER, cause TEXT, turns INTEGER, play_s INTEGER, score INTEGER, kills INTEGER, items TEXT, novice INTEGER);
CREATE INDEX IF NOT EXISTS runs_day ON runs (day);
CREATE TABLE IF NOT EXISTS steps (pid TEXT NOT NULL, step TEXT NOT NULL, at INTEGER, PRIMARY KEY (pid, step));
CREATE TABLE IF NOT EXISTS item_stats (item TEXT PRIMARY KEY, offered INTEGER DEFAULT 0, taken INTEGER DEFAULT 0, runs_with INTEGER DEFAULT 0, wins_with INTEGER DEFAULT 0);
