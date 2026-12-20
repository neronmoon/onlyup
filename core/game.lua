-- Ядро игры: чистая логика без рендера.
-- G.new(opts) -> state;  G.act(state, action) -> events;  G.legal(state) -> actions
local RNG = require("core.rng")
local U = require("core.util")
local Items = require("core.data.items")
local Enemies = require("core.data.enemies")
local Heroes = require("core.data.heroes")
local Seasons = require("core.data.seasons")

local G = {}
G.Items, G.Enemies, G.Heroes, G.Seasons = Items, Enemies, Heroes, Seasons
G.RNG = RNG
local Packs = require("core.data.packs")
G.Packs = Packs

G.COLS = 3
G.STORED_ROWS = 4      -- в памяти 4 ряда вперёд (4-й — «туман»)
G.BASE_VISIBLE = 3
G.LEVELS = 10 -- этажей башни; каждый третий (кроме последнего) — святилище без босса
G.SHRINE_EVERY = 3
G.ENEMY_WEIGHT = tonumber(os and os.getenv and os.getenv("CG_EW") or "") or 75
G.ENEMY_SCALE = tonumber(os and os.getenv and os.getenv("CG_ES") or "") or 1.55
G.ENEMY_RAND = tonumber(os and os.getenv and os.getenv("CG_ER") or "") or 3
-- обычная башня (без Восхождения) мягче: сила монстров и боссов × EASE
G.EASE = tonumber(os and os.getenv and os.getenv("CG_EASE") or "") or 0.92
-- описание уровня (башни) забега; старые сохранения без s.tower — по s.mode
function G.levelDef(s) return Seasons.level(s.tower or Seasons.levelOfMode(s.mode)) end
local function eased(s, v)
  if (s.asc or 0) == 0 and G.levelDef(s).ease and G.EASE ~= 1 then return math.max(1, math.floor(v * G.EASE + 0.5)) end
  return v
end
G.BOSS_BASE = tonumber(os and os.getenv and os.getenv("CG_BB") or "") or 5
G.KILL_MANA = tonumber(os and os.getenv and os.getenv("CG_KM") or "") or 1

