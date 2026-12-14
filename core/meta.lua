-- Мета-прогрессия: профиль, Слава (XP) и путь наград, достижения, ежедневные задания.
-- Чистый Lua без love.*: используется клиентом, тестами и симулятором.
local Items = require("core.data.items")
local Seasons = require("core.data.seasons")
local Room = require("core.data.room")

local M = {}

---------------------------------------------------------------- путь наград
-- уровень профиля -> награда. Каждый забег приносит Славу, почти каждый — новый уровень.
M.TRACK = {
  -- ядра сборок открываются пачками по 2–3 предмета, герои — через несколько уровней
  [2] = { items = { "soft_boots", "shadow_hood" } },
  [3] = { hero = "poisoner", items = { "venom_tithe", "acid_blood" } },
  [4] = { items = { "resonance", "mana_battery", "echo" } },
  [5] = { hero = "rogue", items = { "assassin_mark", "shadow_strike", "dusk_cloak" } },
  [6] = { items = { "mirror_shield", "living_armor", "spiked_armor" } },
  [7] = { hero = "necromancer", items = { "chain_lightning" } },
  [8] = { items = { "gilded_edge", "mercenary_scales", "midas_hand" } },
  [9] = { hero = "paladin", items = { "soul_forge", "blade_dance", "black_candle" } },
  [10] = { items = { "bone_ward" } },
  [11] = { hero = "pyromancer", items = { "viper_cloak", "venom_shell", "toxic_blade" } },
  [12] = { items = { "storm_crown", "overcharge", "endless_circle" } },
  [13] = { hero = "executioner", items = { "meteor" } },
  [14] = { hero = "archer", items = { "fortress", "anvil", "aegis" } },
  [15] = { hero = "cleric", items = { "sin_price", "pact", "ritual_dagger" } },
  [16] = { hero = "king", items = { "greed" } },
  [17] = { hero = "warlock", items = { "snake_heart", "twin_rune" } },
  [18] = { hero = "smith", items = { "second_wind", "reaper_scythe" } },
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
  -- цифр немного (мета не должна вдвое облегчать игру), остальное — новые варианты выбора
  { id = "vit", name = "Стойкость", desc = "+1 к макс. здоровью", costs = { 3, 7 } },
  { id = "armor", name = "Латы", desc = "+1 к броне на старте", costs = { 5, 12 } },
  { id = "mana", name = "Запас маны", desc = "+1 к мане на старте", costs = { 3, 6, 10 } },
  { id = "gold", name = "Кошель", desc = "+5 золота на старте", costs = { 2, 4, 7 } },
  { id = "potion", name = "Травник", desc = "Зелья здоровья: +1 к лечению", costs = { 8 } },
  { id = "scout", name = "Паломник", desc = "+1 вариант благословения в святилище", costs = { 12 } },
  { id = "choice", name = "Щедрость", desc = "+1 вариант награды за босса", costs = { 18 } },
}
-- ритуал перед забегом: тратится каждый раз, не больше одного за забег
-- ритуал — сделка: бонус за цену внутри забега; пепел покупает право выбрать сделку, а не силу
M.RITUALS = {
  { id = "loot", name = "Богатая добыча", plus = "Синие и выше предметы вдвое чаще", minus = "монстров на этажах больше", cost = 5 },
  { id = "greed", name = "Жадность", plus = "Золото с карт вдвое больше", minus = "у Торговца и в сундуках всё дороже на 7", cost = 5 },
  { id = "gift", name = "Проклятый дар", plus = "Выбрать предмет из трёх, один — не ниже синего", minus = "случайное проклятие со старта", cost = 5 },
  { id = "omen", name = "Знамение", plus = "Выбрать набор: его предметы чаще в наградах", minus = "−2 к макс. здоровью", cost = 5 },
  { id = "reroll", name = "Переброс", plus = "3 бесплатные замены вариантов", minus = "награда за босса — из двух, а не из трёх", cost = 5 },
  { id = "glass", name = "Стеклянная пушка", plus = "Умение дешевле на 1, +2 маны на старте", minus = "−6 к макс. здоровью", cost = 5 },
}
for _, r in ipairs(M.RITUALS) do r.desc = r.plus .. ". Цена: " .. r.minus end
M.RITUAL_BY_ID = {}
for _, r in ipairs(M.RITUALS) do M.RITUAL_BY_ID[r.id] = r end
function M.payRitual(p, id)
  local r = M.RITUAL_BY_ID[id]
  if not r or (p.ash or 0) < r.cost then return false end
  p.ash = p.ash - r.cost
  return true
end

M.UPG_BY_ID = {}
for _, u in ipairs(M.UPGRADES) do M.UPG_BY_ID[u.id] = u end

-- уровень не выше числа ступеней (старые профили могли купить больше, чем есть теперь)
function M.upgLevel(p, id)
  local u = M.UPG_BY_ID[id]
  local l = (p.upg and p.upg[id]) or 0
  return u and math.min(l, #u.costs) or l
end

-- улучшения для забега с учётом нынешних ступеней
function M.runUpg(p)
  local out = {}
  for _, u in ipairs(M.UPGRADES) do out[u.id] = M.upgLevel(p, u.id) end
  return out
end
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
    towers = {},          -- id уровня -> { best = этаж, wins = { [сложность] = n }, open = открытая сложность }
    coins = 0,            -- монеты дома (Комната)
    decor = {},           -- id вещи -> true (коллекция Комнаты)
    room = nil,           -- раскладка и отделка Комнаты (core/data/room.newRoom)
    trophies = {},        -- id уровня -> лучшая сложность победы над финальным боссом
    t = 0,                -- время последнего изменения (синхронизация с сервером)
  }
