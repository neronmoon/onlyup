-- Мета-прогрессия: профиль, Слава (XP) и путь наград, достижения, ежедневные задания.
-- Чистый Lua без love.*: используется клиентом, тестами и симулятором.
local Items = require("core.data.items")

local M = {}

---------------------------------------------------------------- путь наград
-- уровень профиля -> награда. Каждый забег приносит Славу, почти каждый — новый уровень.
M.TRACK = {
  -- ядра сборок открываются пачками по 2–3 предмета, герои — через несколько уровней
  [2] = { items = { "soft_boots", "shadow_hood" } },
  [3] = { hero = "poisoner", items = { "venom_tithe", "acid_blood" } },
  [4] = { items = { "resonance", "mana_battery", "echo" } },
  [5] = { items = { "assassin_mark", "shadow_strike", "dusk_cloak" } },
  [6] = { items = { "mirror_shield", "living_armor", "spiked_armor" } },
  [7] = { hero = "rogue", items = { "chain_lightning" } },
  [8] = { items = { "gilded_edge", "mercenary_scales", "midas_hand" } },
  [9] = { items = { "soul_forge", "blade_dance", "black_candle" } },
  [10] = { hero = "necromancer", items = { "bone_ward" } },
  [11] = { items = { "viper_cloak", "venom_shell", "toxic_blade" } },
  [12] = { items = { "storm_crown", "overcharge", "endless_circle" } },
  [13] = { hero = "paladin", items = { "meteor" } },
  [14] = { items = { "fortress", "anvil", "aegis" } },
  [15] = { items = { "sin_price", "pact", "ritual_dagger" } },
  [16] = { hero = "pyromancer", items = { "greed" } },
  [17] = { items = { "snake_heart", "twin_rune" } },
  [18] = { items = { "second_wind", "reaper_scythe" } },
  [19] = { items = { "blood_seal", "dragon_heart" } },
  [20] = { items = { "phylactery", "storm_eye" } },
}
M.TRACK_MAX = 20

-- Славы нужно на переход с уровня lvl на lvl+1
function M.xpFor(lvl) return 110 + 50 * (lvl - 1) end

-- предметы, которые изначально закрыты (всё, что есть на пути наград)
function M.allLockable()
  local set = {}
  for _, r in pairs(M.TRACK) do
    if r.item then set[r.item] = true end
    if r.items then for _, id in ipairs(r.items) do set[id] = true end end
  end
  return set
end

