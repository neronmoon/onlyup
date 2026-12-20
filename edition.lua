-- Версия игры. Код один, версия выбирается при сборке:
--   friends — для друзей, только Telegram (веб, love.js): web/build.sh
--   store   — для App Store (нативно): гача, покупки, свои сезоны; tools/build_store.sh
-- Сборка кладёт в архив edition_id.lua (return "store"). Локально: EDITION=store love .
-- Без того и другого — friends.
local ok, built = pcall(require, "edition_id")
local id = (os and os.getenv and os.getenv("EDITION")) or (ok and built) or "friends"

local E = {
  friends = {
    title = "Глубины",
    identity = "cardgame",            -- папка сохранений; не менять — у друзей пропадут профили
    seasons = { "dungeon", "newyear", "magic", "void", "dragons" },
    net = true,                       -- профиль в облаке, комнаты, список сезонов (сервер с подписью Telegram)
    leaderboard = true,
    analytics = true,
    guests = true,                    -- вкладка «Гости» в Комнате
    gacha = false,
    shop = false,                     -- покупки за деньги
  },
  store = {
    title = "Глубины",
    identity = "glubiny",             -- свои сохранения, не пересекаются с версией для друзей
    seasons = { "dungeon" },          -- свои сезоны добавлять сюда (определения — core/data/seasons.lua)
    net = false,                      -- нынешний сервер завязан на Telegram; для App Store нужен свой
    leaderboard = false,
    analytics = false,
    guests = false,
    gacha = true,
    shop = true,
  },
}

local cfg = E[id]
if not cfg then error("неизвестная версия игры: " .. tostring(id) .. " (friends | store)") end
cfg.id = id
cfg[id] = true                        -- E.store / E.friends
return cfg