end

-- старые профили: рекорды башни/бесконечной и Восхождение -> записи уровней и сложности
function M.migrate(p)
  p.towers = p.towers or {}
  p.coins = p.coins or 0
  p.decor = p.decor or {}
  p.trophies = p.trophies or {}
  p.room = p.room or Room.newRoom()
  Room.migrate(p)
  p.t = p.t or 0
  if not p.towers.tower then
    -- Восхождение k открыто победой на k-1: Героическая (4) — после победы на обычной,
    -- Легендарная (8) — после победы на Героической (Восхождение 4+ взято)
    local ma = p.maxAsc or 0
    local open = (ma >= 5 and 3) or (ma >= 1 and 2) or 1
    p.towers.tower = { best = p.bestLevel or 0, wins = { [1] = p.wins or 0 }, open = open }
  end
  if not p.towers.endless then p.towers.endless = { best = p.bestEndless or 0, wins = {}, open = 1 } end
  return p
end

function M.towerRec(p, id)
  p.towers = p.towers or {}
  local r = p.towers[id]
  if not r then r = { best = 0, wins = {}, open = 1 }; p.towers[id] = r end
  r.wins = r.wins or {}
  return r
end
function M.diffOpen(p, id) return (p.towers and p.towers[id] and p.towers[id].open) or 1 end

-- монеты дома за забег: этажи, боссы, победа; выше сложность — больше
M.DIFF_COIN = { 1, 1.5, 2 }
function M.runCoins(s)
  local st = s.stats
  local c = 3 * s.level.idx + 5 * st.bosses + (s.won and 40 or 0)
  return math.floor(c * (M.DIFF_COIN[s.diff or 1] or 1))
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

-- бонус новичка (+здоровье) — на первые 3 забега каждым героем: новый герой не должен
-- наказывать игрока, который его только что открыл
M.NOVICE_RUNS = 3
function M.isNovice(p, heroId)
  return ((p.heroRuns and p.heroRuns[heroId]) or 0) < M.NOVICE_RUNS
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
  p.heroRuns = p.heroRuns or {}
  p.heroRuns[s.heroId] = (p.heroRuns[s.heroId] or 0) + 1
  p.totals.kills = p.totals.kills + s.stats.kills
  p.totals.bosses = p.totals.bosses + s.stats.bosses
  local tid = s.tower or Seasons.levelOfMode(s.mode)
  local tr = M.towerRec(p, tid)
  if s.level.idx > (tr.best or 0) then
    tr.best = s.level.idx
    if s.mode == "endless" then rep.newFloor = true end
  end
  -- старые поля — для экранов, которые их ещё показывают
  if tid == "endless" then
    if s.level.idx > (p.bestEndless or 0) then p.bestEndless = s.level.idx end
  elseif tid == "tower" and s.level.idx > p.bestLevel then p.bestLevel = s.level.idx end
  rep.coins = M.runCoins(s)
  p.coins = (p.coins or 0) + rep.coins
  p.t = os.time()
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
    local d = s.diff or 1
    tr.wins[d] = (tr.wins[d] or 0) + 1
    local L = Seasons.level(tid)
    if L.diffs and d >= (tr.open or 1) and d < #Seasons.DIFFS then
      tr.open = d + 1
      rep.diffUnlocked = tr.open
    end
    if (s.asc or 0) >= p.maxAsc and p.maxAsc < 8 then p.maxAsc = (s.asc or 0) + 1 end
    -- трофей уровня: лучшая сложность, на которой побеждён финальный босс
    p.trophies = p.trophies or {}
    if d > (p.trophies[tid] or 0) then p.trophies[tid] = d; rep.trophy = tid end
  end
  -- вещи для Комнаты: финальный босс уровня, в Бесконечной — каждые 5 этажей (до 3 за забег)
  local drops = 0
  if won then drops = 1 elseif tid == "endless" then drops = math.min(3, math.floor((s.level.idx - 1) / 5)) end
  rep.decor = {}
  if drops > 0 then
    local x = ((s.seed or 1) * 7919 + p.runs * 104729) % 2147483647
    local function rng(n) x = (x * 48271) % 2147483647; return x % n + 1 end
    p.decor = p.decor or {}
    for _ = 1, drops do
      local it, dup = Room.roll(rng, tid, s.diff or 1, p.decor)
      if it then
        if dup then
          local c = Room.DUP_COINS[it.rarity] or 15
          p.coins = (p.coins or 0) + c
          rep.decor[#rep.decor + 1] = { id = it.id, dup = true, coins = c }
        else
          p.decor[it.id] = (p.decor[it.id] or 0) + 1
          -- откуда вещь: уровень, сложность, день; в Бесконечной — этаж
          p.drops = p.drops or {}
          p.drops[it.id] = p.drops[it.id] or {}
          table.insert(p.drops[it.id], { l = tid, d = s.diff or 1, day = os.date("%Y-%m-%d"), f = (not won) and s.level.idx or nil })
          rep.decor[#rep.decor + 1] = { id = it.id }
        end
      end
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