---------------------------------------------------------------- достижения
-- check(st, ctx) — st: статистика забега, ctx: { s = state, p = profile, won = bool }
M.ACH = {
  { id = "first_blood", name = "Первая кровь", desc = "10 побед над монстрами за забег", xp = 20, goal = 10,
    prog = function(st) return st.kills end },
  { id = "slayer", name = "Мясник", desc = "30 побед над монстрами за забег", xp = 35, goal = 30,
    prog = function(st) return st.kills end },
  { id = "boss1", name = "Убийца боссов", desc = "Победа над боссом", xp = 25, goal = 1,
    prog = function(st) return st.bosses end },
  { id = "boss3", name = "Охотник на тиранов", desc = "3 босса за забег", xp = 50, goal = 3,
    prog = function(st) return st.bosses end },
  { id = "deep3", name = "Грибник", desc = "3-й этаж", xp = 25, goal = 3,
    prog = function(st, c) return c.s.level.idx end },
  { id = "deep5", name = "Кузнец", desc = "5-й этаж", xp = 50, goal = 5,
    prog = function(st, c) return c.s.level.idx end },
  { id = "deep7", name = "На краю Бездны", desc = "7-й этаж", xp = 70, goal = 7,
    prog = function(st, c) return c.s.level.idx end },
  { id = "win", name = "Покоритель Глубин", desc = "Победа над Владыкой Глубин", xp = 150, goal = 1,
    prog = function(st, c) return c.won and 1 or 0 end },
  { id = "poison6", name = "Ядовитая кровь", desc = "6 Яда одновременно", xp = 25, goal = 6,
    prog = function(st) return st.maxPoison end },
  { id = "rich", name = "Скряга", desc = "30 золота одновременно", xp = 30, goal = 30,
    prog = function(st) return st.maxGold end },
  { id = "curse2", name = "Проклятый", desc = "2 проклятия одновременно", xp = 30, goal = 2,
    prog = function(st) return st.maxCurses end },
  { id = "naked", name = "Голыми руками", desc = "Победа над боссом без брони", xp = 35, goal = 1,
    prog = function(st) return st.nakedBoss end },
  { id = "caster", name = "Чародей", desc = "6 умений за забег", xp = 30, goal = 6,
    prog = function(st) return st.powerUses end },
  { id = "looter", name = "Мародёр", desc = "5 сундуков за забег", xp = 25, goal = 5,
    prog = function(st) return st.chests end },
  { id = "collector", name = "Коллекционер", desc = "8 разных предметов за забег", xp = 35, goal = 8,
    prog = function(st, c) return #c.s.items end },
  { id = "asc1", name = "Восхождение", desc = "Победа на Восхождении 1+", xp = 90, goal = 1,
    prog = function(st, c) return (c.won and (c.s.asc or 0) >= 1) and 1 or 0 end },
}
M.ACH_BY_ID = {}
for _, a in ipairs(M.ACH) do M.ACH_BY_ID[a.id] = a end

---------------------------------------------------------------- ежедневные задания
-- Прогресс копится в течение дня по всем забегам.
M.QUESTS = {
  { id = "q_kills", desc = "Побед над монстрами: %d", goal = 25, stat = "kills" },
  { id = "q_bosses", desc = "Побед над боссами: %d", goal = 3, stat = "bosses" },
  { id = "q_gold", desc = "Собрано золота: %d", goal = 40, stat = "goldTotal" },
  { id = "q_power", desc = "Применений умения: %d", goal = 6, stat = "powerUses" },
  { id = "q_chests", desc = "Открыто сундуков: %d", goal = 5, stat = "chests" },
  { id = "q_potions", desc = "Выпито зелий: %d", goal = 6, stat = "potions" },
  { id = "q_steps", desc = "Шагов: %d", goal = 80, stat = "steps" },
}
M.QUEST_XP = 60

local function hash(str)
  local h = 5381
  for i = 1, #str do h = (h * 33 + str:byte(i)) % 2147483647 end
  return h
end

-- Задания дня (3 разных) — детерминированно от даты "YYYY-MM-DD".
function M.questsFor(day)
  local h = hash(day)
  local idx, out, used = {}, {}, {}
  for i = 1, #M.QUESTS do idx[i] = i end
  for k = 1, 3 do
    h = (h * 16807) % 2147483647
    local pick = (h % (#idx - k + 1)) + k
    idx[k], idx[pick] = idx[pick], idx[k]
    local q = M.QUESTS[idx[k]]
    out[k] = { id = q.id, stat = q.stat, goal = q.goal, desc = string.format(q.desc, q.goal), n = 0, done = false }
  end
  return out
end

---------------------------------------------------------------- пепел: постоянные улучшения
M.UPGRADES = {
  { id = "vit", name = "Стойкость", desc = "+1 к макс. здоровью", costs = { 3, 5, 8, 12, 17 } },
  { id = "armor", name = "Латы", desc = "+1 к броне на старте", costs = { 4, 9, 15 } },
  { id = "mana", name = "Запас маны", desc = "+1 к мане на старте", costs = { 3, 6, 10 } },
  { id = "gold", name = "Кошель", desc = "+5 золота на старте", costs = { 2, 4, 7 } },
  { id = "potion", name = "Травник", desc = "Зелья здоровья: +1 к лечению", costs = { 6, 14 } },
  { id = "choice", name = "Щедрость", desc = "+1 вариант награды за босса", costs = { 18 } },
}
M.UPG_BY_ID = {}
for _, u in ipairs(M.UPGRADES) do M.UPG_BY_ID[u.id] = u end

function M.upgLevel(p, id) return (p.upg and p.upg[id]) or 0 end
-- цена следующего уровня; nil — максимум
function M.upgCost(p, id)
  local u = M.UPG_BY_ID[id]
  return u.costs[M.upgLevel(p, id) + 1]
end
function M.buyUpgrade(p, id)
  local c = M.upgCost(p, id)
  if not c or (p.ash or 0) < c then return false end
  p.ash = p.ash - c
  p.upg = p.upg or {}
  p.upg[id] = M.upgLevel(p, id) + 1
  return true
end

---------------------------------------------------------------- профиль
function M.newProfile()
  return {
    v = 1, level = 1, xp = 0,
    unlocked = {},        -- id предмета/героя -> true
    ach = {},             -- id -> true
    runs = 0, wins = 0, bestScore = 0, bestLevel = 0,
    totals = { kills = 0, bosses = 0 },
    maxAsc = 0,           -- открыто ступеней Восхождения
    winsByHero = {},
    daily = nil,          -- { day = "...", quests = {...} }
    ash = 0, upg = {},    -- пепел и купленные улучшения
    bestEndless = 0,      -- рекорд этажа в бесконечной башне
  }
end

-- путь наград менялся: открыть всё, что положено по уже достигнутому уровню
function M.syncUnlocks(p)
  for lvl = 2, p.level or 1 do
    local r = M.TRACK[lvl]
    if r then
      if r.item then p.unlocked[r.item] = true end
      if r.hero then p.unlocked[r.hero] = true end
      if r.items then for _, id in ipairs(r.items) do p.unlocked[id] = true end end
    end
  end
end

function M.isUnlocked(p, id) return p.unlocked[id] == true end

function M.heroUnlocked(p, heroId)
  if heroId == "wanderer" then return true end
  return p.unlocked[heroId] == true
end

-- уровень профиля, на котором открывается герой (для подсказки в меню)
function M.heroUnlockLevel(heroId)
  for lvl, r in pairs(M.TRACK) do if r.hero == heroId then return lvl end end
end

function M.itemUnlockLevel(id)
  for lvl, r in pairs(M.TRACK) do
    if r.item == id then return lvl end
    if r.items then for _, x in ipairs(r.items) do if x == id then return lvl end end end
  end
end

-- закрытые предметы для G.new({ locked = ... })
function M.lockedItems(p)
  local set = {}
  for id in pairs(M.allLockable()) do if not p.unlocked[id] then set[id] = true end end
  return set
end

function M.unlockedCount(p)
  local n, total = 0, 0
  for id, def in pairs(Items.list) do
    if not def.cursed then
      total = total + 1
      if not M.allLockable()[id] or p.unlocked[id] then n = n + 1 end
    end
  end
  return n, total
end

function M.ensureDaily(p, day)
  if not p.daily or p.daily.day ~= day then p.daily = { day = day, quests = M.questsFor(day) } end
  return p.daily
end

-- Слава за забег (без бонусов достижений/заданий)
function M.runXp(s)
  local st = s.stats
  local xp = 15 * (s.level.idx - 1) + st.kills + 20 * st.bosses + (s.won and 150 or 0)
  xp = math.floor(xp * (1 + 0.15 * (s.asc or 0)))
  return math.max(10, xp)
end

-- Достижения, выполненные к текущему моменту забега и ещё не полученные
function M.newAchievements(p, s, won)
  local ctx = { s = s, p = p, won = won }
  local out = {}
  for _, a in ipairs(M.ACH) do
    if not p.ach[a.id] and a.prog(s.stats, ctx) >= a.goal then out[#out + 1] = a end
  end
  return out
end

-- ближайшее невыполненное достижение (для «ещё чуть-чуть»)
function M.nearest(p, s)
  local ctx = { s = s, p = p, won = s.won }
  local best, bestR
  for _, a in ipairs(M.ACH) do
    if not p.ach[a.id] then
      local v = a.prog(s.stats, ctx)
      local r = v / a.goal
      if r < 1 and r > 0 and (not bestR or r > bestR) then best, bestR = { a = a, v = v }, r end
    end
  end
  return best
end

-- Добавить Славу, вернуть список повышений { level, reward }
function M.addXp(p, xp)
  local ups = {}
  p.xp = p.xp + xp
  while p.xp >= M.xpFor(p.level) do
    p.xp = p.xp - M.xpFor(p.level)
    p.level = p.level + 1
    local r = M.TRACK[p.level]
    if r then
      if r.item then p.unlocked[r.item] = true end
      if r.hero then p.unlocked[r.hero] = true end
      if r.items then for _, id in ipairs(r.items) do p.unlocked[id] = true end end
    end
    ups[#ups + 1] = { level = p.level, reward = r }
  end
  return ups
end

-- Итог забега. Возвращает отчёт для экрана наград:
-- { xpStart, levelStart, parts = {{label, xp}}, ach = {...}, quests = {...}, ups = {...}, ascUnlocked }
function M.recordRun(p, s, day, alreadyAch)
  local rep = { xpStart = p.xp, levelStart = p.level, parts = {}, ach = {}, quests = {}, ups = {} }
  local won = s.won
  p.runs = p.runs + 1
  p.totals.kills = p.totals.kills + s.stats.kills
  p.totals.bosses = p.totals.bosses + s.stats.bosses
  if s.mode == "endless" then
    if s.level.idx > (p.bestEndless or 0) then p.bestEndless = s.level.idx; rep.newFloor = true end
  elseif s.level.idx > p.bestLevel then p.bestLevel = s.level.idx end
  rep.ash = s.ash or 0
  p.ash = (p.ash or 0) + rep.ash
  local total = 0
  local function part(label, xp) rep.parts[#rep.parts + 1] = { label = label, xp = xp }; total = total + xp end
  part("Этаж " .. s.level.idx .. ", врагов " .. s.stats.kills .. ", боссов " .. s.stats.bosses, M.runXp(s))
  -- достижения (часть могла быть выдана по ходу забега — alreadyAch)
  for _, a in ipairs(alreadyAch or {}) do rep.ach[#rep.ach + 1] = a end
  for _, a in ipairs(M.newAchievements(p, s, won)) do
    p.ach[a.id] = true
    rep.ach[#rep.ach + 1] = a
  end
  for _, a in ipairs(rep.ach) do part("Достижение: " .. a.name, a.xp) end
  -- ежедневные задания
  if day then
    local d = M.ensureDaily(p, day)
    for _, q in ipairs(d.quests) do
      if not q.done then
        q.n = math.min(q.goal, q.n + (s.stats[q.stat] or 0))
        if q.n >= q.goal then
          q.done = true
          rep.quests[#rep.quests + 1] = q
          part("Задание: " .. q.desc, M.QUEST_XP)
        end
      end
    end
  end
  if won then
    p.wins = p.wins + 1
    p.winsByHero[s.heroId] = (p.winsByHero[s.heroId] or 0) + 1
    if (s.asc or 0) >= p.maxAsc and p.maxAsc < 8 then
      p.maxAsc = (s.asc or 0) + 1
      rep.ascUnlocked = p.maxAsc
    end
  end
  local sc = s.score or 0
  if sc > p.bestScore then p.bestScore = sc; rep.newBest = true end
  rep.xp = total
  rep.ups = M.addXp(p, total)
  return rep
end

-- Выдать достижение по ходу забега (тост); Слава начисляется в recordRun
function M.grantLive(p, s)
  local got = M.newAchievements(p, s, false)
  for _, a in ipairs(got) do p.ach[a.id] = true end
  return got
end

return M
