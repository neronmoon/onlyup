-- Простой бот: перебор ходов с просмотром вперёд на depth ходов (клон состояния).
local G = require("core.game")
local Items = require("core.data.items")
local RNG = require("core.rng")

-- Честный бот: в клоне будущие карты неизвестны — генератор перемешивается,
-- иначе бот «видит» карты, которые ещё не выпали.
local function blindClone(s)
  local c = G.clone(s)
  c.rng = RNG.new(math.random(1, 2147483645))
  return c
end

local B = {}

-- замена вариантов (Торговец за золото, бесплатные от ритуала) — как у игрока;
-- CG_NOREROLL=1 отключает
local USE_REROLL = os.getenv("CG_NOREROLL") ~= "1"
local function legal(s)
  local acts = G.legal(s)
  if USE_REROLL and s.pending and G.canReroll(s) then acts[#acts + 1] = { type = "reroll" } end
  return acts
end

local rarityScore = { common = 6, rare = 10, epic = 13, legendary = 16 }

local function evaluate(s)
  if s.over then return s.won and 1e6 or -1e6 + s.level.idx * 1000 end
  local h = s.hero
  local v = h.hp * 4 + math.min(h.armor, 20) * 2.2 + h.mana * 0.8 + h.gold * 0.25 + h.trophies * 0.2
  v = v + h.maxHp * 2
  v = v - h.st.poison * 1.5 + h.st.stealth * 1.5
  -- свои статусы сезонных паков: bot — вес одного деления (минус — вред)
  for k, d in pairs(G.STATUSES) do if d.bot and (h.st[k] or 0) > 0 then v = v + d.bot * h.st[k] end end
  -- своя оценка сезона/башни (например, счётчики механики в s.flags)
  local L = G.levelDef(s)
  if L.botEval then v = v + L.botEval(s, G) end
  local SD = G.Seasons.list[L.season or "dungeon"]
  if SD and SD.botEval then v = v + SD.botEval(s, G) end
  v = v + s.level.idx * 200 + s.level.rowCursor * 3
  for i = 1, #s.items do
    local def = Items.list[s.items[i].id]
    v = v + (def.cursed and -4 or rarityScore[def.rarity]) * s.items[i].n
  end
  if s.pending then v = v + 5 end
  return v
end
B.evaluate = evaluate

local function search(s, depth)
  if depth == 0 or s.over then return evaluate(s) end
  local best = -math.huge
  local acts = legal(s)
  for i = 1, #acts do
    local c = blindClone(s)
    G.act(c, acts[i])
    local v = search(c, depth - 1)
    if v > best then best = v end
  end
  return best
end

function B.choose(s, depth)
  depth = depth or 2
  local acts = legal(s)
  local best, bestA = -math.huge, acts[1]
  for i = 1, #acts do
    local c = blindClone(s)
    G.act(c, acts[i])
    local v = search(c, depth - 1)
    if v > best then best, bestA = v, acts[i] end
  end
  return bestA
end

return B
