CREATE TABLE IF NOT EXISTS scores (
  board TEXT NOT NULL,       -- tower | endless
  uid INTEGER NOT NULL,      -- Telegram user id
  name TEXT NOT NULL,
  hero TEXT NOT NULL,
  floor INTEGER NOT NULL,
  score INTEGER NOT NULL,
  won INTEGER NOT NULL DEFAULT 0,
  asc_ INTEGER NOT NULL DEFAULT 0,
  at INTEGER NOT NULL,
  items TEXT NOT NULL DEFAULT '',   -- предметы рекордного забега: "id:n,id:n"
  PRIMARY KEY (board, uid)
);
CREATE INDEX IF NOT EXISTS scores_tower ON scores (board, score DESC);
CREATE INDEX IF NOT EXISTS scores_endless ON scores (board, floor DESC, score DESC);

-- профиль игрока в облаке и его Комната
CREATE TABLE IF NOT EXISTS profiles (
  uid INTEGER PRIMARY KEY,   -- Telegram user id
  name TEXT NOT NULL,
  data TEXT NOT NULL,        -- профиль (Lua-таблица строкой, client/profile.serialize)
  t INTEGER NOT NULL DEFAULT 0,
  runs INTEGER NOT NULL DEFAULT 0,
  room TEXT NOT NULL DEFAULT '',   -- Комната (core/data/room.encode)
  n INTEGER NOT NULL DEFAULT 0,    -- собрано вещей
  at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS profiles_at ON profiles (at DESC);
-- настройки без пересборки: key='seasons', value='dungeon,newyear'
CREATE TABLE IF NOT EXISTS config (key TEXT PRIMARY KEY, value TEXT NOT NULL);

-- 2026-12-14: уровень (id башни) и сложность забега
-- ALTER TABLE runs ADD COLUMN tower TEXT NOT NULL DEFAULT '';
-- ALTER TABLE runs ADD COLUMN diff INTEGER NOT NULL DEFAULT 1;