---------------------------------------------------------------- события
local function emit(s, ev)
  if s._ev then s._ev[#s._ev + 1] = ev end
end
G.emit = emit

---------------------------------------------------------------- предметы
local function itemCount(s, id)
  for i = 1, #s.items do if s.items[i].id == id then return s.items[i].n end end
  return 0
end
G.itemCount = itemCount

function G.curseCount(s)
  local c = 0
  for i = 1, #s.items do
    if Items.list[s.items[i].id].cursed then c = c + s.items[i].n end
  end
  return c
end

-- наборы: разные предметы одного набора дают бонусы на 2 и 4 предметах
function G.setCount(s, set)
  local n = 0
  for i = 1, #s.items do if Items.list[s.items[i].id].set == set then n = n + 1 end end
  return n
end

function G.activeSetBonuses(s)
  local out = {}
  if not Items.sets then return out end
  local counts = {}
  for i = 1, #s.items do
    local st = Items.list[s.items[i].id].set
    if st then counts[st] = (counts[st] or 0) + 1 end
  end
  for _, id in ipairs(Items.setOrder) do
    local c = counts[id] or 0
    for _, b in ipairs(Items.sets[id].bonuses) do if c >= b.need then out[#out + 1] = b end end
  end
  return out
end

function G.mod(s, key)
  local sum = 0
  for i = 1, #s.items do
    local it = s.items[i]
    local m = Items.list[it.id].mods
    if m and m[key] then sum = sum + m[key] * it.n end
  end
  for _, b in ipairs(G.activeSetBonuses(s)) do
    if b.mods and b.mods[key] then sum = sum + b.mods[key] end
  end
  if s.bless and s.bless[key] then sum = sum + s.bless[key] end
  -- правила башни и сезона (сезонные паки): постоянные моды на весь забег
  local L = G.levelDef(s)
  if L.mods and L.mods[key] then sum = sum + L.mods[key] end
  local SD = Seasons.list[L.season or "dungeon"]
  if SD and SD.mods and SD.mods[key] then sum = sum + SD.mods[key] end
  return sum
end

local function fire(s, hook, ctx)
  ctx = ctx or {}
  -- копия списка: хуки могут добавлять предметы
  local list = {}
  for i = 1, #s.items do list[i] = s.items[i] end
  for i = 1, #list do
    local it = list[i]
    local def = Items.list[it.id]
    local h = def.hooks and def.hooks[hook]
    if h then
      local before = s._ev and #s._ev or 0
      h(s, ctx, it.n, G)
      if s._ev and #s._ev > before then
        -- подсветка сработавшего предмета ставится перед его эффектами
        table.insert(s._ev, before + 1, { t = "proc", item = it.id })
      end
    end
  end
  for _, b in ipairs(G.activeSetBonuses(s)) do
    local h = b.hooks and b.hooks[hook]
    if h then h(s, ctx, 1, G) end
  end
  -- правила башни (сезонные паки)
  local L = G.levelDef(s)
  local lh = L.hooks and L.hooks[hook]
  if lh then lh(s, ctx, 1, G) end
  local SD = Seasons.list[L.season or "dungeon"]
  local sh = SD and SD.hooks and SD.hooks[hook]
  if sh then sh(s, ctx, 1, G) end
  return ctx
end

-- снять броню / ману (кислота, высасывание и т.п.); не ниже 0
function G.loseArmor(s, n, src)
  local h = s.hero
  n = math.min(n, h.armor)
  if n <= 0 then return 0 end
  h.armor = h.armor - n
  emit(s, { t = "armor", n = -n, total = h.armor, src = src })
  return n
end
function G.loseMana(s, n, src)
  local h = s.hero
  n = math.min(n, h.mana)
  if n <= 0 then return 0 end
  h.mana = h.mana - n
  emit(s, { t = "mana", n = -n, src = src })
  return n
end
G.fire = fire

-- надпись для игрока (клиент: над героем или над картой row/col). opts: color, row, col, sound
function G.note(s, text, opts)
  opts = opts or {}
  emit(s, { t = "note", text = text, color = opts.color, row = opts.row, col = opts.col, sound = opts.sound })
end

-- положить карту на поле (с анимацией появления)
function G.setCard(s, r, c, card)
  card.lx = c
  if G.fitZone then G.fitZone(card, c) end
  s.board[r][c] = card
  emit(s, { t = "spawn", row = r, col = c })
end

function G.addItem(s, id)
  local def = Items.list[id]
  local found
  for i = 1, #s.items do if s.items[i].id == id then found = s.items[i] end end
  if found then found.n = found.n + 1
  else found = { id = id, n = 1 }; s.items[#s.items + 1] = found end
  local c = G.curseCount(s)
  if c > s.stats.maxCurses then s.stats.maxCurses = c end
  emit(s, { t = "item", item = id })
  if def.hooks and def.hooks.onPickup then
    local before = s._ev and #s._ev or 0
    def.hooks.onPickup(s, {}, 1, G)
  end
  fire(s, "onItemGained", { id = id, def = def })
end

---------------------------------------------------------------- герой
function G.heal(s, n, src)
  local h = s.hero
  if n > 0 then n = n + G.mod(s, "healBonus") end
  local before = h.hp
  local over = h.hp + n - h.maxHp
  h.hp = math.min(h.maxHp, h.hp + n)
  if h.hp > before then emit(s, { t = "heal", n = h.hp - before, src = src }) end
  -- Чаша изобилия: лечение сверх максимума превращается в броню
  if over > 0 and G.mod(s, "overheal") > 0 then
    local a = math.min(2, math.floor((over + 1) / 2))
    if a > 0 then G.addArmor(s, a, "overheal") end
  end
end

function G.loseMaxHp(s, n)
  local h = s.hero
  n = math.min(n, h.maxHp - 1)
  if n <= 0 then return end
  h.maxHp = h.maxHp - n
  h.hp = math.min(h.hp, h.maxHp)
  emit(s, { t = "maxhp", n = -n })
end

function G.addTrophies(s, n, src)
  if n <= 0 then return end
  s.hero.trophies = s.hero.trophies + n
  emit(s, { t = "trophy", n = n, src = src })
end

function G.addMaxHp(s, n)
  if n <= 0 then return end
  s.hero.maxHp = s.hero.maxHp + n
  s.hero.hp = s.hero.hp + n
  emit(s, { t = "maxhp", n = n })
  fire(s, "onMaxHp", { n = n })
end

function G.addArmor(s, n, src)
  if n <= 0 then return end
  s.hero.armor = s.hero.armor + n
  emit(s, { t = "armor", n = n, total = s.hero.armor, src = src })
end

function G.setArmor(s, v, src)
  local h = s.hero
  if G.mod(s, "anvil") > 0 then
    v = math.max(h.armor, math.min(h.armor + v, 2 * v))
  end
  emit(s, { t = "armor", n = v - h.armor, total = v, src = src })
  h.armor = v
end

function G.addMana(s, n, src)
  local h = s.hero
  local before = h.mana
  h.mana = math.min(h.maxMana, h.mana + n)
  emit(s, { t = "mana", n = h.mana - before, src = src })
end

function G.addGold(s, n, src)
  if n <= 0 then return end
  s.hero.gold = s.hero.gold + n
  s.stats.goldTotal = s.stats.goldTotal + n
  if s.hero.gold > s.stats.maxGold then s.stats.maxGold = s.hero.gold end
  emit(s, { t = "gold", n = n, src = src })
end

G.CC_TURNS = 2   -- Слепота/Бессилие от монстра: ходов за раз (раньше — сила монстра)
G.CC_MAX = 4     -- и не больше стольких ходов всего
-- статус от монстра: яд — по силе монстра, Слепота/Бессилие — коротко
function G.enemyStatus(s, name, v)
  if name == "poison" then return G.addStatus(s, name, v) end
  return G.addStatus(s, name, math.min(v, G.CC_TURNS))
end

function G.addStatus(s, name, n)
  if name == "poison" then n = n + G.mod(s, "poisonIn") end
  if name == "chill" and G.mod(s, "chillImmune") > 0 then
    if n > 0 then G.addArmor(s, 1, "chill_immune"); fire(s, "onStatusBlocked", { status = name, n = n }) end
    return
  end
  if (name == "blind" and G.mod(s, "blindImmune") > 0) or (name == "powerless" and G.mod(s, "powerlessImmune") > 0) then
    -- невосприимчивость не просто гасит статус, а превращает его в пользу (Фонарь, Железная воля)
    if n > 0 then fire(s, "onStatusBlocked", { status = name, n = n }) end
    return
  end
  if n <= 0 then return end
  local st = s.hero.st
  -- Слепота и Бессилие копятся не дольше G.CC_MAX ходов: иначе на поздних этажах умения выключаются насовсем
  if name == "blind" or name == "powerless" then
    n = math.min(n, G.CC_MAX - (st[name] or 0))
    if n <= 0 then return end
  end
  st[name] = math.min(99, (st[name] or 0) + n)
  if name == "poison" and st.poison > s.stats.maxPoison then s.stats.maxPoison = st.poison end
  emit(s, { t = "status", status = name, n = n, total = st[name] })
  fire(s, "onStatusGained", { status = name, n = n })
end

function G.loseHpSafe(s, n, src)
  local h = s.hero
  local d = math.min(n, h.hp - 1)
  if d > 0 then
    h.hp = h.hp - d
    s.tookDamage = true
    emit(s, { t = "hurt", n = d, armor = 0, src = src })
  end
end

local function checkDeath(s)
  local h = s.hero
  if h.hp > 0 then return end
  if G.mod(s, "secondWind") > 0 and not s.flags.secondWindUsed then
    s.flags.secondWindUsed = true
    h.hp = math.max(1, math.floor(h.maxHp / 2))
    emit(s, { t = "revive", hp = h.hp })
    emit(s, { t = "proc", item = "second_wind" })
    return
  end
  s.over = true
  emit(s, { t = "death" })
end

function G.damageHero(s, amount, src, info)
  -- кто ударил последним (для экрана итогов)
  local kc = info and s.board[info.row] and s.board[info.row][info.col]
  if kc and (kc.kind == "enemy" or kc.kind == "boss") then
    s.lastHit = { kind = kc.kind, id = kc.id, name = kc.name, v = kc.v, zone = kc.zone }
  end
  local ctx = fire(s, "beforeDamage", { amount = amount, src = src })
  amount = math.max(0, ctx.amount)
  if amount <= 0 then return end
  local h = s.hero
  local absorbed = math.min(h.armor, amount)
  h.armor = h.armor - absorbed
  local rest = amount - absorbed
  h.hp = h.hp - rest
  s.tookDamage = true
  emit(s, { t = "hurt", n = rest, armor = absorbed, src = src, row = info and info.row, col = info and info.col })
  if absorbed > 0 then fire(s, "onArmorAbsorb", { amount = absorbed, src = src }) end
  fire(s, "onDamageTaken", { amount = amount })
  checkDeath(s)
end

---------------------------------------------------------------- поле
function G.visibleRows(s)
  return U.clamp(G.BASE_VISIBLE + G.mod(s, "visibleRows"), 1, G.STORED_ROWS)
end

local PATH = function() return { kind = "path" } end
G.PATH = PATH
-- ряд с пропуском: одна из трёх клеток пустая (любая позиция), на неё шагнуть нельзя
local NONE = function() return { kind = "none" } end
G.NARROW_CHANCE = tonumber(os.getenv and os.getenv("CG_NR") or "") or 0.3
-- позиция клетки по горизонтали (колонки фиксированы)
local function laneOf(s, r, c) return c end
G.laneOf = laneOf
local function heroLane(s) return s.hero.x or s.hero.col end
G.heroLane = heroLane

local function isEnemy(card) return card.kind == "enemy" end
local function isBoss(card) return card.kind == "boss" end

function G.forVisibleEnemies(s, fn)
  local vr = G.visibleRows(s)
  for r = 1, vr do
    for c = 1, G.COLS do
      local card = s.board[r][c]
      if isEnemy(card) then fn(card, r, c) end
    end
  end
end

function G.countVisibleEnemies(s)
  local n = 0
  G.forVisibleEnemies(s, function() n = n + 1 end)
  return n
end

function G.hitEnemy(s, r, c, amount, src)
  local card = s.board[r][c]
  if src == "power" and amount > 0 then amount = amount + G.mod(s, "powerDamage") + G.mod(s, "powerPerCurse") * G.curseCount(s) end
  -- Позолоченное лезвие: +1 к урону умений и клинков за каждые 15 золота
  -- набор «Кости»: трофеи становятся силой умений и клинков
  if (src == "power" or src == "blade") and amount > 0 and G.mod(s, "trophyPower") > 0 then
    amount = amount + math.floor(s.hero.trophies / 10) * G.mod(s, "trophyPower")
  end
  if (src == "power" or src == "blade") and amount > 0 and G.mod(s, "gildedEdge") > 0 then
    amount = amount + math.floor(s.hero.gold / 15) * G.mod(s, "gildedEdge")
  end
  if isBoss(card) and amount > 0 then
    -- босс получает урон от умений и предметов; при силе 0 он повержен —
    -- подойти к нему можно без урона и забрать награду
    local n = math.min(amount, card.v)
    if n <= 0 then return end
    card.v = card.v - n
    emit(s, { t = "ehit", row = r, col = 2, n = n, src = src })
    if card.v <= 0 then emit(s, { t = "bossslain", row = r, id = card.id }) end
    return
  end
  if not isEnemy(card) or amount <= 0 then return end
  local was = card.v
  card.v = card.v - amount
  emit(s, { t = "ehit", row = r, col = c, n = amount, src = src })
  -- зеркальный монстр: урон умения отражается в героя (не больше, чем монстр реально принял; броня гасит)
  local edef = Enemies.list[card.id]
  if src == "power" and edef and edef.mirror and not s.flags.noReflect and not s.over then
    local back = math.min(amount, was)
    emit(s, { t = "proc", item = "mirror", row = r, col = c, n = back })
    G.damageHero(s, back, "mirror", { row = r, col = c })
  end
  -- Руна кровососа: не больше 2 лечений за одно применение умения
  if src == "power" and G.mod(s, "powerLeech") > 0 and (s.flags.leech or 0) < 2 then
    s.flags.leech = (s.flags.leech or 0) + 1
    G.heal(s, G.mod(s, "powerLeech"), "leech")
  end
  if card.v <= 0 then
    s.board[r][c] = { kind = "path", drop = true }
    s.stats.kills = s.stats.kills + 1
    emit(s, { t = "edie", row = r, col = c, src = src })
    -- любая смерть монстра — это победа: предметы «за победу» срабатывают и от клинков, умений и предметов
    local dead = { kind = "enemy", id = card.id, v = was }
    fire(s, "onEffectKill", { card = dead, v = was, src = src, row = r, col = c })
    if not s.over then fire(s, "onKill", { card = dead, row = r, col = c, src = src }) end
    if edef and edef.onKilled and not s.over then edef.onKilled(s, dead, { by = "effect", row = r, col = c, src = src }, G) end
  end
end

-- ряд поля r лежит до босса (святилища)? За ним — пустые клетки до конца этажа, туда ничего класть нельзя
function G.beforeBoss(s, r)
  return s.level.rowCursor - G.STORED_ROWS + r < s.level.rowsTotal
end

-- кладёт клинок на случайную простую клетку впереди (не на монстра, сундук, предмет или портал),
-- только до босса и не в ряд, где клинок уже лежит
local SPAWN_OK = { path = true, trace = true, toxin = true, gold = true, potion = true, mana = true, shield = true }
function G.spawnBlade(s)
  local cells = {}
  for r = 2, G.STORED_ROWS do
    if s.board[r] and G.beforeBoss(s, r) then
      local hasBlade = false
      for c = 1, G.COLS do if s.board[r][c].kind == "blade" then hasBlade = true end end
      if not hasBlade then
        for c = 1, G.COLS do
          if SPAWN_OK[s.board[r][c].kind] then cells[#cells + 1] = { r, c } end
        end
      end
    end
  end
  if #cells == 0 then return end
  local cell = RNG.pick(s.rng, cells)
  s.board[cell[1]][cell[2]] = { kind = "blade", v = 2 + math.floor(s.level.depth / 3), lx = laneOf(s, cell[1], cell[2]) }
  emit(s, { t = "spawn", row = cell[1], col = cell[2] })
end

function G.damageVisibleEnemies(s, amount, src)
  local targets = {}
  G.forVisibleEnemies(s, function(card, r, c) targets[#targets + 1] = { r, c } end)
  for i = 1, #targets do G.hitEnemy(s, targets[i][1], targets[i][2], amount, src) end
  -- босс занимает весь ряд: бьём его один раз
  for r = 1, G.visibleRows(s) do
    if isBoss(s.board[r][1]) then G.hitEnemy(s, r, 1, amount, src); break end
  end
end

-- соседи вокруг клетки (ряд 1, col): в рядах 1 и 2 всё, что не дальше одной колонки
-- соседи клетки (row, col): ряд выше, сам ряд и ряд ниже, не дальше одной колонки (row по умолчанию 1)
function G.damageAdjacent(s, col, amount, src, row)
  row = row or 1
  local hx = laneOf(s, row, col)
  local seen = {}
  for r = math.max(1, row - 1), math.min(G.visibleRows(s), row + 1) do
    for c = 1, G.COLS do
      local d = math.abs(laneOf(s, r, c) - hx)
      local card = s.board[r][c]
      if d <= 1 and not (r == row and c == col) and not seen[card] then
        seen[card] = true
        G.hitEnemy(s, r, c, amount, src)
      end
    end
  end
end

function G.shuffleVisible(s)
  local vr = G.visibleRows(s)
  local cells, cards = {}, {}
  for r = 1, vr do
    for c = 1, G.COLS do
      local card = s.board[r][c]
      if not isBoss(card) and card.kind ~= "none" and G.beforeBoss(s, r) then
        cells[#cells + 1] = { r, c }
        cards[#cards + 1] = card
      end
    end
  end
  RNG.shuffle(s.rng, cards)
  for i = 1, #cells do
    local r, c = cells[i][1], cells[i][2]
    s.board[r][c] = cards[i]
    cards[i].lx = laneOf(s, r, c)
    G.fitZone(cards[i], c)
  end
  emit(s, { t = "shuffle" })
end

---------------------------------------------------------------- генерация
---------------------------------------------------------------- Восхождение
-- Каждая ступень добавляет одно правило; ступени накопительные.
G.ASCENSION = {
  { name = "Боссы +2", desc = "Все боссы +2 к силе" },
  { name = "Цены +25%", desc = "Торговец и сундуки трофеев дороже" },
  { name = "Хрупкость", desc = "Макс. здоровье −2 на старте" },
  { name = "Элита", desc = "Усиленные монстры встречаются вдвое чаще" },
  { name = "Горькие зелья", desc = "Зелья здоровья: −1 к лечению" },
  { name = "Проклятый род", desc = "Проклятие «Ржавая цепь» на старте" },
  { name = "Злые глубины", desc = "С 4-го этажа монстры +1 к силе" },
  { name = "Владыка в ярости", desc = "Финальный босс +5 к силе" },
}
function G.asc(s, n) return (s.asc or 0) >= n end
function G.price(s, p)
  p = p + G.mod(s, "priceUp")
  if G.mod(s, "discount") > 0 then p = math.max(1, math.floor(p * (1 - 0.3 * math.min(2, G.mod(s, "discount"))) + 0.5)) end return G.asc(s, 2) and math.ceil(p * 1.25) or p end
-- режимы: "tower" — 10 этажей и финальный босс; "endless" — без конца, рекорд этажа
-- этажей в уровне; nil — бесконечный
function G.floors(s) return G.levelDef(s).floors end
function G.endless(s) return G.floors(s) == nil end
function G.isFinal(s, idx) return not G.endless(s) and idx == G.floors(s) end
function G.isShrine(s, idx) return idx % G.SHRINE_EVERY == 0 and not G.isFinal(s, idx) end
-- «глубина» для силы врагов и наград: святилища её почти не двигают
function G.depthOf(idx) return idx - math.floor(idx / G.SHRINE_EVERY) end

function G.bossValue(s, idx, d)
  d = d or G.depthOf(idx)
  local final = G.isFinal(s, idx)
  local v = final and 16 or (G.BOSS_BASE + d)
  if d > 7 then v = v + math.floor((d - 7) * 1.5) end -- бесконечная башня: боссы растут быстрее
  if G.asc(s, 1) then v = v + 2 end
  if G.asc(s, 8) and final then v = v + 5 end
  return eased(s, v)
end

-- пепел за босса: постоянная валюта, не сгорает при смерти
function G.ashFor(s)
  local d = s.level.depth
  return 2 + math.floor(d / 2) + (G.isFinal(s, s.level.idx) and 6 or 0)
end

-- благословения святилища (на забег)
G.BLESS = {
  vigor = { name = "Кровь титана", desc = "+3 к макс. здоровью и полное лечение", icon = "ui_heart_full" },
  temper = { name = "Закалка", desc = "Щиты: +1 к броне. Сразу +3 к броне", icon = "px_shield", mods = { shieldBonus = 1 } },
  alchemy = { name = "Алхимия", desc = "Зелья лечат на 2 больше", icon = "flask_big_red", mods = { potionBonus = 2 } },
  greed = { name = "Алчность", desc = "Золото с карт: +2. Сразу +10 золота", icon = "coin", mods = { goldBonus = 2 } },
  focus = { name = "Ясность", desc = "Зелья маны: +1 маны. Сразу +3 маны", icon = "flask_big_blue", mods = { manaBonus = 1 } },
  edge = { name = "Острый клинок", desc = "Клинки бьют на 2 сильнее", icon = "weapon_knight_sword", mods = { bladeBonus = 2 } },
  hearty = { name = "Живучесть", desc = "Сердца: ещё +1. Сразу +1 к макс. здоровью", icon = "ui_heart_full", mods = { heartBonus = 1 } },
  relic = { name = "Реликвия", desc = "", icon = nil },
}
G.BLESS_ORDER = { "vigor", "temper", "alchemy", "greed", "focus", "edge", "hearty", "relic" }

function G.applyBless(s, id, itemId)
  local b = G.BLESS[id]
  s.bless = s.bless or {}
  for k, v in pairs(b.mods or {}) do s.bless[k] = (s.bless[k] or 0) + v end
  if id == "vigor" then G.addMaxHp(s, 3); G.heal(s, 999, "bless")
  elseif id == "temper" then G.addArmor(s, 3, "bless")
  elseif id == "greed" then G.addGold(s, 10, "bless")
  elseif id == "focus" then G.addMana(s, 3, "bless")
  elseif id == "hearty" then G.addMaxHp(s, 1)
  elseif id == "relic" and itemId then G.addItem(s, itemId) end
end

local function depthValue(s, lo, hi, div)
  local d = s.level.depth
  return RNG.int(s.rng, lo, hi) + math.floor(d / div)
end

local RARITY_ORDER = { "common", "rare", "epic", "legendary" }
G.RARITY_ORDER = RARITY_ORDER
local RARITY_RANK = { common = 1, rare = 2, epic = 3, legendary = 4 }
G.SET_STEER = tonumber(os.getenv and os.getenv("CG_STEER") or "") or 0.45
local function rollRarity(s, minRarity)
  local w = Items.rarityWeights
  local list = {}
  local min = RARITY_RANK[minRarity or "common"] or 1
  -- сделка «Богатая добыча»: редкие и выше чаще
  local up = 1 + G.mod(s, "rarityUp")
  for i, r in ipairs(RARITY_ORDER) do if i >= min then list[#list + 1] = { r, w[r] * (i > 1 and up or 1) } end end
  return RNG.weighted(s.rng, list)
end

-- opts: cursed=true|false|nil(любой не проклятый по умолчанию), minRarity, exclude={id=true}
function G.rollItem(s, opts)
  opts = opts or {}
  local rarity = opts.cursed and nil or (opts._exact or rollRarity(s, opts.minRarity))
  local pool = {}
  for id, def in pairs(Items.list) do
    local ok = true
    if opts.cursed then ok = def.cursed == true
    else ok = not def.cursed and def.rarity == rarity end
    if ok and def.unique and itemCount(s, id) > 0 then ok = false end
    if ok and opts.exclude and opts.exclude[id] then ok = false end
    if ok and s.locked and s.locked[id] then ok = false end
    -- тематические предметы — только в своём сезоне; level — только в своей башне; pool = false — не выпадают сами (их выдаёт механика)
    if ok and def.season and def.season ~= (s.season or "dungeon") then ok = false end
    if ok and def.level and def.level ~= s.tower then ok = false end
    if ok and def.pool == false then ok = false end
    if ok then pool[#pool + 1] = id end
  end
  table.sort(pool) -- детерминизм независимо от порядка pairs
  -- ритуал «Знамение»: выбранный набор чаще в наградах
  if not opts.cursed and s.flags.omenSet and #pool > 1 and RNG.chance(s.rng, G.OMEN_CHANCE) then
    local f = {}
    for _, id in ipairs(pool) do if Items.list[id].set == s.flags.omenSet then f[#f + 1] = id end end
    if #f > 0 then pool = f end
  end
  -- сборка: почти в половине случаев предлагаем предмет из уже начатого набора
  if not opts.cursed and #pool > 1 and #s.items > 0 and RNG.chance(s.rng, G.SET_STEER) then
    local owned = {}
    for i = 1, #s.items do
      local d = Items.list[s.items[i].id]
      if d and d.set then owned[d.set] = true end
    end
    local f = {}
    for _, id in ipairs(pool) do
      local set = Items.list[id].set
      if set and owned[set] then f[#f + 1] = id end
    end
    if #f > 0 then pool = f end
  end
  if #pool == 0 then
    -- редкость исчерпана (все уникальные взяты) — на ступень ниже
    if not opts.cursed and rarity ~= "common" then
      local lower = RARITY_ORDER[(RARITY_RANK[rarity] or 2) - 1]
      return G.rollItem(s, { minRarity = lower, exclude = opts.exclude, _exact = lower })
    end
    return nil
  end
  return RNG.pick(s.rng, pool)
end

local function itemPrice(s, id)
  local base = ({ common = 6, rare = 11, epic = 16, legendary = 22 })[Items.list[id].rarity]
  return G.price(s, base + s.level.depth)
end

local function makeEnemy(s)
  local biome = Enemies.biomes[s.level.biome]
  -- новый тип этажа вводит механики по одной: «поздние» монстры только со второго этажа биома
  local pool = biome.pool
  if s.level.depth % 2 == 1 then
    pool = {}
    for _, eid in ipairs(biome.pool) do if not Enemies.list[eid].late then pool[#pool + 1] = eid end end
  end
  -- без повторов подряд: недавно выпавшие виды пропускаем, пока в пуле есть другие
  s.recentEnemies = s.recentEnemies or {}
  local recent, keep = s.recentEnemies, G.ALLOW_REPEATS and 0 or math.max(0, math.min(3, #pool - 2))
  if keep > 0 then
    local fresh = {}
    for _, eid in ipairs(pool) do
      local seen = false
      for k = math.max(1, #recent - keep + 1), #recent do if recent[k] == eid then seen = true end end
      if not seen then fresh[#fresh + 1] = eid end
    end
    if #fresh > 0 then pool = fresh end
  end
  -- и не тот, что уже стоит на поле: два одинаковых монстра на экране — только если других нет
  if not G.ALLOW_REPEATS and s.board then
    local on, fresh = {}, {}
    for _, row in ipairs(s.board) do for _, c in pairs(row) do if type(c) == "table" and c.kind == "enemy" then on[c.id] = true end end end
    for _, eid in ipairs(pool) do if not on[eid] then fresh[#fresh + 1] = eid end end
    if #fresh > 0 then pool = fresh end
  end
  local id = RNG.pick(s.rng, pool)
  recent[#recent + 1] = id
  if #recent > 6 then table.remove(recent, 1) end
  local def = Enemies.list[id]
  local v = RNG.int(s.rng, 1, G.ENEMY_RAND) + math.floor(s.level.depth * G.ENEMY_SCALE) + (def.bonus or 0)
  if s.level.depth >= 3 and RNG.chance(s.rng, G.asc(s, 4) and 0.25 or 0.12) then v = v + 2 end
  if G.asc(s, 7) and s.level.depth >= 4 then v = v + 1 end
  v = v + G.mod(s, "enemyPlus")
  -- первые два этажа мягче: войти в игру легко, трудно дальше
  if s.level.depth <= 2 then v = v - 1 end
  v = eased(s, math.max(1, v))
  -- направление удара у вида монстра всегда одно и то же
  return { kind = "enemy", id = id, v = v, zone = def.zone, status = def.status }
end

-- у края поля удар вбок разворачивается внутрь, чтобы не бить в пустоту
local MIRROR = { left = "right", right = "left", frontleft = "frontright", frontright = "frontleft" }
local function fitZone(card, c)
  local z = card.zone
  if not z or not MIRROR[z] then return end
  if (c == 1 and (z == "left" or z == "frontleft")) or (c == G.COLS and (z == "right" or z == "frontright")) then card.zone = MIRROR[z] end
end
G.fitZone = fitZone

-- зоны удара: какие смещения героя относительно монстра (−1 слева, 0 прямо, +1 справа) бьются
G.ZONES = {
  front = { [0] = true }, left = { [-1] = true }, right = { [1] = true },
  frontleft = { [-1] = true, [0] = true }, frontright = { [0] = true, [1] = true },
  fan = { [-1] = true, [0] = true, [1] = true },
}

-- Следы: что остаётся на месте врага, который ударил и ушёл.
-- fx: dmg (урон, броня гасит), poison/blind/powerless (статус), trophy (+трофеи), nil — пусто
G.TRACES = {
  bones  = { name = "Кости",        fx = "trophy",    v = 1, desc = "+1 трофей" },
  spores = { name = "Споры",        fx = "poison",    v = 2, desc = "Яд +2" },
  fog    = { name = "Чумной туман", fx = "blind",     v = 2, desc = "Слепота +2" },
  trap   = { name = "Капкан",       fx = "dmg",       v = 2, desc = "2 урона" },
  fire   = { name = "Пламя",        fx = "dmg",       v = 3, desc = "3 урона" },
  seal   = { name = "Печать",       fx = "powerless", v = 2, desc = "Бессилие +2" },
  rubble = { name = "Обломки",      v = 0, desc = "Ничего не даёт" },
  -- Новогодний сезон
  frost  = { name = "Иней",         fx = "chill",     v = 2, desc = "Холод +2: зелья лечат вдвое слабее" },
  ice    = { name = "Наледь",       fx = "slide",     v = 0, desc = "Герой скользит ещё на ряд вперёд" },
}
-- вредные следы (для Плаща следопыта); кости и лужи яда — полезный ресурс для сборок
G.HARMFUL_TRACE = { dmg = true, blind = true, powerless = true, chill = true, slide = true }

-- сезонные паки: свои следы, виды карт, черты боссов и статусы героя
G.CARD_KINDS = {}   -- kind -> { name, cat, desc(card), make(s, G), apply(s, card, col, G) }
G.BOSS_TRAITS = {}  -- trait -> { turn(s, boss, r, G), onHit(s, boss, G) }
G.STATUSES = {}     -- name -> { name, desc, good, color }
for _, pack in ipairs(Packs.list) do
  for id, t in pairs(pack.traces or {}) do assert(not G.TRACES[id], "след " .. id); G.TRACES[id] = t end
  for k, d in pairs(pack.cards or {}) do d.kind = k; d.season = pack.id; G.CARD_KINDS[k] = d end
  for k, d in pairs(pack.traits or {}) do G.BOSS_TRAITS[k] = d end
  for k, d in pairs(pack.statuses or {}) do G.STATUSES[k] = d end
end
local function traceHarmful(def)
  if def.harmful ~= nil then return def.harmful end
  return G.HARMFUL_TRACE[def.fx or ""] == true or (G.STATUSES[def.fx or ""] ~= nil and not G.STATUSES[def.fx].good)
end
G.traceHarmful = traceHarmful

function G.traceFor(s, card)
  local def = Enemies.list[card.id]
  local id = def and def.leaves
  local t
  if id == "puddle" then
    t = { kind = "toxin", v = 2 }
  elseif id and G.TRACES[id] then
    t = { kind = "trace", id = id, v = G.TRACES[id].v }
  else
    t = PATH()
  end
  t.lx = card.lx
  return t
end

-- одинаковые карты в одном ряду запрещены: в каждом ряду должен быть выбор
local function sameKey(card)
  if card.kind == "enemy" then return "e:" .. card.id end
  if card.kind == "item" then return "i:" .. card.id end
  return card.kind
end
G.sameKey = sameKey

local genCard1
local function genCard(s, allowEnemy, avoid)
  local c
  for _ = 1, 12 do
    c = genCard1(s, allowEnemy)
    if not (avoid and avoid[sameKey(c)]) then return c end
  end
  return c
end

genCard1 = function(s, allowEnemy)
  local d = s.level.depth
  local w = {
    { "enemy", allowEnemy and (G.ENEMY_WEIGHT + G.mod(s, "enemyWeight")) or 0 },
    { "gold", 9 }, { "potion", 7 }, { "shield", 7 }, { "mana", 6 },
    { "toxin", 4 }, { "chest", 1.5 }, { "item", 1 }, { "blade", 2 },
    { "heart", 0.6 },
    { "trophy_chest", d >= 3 and 1.5 or 0 },
    -- Подарки — только в сезонах, где они есть
    { "gift", Seasons.season(s.season).gifts and (3 + G.mod(s, "giftWeight")) or 0 },
    { "curse_chest", d >= 2 and 1.5 or 0 },
  }
  -- свои карты башни (сезонные паки): вес из levels[id].cards, мод "<kind>Weight" добавляет
  local LC = G.levelDef(s).cards
  if LC then
    local ks = {}
    for k in pairs(LC) do ks[#ks + 1] = k end
    table.sort(ks)
    for _, k in ipairs(ks) do w[#w + 1] = { k, math.max(0, LC[k] + G.mod(s, k .. "Weight")) } end
  end
  local kind = RNG.weighted(s.rng, w)
  if G.CARD_KINDS[kind] then return G.CARD_KINDS[kind].make(s, G) end
  if kind == "enemy" then return makeEnemy(s) end
  if kind == "gold" then return { kind = "gold", v = depthValue(s, 2, 4, 2) } end
  if kind == "potion" then return { kind = "potion", v = depthValue(s, 2, 4, 2) } end
  if kind == "shield" then return { kind = "shield", v = depthValue(s, 2, 4, 2) } end
  if kind == "mana" then return { kind = "mana", v = 1 + math.floor(d / 3) + RNG.int(s.rng, 0, 1) } end
  if kind == "toxin" then return { kind = "toxin", v = RNG.int(s.rng, 1, 2) + math.floor(d / 3) } end
  if kind == "blade" then return { kind = "blade", v = 1 + math.floor(d / 3) + RNG.int(s.rng, 0, 1) } end
  if kind == "heart" then return { kind = "heart", v = 1 } end
  if kind == "gift" then return { kind = "gift" } end
  if kind == "item" then
    local id = G.rollItem(s)
    if id then return { kind = "item", id = id } end
    return { kind = "gold", v = depthValue(s, 2, 4, 2) }
  end
  return { kind = kind } -- сундуки
end

local function genRow(s)
  local L = s.level
  L.rowCursor = L.rowCursor + 1
  local k = L.rowCursor
  if k == L.rowsTotal then
    if L.shrine then
      local sh = { kind = "shrine" }
      return { sh, sh, sh }
    end
    local boss = { kind = "boss", id = L.boss.id, v = L.boss.v, name = L.boss.name, trait = L.boss.trait }
    return { boss, boss, boss }
  elseif k > L.rowsTotal then
    return { PATH(), PATH(), PATH() }
  end
  local allowEnemy = k < L.rowsTotal - 1 and (k > 1 or L.depth > 1)
  local row = {}
  local gap = (k > 1 and RNG.chance(s.rng, G.NARROW_CHANCE)) and RNG.int(s.rng, 1, G.COLS) or nil
  local cols = {}
  for c = 1, G.COLS do if c == gap then row[c] = NONE() else cols[#cols + 1] = c end end
  local function anyCol() return cols[RNG.int(s.rng, 1, #cols)] end
  -- сначала обязательные карты, потом остальные — без повторов
  if k == L.merchantRow then row[anyCol()] = { kind = "merchant" } end
  if k == L.rowsTotal - 1 then
    -- ряд подготовки к боссу: гарантированный щит или зелье
    local kind = RNG.chance(s.rng, 0.5) and "shield" or "potion"
    local free = {}
    for _, c in ipairs(cols) do if not row[c] then free[#free + 1] = c end end
    if #free > 0 then row[free[RNG.int(s.rng, 1, #free)]] = { kind = kind, v = depthValue(s, 3, 5, 2) } end
  end
  local avoid = {}
  for _, c in ipairs(cols) do if row[c] then avoid[sameKey(row[c])] = true end end
  for _, c in ipairs(cols) do
    if not row[c] then row[c] = genCard(s, allowEnemy, avoid); avoid[sameKey(row[c])] = true end
  end
  -- анти-софтлок: хотя бы одна не-вражеская клетка
  local enemies = 0
  for _, c in ipairs(cols) do if isEnemy(row[c]) then enemies = enemies + 1 end end
  if enemies == #cols then
    local c = anyCol()
    local av = {}
    for _, c2 in ipairs(cols) do if c2 ~= c then av[sameKey(row[c2])] = true end end
    row[c] = genCard(s, false, av)
  end
  for c = 1, G.COLS do row[c].lx = c; fitZone(row[c], c) end
  return row
end

-- Пустых клеток на поле нет: всё, что исчезло, сразу замещается новой картой.
-- path существует только в моменте (ход героя, выбор в сундуке) и за боссом.
function G.walkable(card) return card.kind ~= "path" and card.kind ~= "none" end

local function refillHoles(s)
  if s.over or s.pending then return end
  local L = s.level
  for r = 1, G.STORED_ROWS do
    local k = L.rowCursor - G.STORED_ROWS + r -- номер ряда уровня
    if k < L.rowsTotal then
      local allowEnemy = k < L.rowsTotal - 1 and (k > 1 or L.depth > 1)
      for c = 1, G.COLS do
        local cell = s.board[r][c]
        if cell.kind == "path" then
          -- убитый враг оставляет добычу; ударивший и исчезнувший — уступает место любой карте
          local avoid = {}
          for c2 = 1, G.COLS do if c2 ~= c and G.walkable(s.board[r][c2]) then avoid[sameKey(s.board[r][c2])] = true end end
          local nc = genCard(s, allowEnemy and not cell.drop, avoid)
          nc.lx = laneOf(s, r, c)
          fitZone(nc, c)
          s.board[r][c] = nc
          emit(s, { t = "spawn", row = r, col = c })
        end
      end
    end
  end
end
G.refillHoles = refillHoles

---------------------------------------------------------------- уровни
local function startLevel(s, idx)
  local d = G.depthOf(idx)
  -- тип этажа: по 2 глубины на тип из списка уровня; бесконечная — по кругу
  local L = G.levelDef(s)
  local nb = #L.biomes
  local bi = math.floor((d - 1) / 2)
  bi = L.cycle and (bi % nb + 1) or math.min(nb, bi + 1)
  local biome = Enemies.biomeIdx[L.biomes[bi]]
  local shrine = G.isShrine(s, idx)
  local bossDef
  if shrine then
    bossDef = nil
  elseif G.isFinal(s, idx) then
    for _, b in ipairs(Enemies.bosses) do if b.id == G.levelDef(s).final then bossDef = b end end
    bossDef = bossDef or Enemies.bosses[#Enemies.bosses]
  else
    -- боссы своего типа этажа; не повторяем, пока есть невиданные
    s.flags.bossesSeen = s.flags.bossesSeen or {}
    local own = {}
    for _, id in ipairs(Enemies.biomes[biome].bosses) do
      for _, b in ipairs(Enemies.bosses) do if b.id == id then own[#own + 1] = b end end
    end
    local pool = {}
    for _, b in ipairs(own) do if not s.flags.bossesSeen[b.id] then pool[#pool + 1] = b end end
    if #pool == 0 then
      -- свои этого этажа уже были: любой невиданный босс других этажей этой башни (кроме финального)
      local seenIds = {}
      for _, bid in ipairs(L.biomes) do
        for _, id in ipairs(Enemies.biomes[Enemies.biomeIdx[bid]].bosses) do
          if not seenIds[id] and id ~= L.final and not s.flags.bossesSeen[id] then
            seenIds[id] = true
            for _, b in ipairs(Enemies.bosses) do if b.id == id then pool[#pool + 1] = b end end
          end
        end
      end
    end
    if #pool == 0 then pool = own end
    bossDef = RNG.pick(s.rng, pool)
    s.flags.bossesSeen[bossDef.id] = true
  end
  local rows = shrine and 7 or math.min(10 + d, 18)
  s.level = {
    idx = idx, depth = d, biome = biome, shrine = shrine or nil,
    rowsTotal = rows, rowCursor = 0,
    merchantRow = shrine and -1 or math.floor(rows / 2),
    boss = bossDef and { id = bossDef.id, name = bossDef.name, v = G.bossValue(s, idx, d) + (bossDef.bonus or 0), trait = bossDef.trait } or nil,
  }
  s.flags.powerUsedThisLevel = false
  s.board = {}
  for r = 1, G.STORED_ROWS do s.board[r] = genRow(s) end
  emit(s, { t = "level", idx = idx, biome = G.floorName(s), boss = bossDef and bossDef.name, shrine = shrine or nil })
  fire(s, "onLevelStart", {})
end

-- тип этажа: название и фон (святилище — свой тип, враги — от биома)
function G.floorType(s)
  if s.level.shrine then return Seasons.season(s.season).shrine or Enemies.shrineBiome end
  return Enemies.biomes[s.level.biome]
end
function G.floorName(s) return G.floorType(s).name end

G.NOVICE_HP = 4
function G.new(opts)
  opts = opts or {}
  local heroId = opts.hero or "wanderer"
  local hd = Heroes.list[heroId]
  local s = {
    seed = opts.seed or 1,
    rng = RNG.new(opts.seed or 1),
    heroId = heroId,
    hero = {
      -- новичку (первые забеги) чуть больше здоровья
      hp = hd.hp + (opts.novice and G.NOVICE_HP or 0), maxHp = hd.hp + (opts.novice and G.NOVICE_HP or 0), armor = hd.armor, mana = 0, maxMana = hd.maxMana,
      gold = 0, trophies = 0, col = 2, x = 2,
      power = opts.power or hd.powers[1],
      st = { poison = 0, stealth = 0, blind = 0, powerless = 0, guard = 0, chill = 0 },
    },
    items = {}, flags = {}, turn = 0,
    stats = { kills = 0, steps = 0, bosses = 0, maxPoison = 0, maxGold = 0, maxCurses = 0, goldTotal = 0,
      powerUses = 0, nakedBoss = 0, chests = 0, potions = 0 },
    over = false, won = false, pending = nil,
    asc = opts.asc or Seasons.ascOf(opts.diff), locked = opts.locked,
    tower = opts.tower or Seasons.levelOfMode(opts.mode), ash = 0, bless = {},
  }
  s.diff = opts.diff or Seasons.diffOfAsc(s.asc)
  s.season = Seasons.seasonOf(s.tower)
  s.mode = Seasons.level(s.tower).floors and "tower" or "endless" -- для старого кода и сохранений
  -- постоянные улучшения (пепел): { vit, armor, mana, gold, potion, choice } -> уровень
  local up = opts.upg or {}
  s.hero.hp = s.hero.hp + (up.vit or 0); s.hero.maxHp = s.hero.maxHp + (up.vit or 0)
  s.hero.armor = s.hero.armor + (up.armor or 0)
  s.hero.mana = up.mana or 0
  s.hero.gold = 5 * (up.gold or 0)
  if (up.potion or 0) > 0 then s.bless.potionBonus = up.potion end
  s.flags.extraChoice = up.choice or 0
  s.flags.extraBless = up.scout or 0
  if G.asc(s, 3) then s.hero.hp = s.hero.hp - 2; s.hero.maxHp = s.hero.maxHp - 2 end
  s._ev = {}
  for _, id in ipairs(hd.items) do G.addItem(s, id) end
  if G.asc(s, 6) then G.addItem(s, "rusty_chain") end
  startLevel(s, opts.floor or 1) -- floor: отладка/скриншоты
  refillHoles(s)
  -- ритуал перед забегом (оплачен пеплом в мете)
  if opts.ritual then G.startRitual(s, opts.ritual) end
  s._ev = nil
  return s
end

---------------------------------------------------------------- выборы (сундуки и т.п.)
local function chestOptions(s, kind, exIn)
  local d = s.level.depth
  local opts = {}
  local function exc() local e = {}; for k in pairs(exIn or {}) do e[k] = true end; return e end
  if kind == "chest" then
    local pool = {
      { t = "potion", v = 3 + math.floor(d / 2) + 2 },
      { t = "mana", v = 2 + math.floor(d / 3) },
      { t = "heart", v = 1 },
      { t = "shield", v = 3 + math.floor(d / 2) + 2 },
      { t = "gold", v = 4 + d },
      { t = "item" },
    }
    RNG.shuffle(s.rng, pool)
    for i = 1, 3 do
      local o = pool[i]
      if o.t == "item" then o.id = G.rollItem(s, { }) ; if not o.id then o = { t = "gold", v = 4 + d } end end
      opts[i] = o
    end
  elseif kind == "merchant" then
    local ex = exc()
    for i = 1, 2 do
      local id = G.rollItem(s, { exclude = ex })
      if id then ex[id] = true; opts[#opts + 1] = { t = "item", id = id, price = itemPrice(s, id), cur = "gold" } end
    end
    opts[#opts + 1] = { t = "potion", v = 99, price = G.price(s, 6 + d), cur = "gold", label = "full" }
  elseif kind == "trophy_chest" then
    local ex = exc()
    for i = 1, 3 do
      local id = G.rollItem(s, { minRarity = "rare", exclude = ex })
      if id then
        ex[id] = true
        local base = ({ rare = 10, epic = 14, legendary = 18 })[Items.list[id].rarity] or 10
        -- Дырявый карман бьёт только по золоту; набор «Кости» удешевляет сундук трофеев
        local tp = G.price(s, base + RNG.int(s.rng, -2, 2)) - G.mod(s, "priceUp") - G.mod(s, "trophyDiscount")
        opts[#opts + 1] = { t = "item", id = id, price = math.max(1, tp), cur = "trophies" }
      end
    end
  elseif kind == "curse_chest" then
    local cursed = G.rollItem(s, { cursed = true })
    local rare = G.rollItem(s, { minRarity = "rare" })
    opts[1] = { t = "bundle", ids = { cursed, rare } }
    opts[2] = { t = "pay_hp", v = math.max(1, 5 - G.mod(s, "curseExitCheap")) }
  elseif kind == "shrine" then
    local pool = {}
    for _, id in ipairs(G.BLESS_ORDER) do pool[#pool + 1] = id end
    RNG.shuffle(s.rng, pool)
    -- перед новым типом этажа святилище всегда предлагает подготовку: здоровье или броню
    local prep = false
    for i = 1, 3 do if pool[i] == "vigor" or pool[i] == "temper" then prep = true end end
    if not prep then
      local want = RNG.chance(s.rng, 0.5) and "vigor" or "temper"
      for i = 4, #pool do if pool[i] == want then pool[i], pool[3] = pool[3], pool[i] end end
    end
    local nOpt = 3 + (s.flags.extraBless or 0)
    for i = 1, nOpt do
      local o = { t = "bless", id = pool[i] }
      if o.id == "relic" then
        o.item = G.rollItem(s, { minRarity = "rare" })
        if not o.item then o.id = pool[nOpt + 1] end
      end
      opts[i] = o
    end
  elseif kind == "boss_reward" then
    local ex = exc()
    for i = 1, 3 + (s.flags.extraChoice or 0) do
      local id = G.rollItem(s, { exclude = ex })
      if id then ex[id] = true; opts[#opts + 1] = { t = "item", id = id } end
    end
  elseif kind == "ritual_gift" then
    local ex = exc()
    for i = 1, 3 do
      -- один из трёх — не ниже редкого (цена — проклятие)
      local id = G.rollItem(s, { exclude = ex, minRarity = i == 3 and "rare" or nil })
      if id then ex[id] = true; opts[#opts + 1] = { t = "item", id = id } end
    end
  elseif kind == "ritual_omen" then
    local pool = {}
    for _, id in ipairs(Items.setOrder) do
      local ss = Items.sets[id].season
      if not ss or ss == (s.season or "dungeon") then pool[#pool + 1] = id end
    end
    RNG.shuffle(s.rng, pool)
    for i = 1, 3 do opts[i] = { t = "omen", set = pool[i] } end
  end
  return opts
end

---------------------------------------------------------------- замена вариантов
-- У Торговца варианты можно заменить за золото (цена растёт с каждой заменой).
-- Ритуал «Переброс» даёт бесплатные замены для любых наград с предметами.
G.OMEN_CHANCE = tonumber(os.getenv and os.getenv("CG_OMEN") or "") or 0.6
local REROLLABLE = { merchant = true, boss_reward = true, trophy_chest = true, chest = true, ritual_gift = true }

function G.rerollCost(s)
  local p = s.pending
  if not p then return nil end
  if (s.flags.freeRerolls or 0) > 0 and REROLLABLE[p.kind] then return 0 end
  if p.kind ~= "merchant" then return nil end
  return 2 + math.floor(s.level.depth / 2) + 2 * (p.rerolls or 0)
end

function G.canReroll(s)
  local c = G.rerollCost(s)
  return c ~= nil and s.hero.gold >= c
end

local function doReroll(s)
  local p = s.pending
  local cost = G.rerollCost(s)
  if not cost or s.hero.gold < cost then error("cannot reroll") end
  if cost == 0 then s.flags.freeRerolls = s.flags.freeRerolls - 1
  else
    s.hero.gold = s.hero.gold - cost
    emit(s, { t = "spend", cur = "gold", n = cost, src = "reroll" })
  end
  local seen = {}
  for _, o in ipairs(p.options) do if o.t == "item" then seen[o.id] = true end end
  p.options = chestOptions(s, p.kind, seen)
  p.rerolls = (p.rerolls or 0) + 1
  emit(s, { t = "reroll", kind = p.kind })
end

G.RITUAL_REROLLS = 3

-- Ритуалы — сделки: бонус за цену внутри забега (силу не добавляют, меняют то, как играется забег).
-- Числа подобраны по боту: каждый в пределах ±3 п.п. к доле побед. CG_PACT_* — для подбора.
local function pn(name, def) return tonumber(os.getenv and os.getenv("CG_PACT_" .. name) or "") or def end
G.PACT = {
  loot_rarity = pn("LOOT_RARITY", 1), loot_enemies = pn("LOOT_ENEMIES", 10),
  greed_enemy = pn("GREED_ENEMY", 1), greed_price = pn("GREED_PRICE", 7), greed_potion = pn("GREED_POTION", 1),
  glass_hp = pn("GLASS_HP", 6),
  omen_hp = pn("OMEN_HP", 2),
}
local function bless(s, k, v) s.bless[k] = (s.bless[k] or 0) + v end
local function loseMax(s, n)
  s.hero.maxHp = math.max(1, s.hero.maxHp - n); s.hero.hp = math.min(s.hero.hp, s.hero.maxHp)
end
function G.startRitual(s, id)
  s.ritual = id
  if id == "gift" then
    -- проклятый дар: предмет на выбор (один из трёх не ниже редкого), но с проклятием
    local curse = G.rollItem(s, { cursed = true })
    if curse then G.addItem(s, curse) end
    s.pending = { kind = "ritual_gift", options = chestOptions(s, "ritual_gift"), canSkip = false, after = "start" }
  elseif id == "omen" then
    loseMax(s, G.PACT.omen_hp)
    s.pending = { kind = "ritual_omen", options = chestOptions(s, "ritual_omen"), canSkip = false, after = "start" }
  elseif id == "reroll" then
    -- 3 бесплатные замены, но награда за босса — из двух вариантов вместо трёх
    s.flags.freeRerolls = G.RITUAL_REROLLS
    s.flags.extraChoice = (s.flags.extraChoice or 0) - 1
  elseif id == "loot" then
    bless(s, "rarityUp", G.PACT.loot_rarity)
    bless(s, "enemyWeight", G.PACT.loot_enemies)
  elseif id == "greed" then
    bless(s, "goldMult", 1)
    local mode = os.getenv and os.getenv("CG_GREED_MODE") or "price"
    if mode == "enemy" then bless(s, "enemyPlus", G.PACT.greed_enemy)
    elseif mode == "potion" then bless(s, "potionBonus", -G.PACT.greed_potion)
    else bless(s, "priceUp", G.PACT.greed_price) end
  elseif id == "glass" then
    bless(s, "powerCost", -1)
    s.hero.mana = s.hero.mana + 2
    loseMax(s, G.PACT.glass_hp)
  end
end

local function openChoice(s, kind, after)
  local options = chestOptions(s, kind)
  local canSkip = kind ~= "curse_chest" and kind ~= "shrine" and kind ~= "ritual_omen"
  s.pending = { kind = kind, options = options, canSkip = canSkip, after = after }
  emit(s, { t = "choice", kind = kind })
end
G.openChoice = openChoice

local function applyOption(s, o)
  if o.t == "potion" then G.heal(s, o.v - (G.asc(s, 5) and o.v < 99 and 1 or 0), "chest")
  elseif o.t == "mana" then G.addMana(s, o.v, "chest")
  elseif o.t == "heart" then G.addMaxHp(s, o.v)
  elseif o.t == "shield" then G.setArmor(s, o.v, "chest")
  elseif o.t == "gold" then G.addGold(s, o.v, "chest")
  elseif o.t == "item" then G.addItem(s, o.id)
  elseif o.t == "bundle" then for _, id in ipairs(o.ids) do if id then G.addItem(s, id) end end
  elseif o.t == "pay_hp" then G.loseHpSafe(s, o.v, "curse_chest")
  elseif o.t == "bless" then G.applyBless(s, o.id, o.item)
  elseif o.t == "omen" then s.flags.omenSet = o.set
  end
end

function G.canAfford(s, o)
  if not o.price then return true end
  -- Скупщик костей: нехватку золота у Торговца покрывают трофеи
  if o.cur == "gold" and G.mod(s, "trophyPay") > 0 then return s.hero.gold + s.hero.trophies >= o.price end
  if o.cur == "gold" then return s.hero.gold >= o.price end
  return s.hero.trophies >= o.price
end

---------------------------------------------------------------- ход
-- Сколько реально даст карта-припас с учётом предметов и состояний (то же, что в applyCard).
-- Число на карте и в описании берётся отсюда: щит 5 при «+3 к щитам» показывается как 8.
function G.pickValue(s, card)
  local k, v = card.kind, card.v
  if not v or not s or not s.hero then return v end
  if k == "potion" then
    local amt = v + G.mod(s, "potionBonus") - (G.asc(s, 5) and 1 or 0)
    if (s.hero.st.chill or 0) > 0 and amt > 1 then amt = math.ceil(amt / 2) end
    if amt > 0 then amt = amt + G.mod(s, "healBonus") end
    return math.max(0, amt)
  elseif k == "mana" then return v + G.mod(s, "manaBonus")
  elseif k == "heart" then return v + G.mod(s, "heartBonus")
  elseif k == "shield" then return v + G.mod(s, "shieldBonus")
  elseif k == "gold" then return math.max(0, v + G.mod(s, "goldBonus")) * (1 + G.mod(s, "goldMult"))
  elseif k == "toxin" then return v * (1 + G.mod(s, "toxinMult"))
  elseif k == "blade" then
    return v + G.mod(s, "bladeBonus") + G.mod(s, "bladePerCurse") * G.curseCount(s) + (G.mod(s, "bladePerPoison") > 0 and s.hero.st.poison or 0)
  end
  return v
end

local function applyCard(s, card, col)
  local h = s.hero
  local k = card.kind
  if k == "enemy" then
    local v = card.v
    emit(s, { t = "attack", col = col, v = v, id = card.id })
    local dmg = v
    local edef0 = Enemies.list[card.id]
    -- своё поведение монстра (сезонный пак): цена боя
    if edef0 and edef0.onStep then
      local d2 = edef0.onStep(s, card, col, G)
      if d2 then dmg = math.max(0, d2) end
    end
    -- Удар из тени: из Скрытности атака героя бесплатна
    -- …но удар раскрывает героя: Скрытность пропадает после атаки
    local revealed = false
    if G.mod(s, "shadowStrike") > 0 and h.st.stealth > 0 then dmg = 0; revealed = true end
    -- Крепость: если брони не меньше силы монстра, атака героя ничего не стоит
    if dmg <= 0 then
      emit(s, { t = "proc", item = "shadow_strike" })
    elseif G.mod(s, "fortress") > 0 and h.armor >= dmg then
      emit(s, { t = "proc", item = "fortress" })
    else
      G.damageHero(s, dmg, "step", { row = 1, col = col })
    end
    h.trophies = h.trophies + v
    s.stats.kills = s.stats.kills + 1
    emit(s, { t = "trophy", n = v })
    if G.KILL_MANA > 0 and G.mod(s, "noKillMana") <= 0 and not s.over then G.addMana(s, G.KILL_MANA, "kill") end
    if card.status then G.enemyStatus(s, card.status, v) end
    local edef = Enemies.list[card.id]
    if edef and edef.reward == "maxhp" and not s.over then G.addMaxHp(s, 1) end
    fire(s, "onKill", { card = card, col = col })
    if edef and edef.onKilled and not s.over then edef.onKilled(s, card, { by = "step", row = 1, col = col }, G) end
    if revealed then h.st.stealth = 0; emit(s, { t = "status", status = "stealth", n = 0, total = 0 }) end
  elseif k == "boss" then
    local naked = h.armor == 0
    emit(s, { t = "attack", col = col, v = card.v, id = card.id, boss = true })
    local bv = card.v
    if card.trait == "pierce" then
      -- каменная кожа: половина урона сквозь броню
      local half = math.floor(bv / 2)
      local savedArmor = h.armor
      h.armor = 0
      G.damageHero(s, half, "boss", { row = 1, col = col })
      h.armor = savedArmor
      if not s.over then G.damageHero(s, bv - half, "boss", { row = 1, col = col }) end
    else
      G.damageHero(s, bv, "boss", { row = 1, col = col })
    end
    if card.trait == "venom" and not s.over then G.addStatus(s, "poison", math.floor(card.v / 2)) end
    if card.trait == "chill" and not s.over then G.addStatus(s, "chill", 3) end
    if G.BOSS_TRAITS[card.trait] and G.BOSS_TRAITS[card.trait].onHit and not s.over then G.BOSS_TRAITS[card.trait].onHit(s, card, G) end
    if not s.over then
      h.trophies = h.trophies + card.v
      s.stats.bosses = s.stats.bosses + 1
      if naked then s.stats.nakedBoss = s.stats.nakedBoss + 1 end
      emit(s, { t = "bossdie", id = card.id })
      local ash = G.ashFor(s)
      s.ash = (s.ash or 0) + ash
      emit(s, { t = "ash", n = ash, total = s.ash })
      G.addMaxHp(s, 1 + G.mod(s, "heartBonus"))
      return "boss"
    end
  elseif k == "potion" then
    s.stats.potions = s.stats.potions + 1
    local amt = card.v + G.mod(s, "potionBonus") - (G.asc(s, 5) and 1 or 0)
    -- Холод: зелья лечат вдвое слабее
    if (h.st.chill or 0) > 0 and amt > 1 then amt = math.ceil(amt / 2); emit(s, { t = "proc", item = "chill" }) end
    local over = h.hp + amt + (amt > 0 and G.mod(s, "healBonus") or 0) - h.maxHp
    G.heal(s, amt, "potion")
    -- Философский камень: лечение сверх максимума становится маной
    if over > 0 and G.mod(s, "alchemy") > 0 then G.addMana(s, over, "alchemy") end
  elseif k == "mana" then
    local amt = card.v + G.mod(s, "manaBonus")
    local over = h.mana + amt - h.maxMana
    G.addMana(s, amt, "mana")
    -- Философский камень: мана сверх максимума становится здоровьем
    if over > 0 and G.mod(s, "alchemy") > 0 then G.heal(s, over, "alchemy") end
  elseif k == "heart" then G.addMaxHp(s, card.v + G.mod(s, "heartBonus"))
  elseif k == "shield" then G.setArmor(s, card.v + G.mod(s, "shieldBonus"), "shield")
  elseif k == "gold" then G.addGold(s, math.max(0, card.v + G.mod(s, "goldBonus")) * (1 + G.mod(s, "goldMult")), "gold")
  elseif k == "trace" and traceHarmful(G.TRACES[card.id]) and G.mod(s, "traceGold") > 0 then
    -- Плащ следопыта: вредные следы (капкан, пламя, туман, печать) дают золото вместо эффекта
    G.addGold(s, 3 * G.mod(s, "traceGold"), "trace")
  elseif k == "toxin" then G.addStatus(s, "poison", card.v * (1 + G.mod(s, "toxinMult")))
  elseif k == "trace" then
    local def = G.TRACES[card.id]
    if def.fx == "dmg" and G.mod(s, "trapTrophy") > 0 then
      -- Старая карта: ловушки не ранят, а дают трофей
      G.addTrophies(s, G.mod(s, "trapTrophy"), "old_map")
    elseif def.fx == "dmg" then G.damageHero(s, card.v, "trap", nil)
    elseif def.fx == "poison" then G.addStatus(s, "poison", card.v * (1 + G.mod(s, "toxinMult")))
    elseif def.fx == "trophy" then h.trophies = h.trophies + card.v; emit(s, { t = "trophy", n = card.v })
    elseif def.apply then
      local r = def.apply(s, card, G)
      if r then return r end
    elseif def.fx == "slide" then return "slide"
    elseif def.fx then G.addStatus(s, def.fx, card.v) end
  elseif k == "gift" then
    -- Подарок: что внутри, видно только на шаге; иногда — мимик
    local inner = G.openGift(s)
    emit(s, { t = "gift", col = col, kind = inner.kind, id = inner.id })
    fire(s, "onGift", { card = inner, col = col })
    if inner.kind == "enemy" then s.stats.mimics = (s.stats.mimics or 0) + 1 end
    return applyCard(s, inner, col)
  elseif k == "blade" then
    s.board[1][col] = PATH() -- сам клинок не бьёт по своей клетке
    local dmg = card.v + G.mod(s, "bladeBonus") + G.mod(s, "bladePerCurse") * G.curseCount(s) + (G.mod(s, "bladePerPoison") > 0 and s.hero.st.poison or 0)
    for _ = 1, 1 + math.min(2, G.mod(s, "bladeRepeat")) do G.damageVisibleEnemies(s, dmg, "blade") end
  elseif k == "item" then G.addItem(s, card.id)
  elseif G.CARD_KINDS[k] then
    -- свой вид карты (сезонный пак)
    local r = G.CARD_KINDS[k].apply(s, card, col, G)
    fire(s, "onPickCard", { kind = k, col = col, card = card })
    if r then return r end
    return
  elseif k == "shrine" then
    return "shrine"
  elseif k == "chest" or k == "merchant" or k == "trophy_chest" or k == "curse_chest" then
    if k ~= "merchant" then s.stats.chests = s.stats.chests + 1 end
    return "choice:" .. k
  end
  if k ~= "path" then fire(s, "onPickCard", { kind = k, col = col, card = card }) end
end

-- «перед героем» — карта не дальше полуколонки; веер — не дальше колонки
local function attackCovers(s, card, r, c, hx)
  local zone = card.zone
  if zone == "passive" then return false end
  if G.mod(s, "globalFan") > 0 then zone = "fan" end
  -- бьют только из ряда прямо перед героем (через карту/пропуск не достают)
  if r ~= 1 then return false end
  local cells = G.ZONES[zone]
  if not cells then return false end
  local dx = hx - laneOf(s, r, c)
  local k = dx < -0.5 and -1 or (dx > 0.5 and 1 or 0)
  if math.abs(dx) > 1.5 then return false end
  return cells[k] == true
end

local function enemyPhase(s)
  local h = s.hero
  if h.st.guard > 0 then G.addArmor(s, 1, "guard") end
  for r = 1, 1 do
    for c = 1, G.COLS do
      if s.over then return end
      local card = s.board[r][c]
      if isEnemy(card) and attackCovers(s, card, r, c, heroLane(s)) then
        if h.st.stealth > 0 then
          emit(s, { t = "eblocked", row = r, col = c, why = "stealth" })
        else
          local ctx = fire(s, "beforeEnemyAttack", { card = card, row = r, col = c })
          -- Плащ сумерек: без брони удар вдвое слабее
          local hitV = card.v
          if G.mod(s, "duskCloak") > 0 and h.armor == 0 and hitV > 1 then hitV = math.max(1, hitV - 2) end
          if card.v <= 0 then
            s.board[r][c] = { kind = "path", drop = true }
            emit(s, { t = "edie", row = r, col = c, src = "item" })
          else
            emit(s, { t = "eattack", row = r, col = c, v = card.v, id = card.id })
            local edef = Enemies.list[card.id] or {}
            if edef.twice and G.mod(s, "toyCalm") <= 0 then
              -- заводная игрушка: два удара вполсилы, броня гасит каждый
              local half = math.max(1, math.ceil(hitV / 2))
              G.damageHero(s, half, "enemy", { row = r, col = c })
              if not s.over then G.damageHero(s, half, "enemy", { row = r, col = c }) end
            elseif edef.steal and h.gold >= hitV then
              -- воровка: забирает золото вместо удара
              local take = math.min(h.gold, 2 * hitV)
              h.gold = h.gold - take
              emit(s, { t = "spend", cur = "gold", n = take, src = "thief" })
            else
              G.damageHero(s, hitV, "enemy", { row = r, col = c })
            end
            if edef.burn and h.mana > 0 and not s.over then G.addMana(s, -math.min(h.mana, edef.burn), "burn") end
            if card.status and not s.over then G.enemyStatus(s, card.status, card.v) end
            if edef.onAttack and not s.over then edef.onAttack(s, card, r, c, G) end
            if s.board[r][c] ~= card then
              -- поведение монстра уже заменило его карту
            else
              s.board[r][c] = G.traceFor(s, card)
            end
            emit(s, { t = "trace", row = r, col = c })
          end
        end
      end
    end
  end
  -- механики босса, пока он виден
  local vr = G.visibleRows(s)
  for r = 1, vr do
    local b = s.board[r][1]
    if b.kind == "boss" and not s.over and b.v > 0 then
      local tr = b.trait
      -- на первых двух этажах растущий босс растёт вдвое медленнее (вход в игру мягкий)
      if tr == "grow" and b.v < 30 and (s.level.depth > 2 or s.turn % 2 == 0) then
        b.v = b.v + 1
        emit(s, { t = "ebuff", row = r, col = 2, n = 1, boss = true })
      elseif tr == "summon" and r >= 2 then
        local cells = {}
        for rr = 1, r - 1 do
          for c = 1, G.COLS do
            local cd = s.board[rr][c]
            if cd.kind ~= "enemy" and cd.kind ~= "boss" and cd.kind ~= "none" then cells[#cells + 1] = { rr, c } end
          end
        end
        if #cells > 0 then
          local cell = RNG.pick(s.rng, cells)
          local bd
          for _, x in ipairs(Enemies.bosses) do if x.id == b.id then bd = x end end
          local mid = (bd and bd.minion) or "rat"
          local md = Enemies.list[mid]
          s.board[cell[1]][cell[2]] = { kind = "enemy", id = mid, v = 1 + math.floor(s.level.depth / 2), zone = md.zone == "passive" and "front" or md.zone, status = md.status, lx = laneOf(s, cell[1], cell[2]) }
          emit(s, { t = "spawn", row = cell[1], col = cell[2] })
        end
      elseif tr == "melt" and h.armor > 0 then
        h.armor = h.armor - 1
        emit(s, { t = "armor", n = -1, total = h.armor, src = "boss" })
      elseif G.BOSS_TRAITS[tr] and G.BOSS_TRAITS[tr].turn then
        G.BOSS_TRAITS[tr].turn(s, b, r, G)
      end
      break
    end
  end
  -- растущие монстры: каждые 2 хода сила +1, не больше +4 к исходной
  if s.turn % 2 == 0 then
    G.forVisibleEnemies(s, function(card, r, c)
      local d = Enemies.list[card.id]
      if d and d.grow then
        card.base = card.base or card.v
        if card.v < card.base + 4 then
          card.v = card.v + 1
          emit(s, { t = "ebuff", row = r, col = c, n = 1 })
        end
      end
    end)
  end
  -- свои поведения монстров (сезонные паки), пока монстр виден
  if not s.over then
    local acting = {}
    G.forVisibleEnemies(s, function(card, r, c)
      local d = Enemies.list[card.id]
      if d and d.onTurn then acting[#acting + 1] = { card, r, c, d } end
    end)
    for _, a in ipairs(acting) do
      if s.over then break end
      if s.board[a[2]][a[3]] == a[1] then a[4].onTurn(s, a[1], a[2], a[3], G) end
    end
  end
  -- тотемы: соседние монстры (вплотную, включая диагонали) +1 за ход, не больше +3 к исходной силе
  local totems = {}
  G.forVisibleEnemies(s, function(card, r, c) if card.id == "totem" then totems[#totems + 1] = { r, c } end end)
  for _, tt in ipairs(totems) do
    G.forVisibleEnemies(s, function(card, r, c)
      if card.id ~= "totem" and math.abs(r - tt[1]) <= 1 and math.abs(c - tt[2]) <= 1 then
        card.base = card.base or card.v
        if card.v < card.base + 3 then
          card.v = card.v + 1
          emit(s, { t = "ebuff", row = r, col = c, n = 1 })
        end
      end
    end)
  end
end

local function statusTick(s)
  local h, st = s.hero, s.hero.st
  if st.poison > 0 then
    if G.mod(s, "snakeHeart") > 0 and s.turn % 2 == 0 then
      -- Змеиное сердце: яд наносит урон только через ход
    elseif h.hp > 1 then
      h.hp = h.hp - 1
      s.tookDamage = true
      emit(s, { t = "hurt", n = 1, armor = 0, src = "poison" })
    end
    st.poison = math.max(0, st.poison - 1 - G.mod(s, "poisonDecay"))
  end
  local names = { "stealth", "blind", "powerless", "guard", "chill" }
  for k, d in pairs(G.STATUSES) do if not d.noDecay then names[#names + 1] = k end end
  for _, name in ipairs(names) do
    if (st[name] or 0) > 0 then
      local extra = (name == "blind" and G.mod(s, "blindDecay")) or (name == "powerless" and G.mod(s, "powerlessDecay")) or 0
      st[name] = math.max(0, st[name] - 1 - extra)
    end
  end
end

local function finishTurn(s)
  -- скролл
  table.remove(s.board, 1)
  s.board[G.STORED_ROWS] = genRow(s)
  emit(s, { t = "scroll" })
  enemyPhase(s)
  if not s.over then
    statusTick(s)
    fire(s, "onTurnEnd", {})
  end
  s.turn = s.turn + 1
end

local function nextLevel(s)
  if G.isFinal(s, s.level.idx) then
    s.over, s.won = true, true
    emit(s, { t = "win" })
    return
  end
  startLevel(s, s.level.idx + 1)
end

function G.powerCost(s)
  local p = Heroes.powers[s.hero.power]
  local cost = p.cost + G.mod(s, "powerCost") + G.mod(s, "powerCostPerCurse") * G.curseCount(s)
  if G.mod(s, "freeFirstPower") > 0 and not s.flags.powerUsedThisLevel then cost = cost - 2 end
  return math.max(0, cost)
end

function G.canUsePower(s)
  if s.over or s.pending then return false end
  if s.hero.st.powerless > 0 then return false end
  local cost = G.powerCost(s)
  if s.hero.mana >= cost then return true end
  -- Жадность: недостающая мана оплачивается золотом, 3 за единицу
  if G.mod(s, "goldMana") > 0 and s.hero.gold >= 3 * (cost - s.hero.mana) then return true end
  -- Кровавая печать: недостающая мана оплачивается здоровьем, 2 за единицу
  return G.mod(s, "bloodMana") > 0 and s.hero.hp > 2 * (cost - s.hero.mana)
end

function G.legal(s)
  local acts = {}
  if s.over then return acts end
  if s.pending then
    for i, o in ipairs(s.pending.options) do
      if G.canAfford(s, o) then acts[#acts + 1] = { type = "choose", idx = i } end
    end
    if s.pending.canSkip then acts[#acts + 1] = { type = "choose", idx = 0 } end
    return acts
  end
  for c = 1, G.COLS do
    if G.canMove(s, c) then acts[#acts + 1] = { type = "move", col = c } end
  end
  if G.canUsePower(s) then acts[#acts + 1] = { type = "power" } end
  return acts
end

-- куда можно шагнуть: вперёд или по диагонали, кроме пустых клеток
function G.canMove(s, c)
  local card = s.board[1][c]
  if not card or not G.walkable(card) then return false end
  return math.abs(c - heroLane(s)) <= 1
end

local function doMove(s, col)
  local h = s.hero
  if not G.canMove(s, col) then error("illegal move") end
  s.tookDamage = false
  local card = s.board[1][col]
  local lane = laneOf(s, 1, col)
  emit(s, { t = "move", from = h.col, col = col, x = lane, kind = card.kind })
  s.stats.steps = s.stats.steps + 1
  local res = applyCard(s, card, col)
  h.col = col
  local wide = card.kind == "boss" or card.kind == "shrine"
  h.x = wide and col or lane
  if wide then
    for c = 1, G.COLS do s.board[1][c] = PATH() end
  elseif s.board[1][col] == card then
    s.board[1][col] = PATH()
  end
  if s.over then return end
  if res == "boss" then
    -- финальный босс: забег выигран, награда за него ни к чему — сразу экран победы
    if G.isFinal(s, s.level.idx) then nextLevel(s); return end
    openChoice(s, "boss_reward", "level")
    return
  elseif res == "shrine" then
    openChoice(s, "shrine", "level")
    return
  elseif res and res:sub(1, 7) == "choice:" then
    openChoice(s, res:sub(8), "turn")
    return
  end
  finishTurn(s)
  -- Наледь: герой скользит ещё на ряд вперёд (прямо), если там есть куда
  if res == "slide" and not s.over and not s.pending and (s._slide or 0) < 3 then
    for c = 1, G.COLS do
      if math.abs(laneOf(s, 1, c) - h.x) < 0.5 and G.canMove(s, c) then
        s._slide = (s._slide or 0) + 1
        emit(s, { t = "slide", col = c })
        fire(s, "onSlide", { col = c })
        refillHoles(s)
        if not s.over and G.canMove(s, c) then doMove(s, c) end
        s._slide = nil
        return
      end
    end
  end
end

-- что внутри Подарка: чаще всего польза, иногда мимик (набор «Зима» и Мешок подарков защищают)
G.GIFT_MIMIC = 0.25
function G.openGift(s)
  local d = s.level.depth
  if G.mod(s, "giftSafe") <= 0 and RNG.chance(s.rng, G.GIFT_MIMIC) then
    local v = RNG.int(s.rng, 1, G.ENEMY_RAND) + math.floor(d * G.ENEMY_SCALE) + 2
    return { kind = "enemy", id = "ny_mimic", v = eased(s, v), zone = "passive" }
  end
  local r = RNG.int(s.rng, 1, 100)
  local plus = G.mod(s, "giftPlus")
  if r <= 30 then return { kind = "gold", v = depthValue(s, 3, 6, 2) + plus * 2 }
  elseif r <= 55 then return { kind = "potion", v = depthValue(s, 3, 5, 2) + plus }
  elseif r <= 75 then return { kind = "shield", v = depthValue(s, 3, 5, 2) + plus }
  elseif r <= 88 then return { kind = "mana", v = 2 + math.floor(d / 3) + plus }
  else
    local id = G.rollItem(s)
    if id then return { kind = "item", id = id } end
    return { kind = "gold", v = depthValue(s, 4, 7, 2) }
  end
end

local function doChoose(s, idx)
  local p = s.pending
  if not p then error("no pending choice") end
  if idx == 0 then
    if not p.canSkip then error("cannot skip") end
    emit(s, { t = "chosen", idx = 0 })
  else
    local o = p.options[idx]
    if not o or not G.canAfford(s, o) then error("bad option") end
    if o.price then
      if o.cur == "gold" and s.hero.gold < o.price then
        local lack = o.price - s.hero.gold
        s.hero.gold = 0
        s.hero.trophies = s.hero.trophies - lack
        emit(s, { t = "spend", cur = "trophies", n = lack })
        o = setmetatable({ price = o.price - lack }, { __index = o })
      end
      if o.cur == "gold" then s.hero.gold = s.hero.gold - o.price
      else s.hero.trophies = s.hero.trophies - o.price end
      emit(s, { t = "spend", cur = o.cur, n = o.price })
    end
    emit(s, { t = "chosen", idx = idx })
    applyOption(s, o)
  end
  s.pending = nil
  if s.over then return end
  if p.after == "level" then nextLevel(s) elseif p.after == "start" then return else finishTurn(s) end
end

local function doPower(s)
  if not G.canUsePower(s) then error("power not available") end
  local cost = G.powerCost(s)
  local p = Heroes.powers[s.hero.power]
  if s.hero.mana >= cost then s.hero.mana = s.hero.mana - cost
  else
    local lack = cost - s.hero.mana
    s.hero.mana = 0
    if G.mod(s, "goldMana") > 0 and s.hero.gold >= 3 * lack then
      s.hero.gold = s.hero.gold - 3 * lack
      emit(s, { t = "spend", cur = "gold", n = 3 * lack, src = "greed" })
    else
      G.loseHpSafe(s, 2 * lack, "blood_seal")
    end
  end
  s.stats.powerUses = s.stats.powerUses + 1
  emit(s, { t = "power", id = s.hero.power, cost = cost })
  s.flags.leech = 0
  for _ = 1, 1 + math.min(2, G.mod(s, "powerRepeat")) do
    if s.over then break end
    p.apply(s, G)
  end
  s.flags.powerUsedThisLevel = true
  fire(s, "onPowerUse", {})
end

function G.act(s, a)
  s._ev = {}
  if s.over then s._ev = nil return {} end
  if a.type == "move" then doMove(s, a.col)
  elseif a.type == "choose" then doChoose(s, a.idx)
  elseif a.type == "power" then doPower(s)
  elseif a.type == "reroll" then doReroll(s)
  else error("unknown action " .. tostring(a.type)) end
  refillHoles(s)
  local ev = s._ev
  s._ev = nil
  return ev
end

function G.clone(s)
  return U.deepcopy(s)
end

-- Превью хода для UI: сколько HP/брони потеряешь. Выборы пропускаются.
function G.preview(s, a)
  local c = G.clone(s)
  local ok = pcall(G.act, c, a)
  if not ok then return nil end
  local guard = 0
  while c.pending and not c.over and guard < 4 do
    guard = guard + 1
    G.act(c, { type = "choose", idx = c.pending.canSkip and 0 or #c.pending.options })
  end
  return {
    hp = c.hero.hp - s.hero.hp, armor = c.hero.armor - s.hero.armor,
    dead = c.over and not c.won,
  }
end

function G.score(s)
  local sc = 100 * (s.level.idx - 1) + s.hero.gold + 2 * s.hero.trophies + 5 * math.max(0, s.hero.hp)
  if s.won then sc = sc + 300 end
  return math.floor(sc * (1 + 0.1 * (s.asc or 0)))
end

return G
