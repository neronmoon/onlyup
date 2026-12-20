-- Вид забега: спрайты карт, проигрыватель событий (корутина), HUD, модалка выбора.
local G = require("core.game")
local A = require("client.assets")
local T = require("client.tween")
local FX = require("client.fx")
local D = require("client.draw")

local V = {}
local SND = require("client.sfx")
local PL = require("client.platform")
local SN = require("client.snow")
local BK = require("client.barks")
V.SN = SN
local lg = love.graphics

V.BASEY, V.RS = 765, 200
local CW, CH = D.CW, D.CH

function V.laneX(l) return A.W / 2 + (l - 2) * (CW + D.GAP) end
V.colX = V.laneX
function V.heroX() return V.laneX(G.heroLane(V.s)) end
function V.rowY(r) return V.BASEY - r * V.RS end

local statusNames = { poison = "Яд", stealth = "Скрытность", blind = "Слепота", powerless = "Бессилие", guard = "Защита", chill = "Холод" }
local statusColors = { poison = { 0.45, 1, 0.3 }, stealth = { 0.6, 0.7, 1 }, blind = { 0.65, 0.5, 0.95 }, powerless = { 1, 0.55, 0.2 }, guard = { 0.8, 0.85, 0.9 }, chill = { 0.6, 0.85, 1 } }
V.statusNames = statusNames
for k, d in pairs(G.STATUSES) do statusNames[k] = d.name; statusColors[k] = d.color or { 0.8, 0.7, 1 } end

---------------------------------------------------------------- состояние вида
function V.start(s)
  V.s = s
  D.state = s   -- числа на картах-припасах считаются с бонусами этого забега
  D.season = s.season
  local sd = G.Seasons.season(s.season)
  V.snow = (sd.snow or sd.fx ~= nil) and V.snowOn ~= false
  SN.style = sd.fx or "snow"
  SN.on = V.snow
  if V.snow then SN.reset() end
  V.sprites = {}
  V.queue = {}
  V.co = nil
  V.waitT = 0
  V.speed = 1
  V.hover = nil
  V.selected = nil
  V.previewCache = {}
  V.invGlow, V.invPop = {}, {}
  V.banner = nil
  V.lag = nil
  V.modalA = 0
  V.s = s
  V.hero = { x = V.heroX(), y = V.rowY(0), sx = 1, sy = 1, rot = 0, flash = 0 }
  V.disp = {}
  V.syncDisp()
  V.vgrid = V.gridOf(s)
  for r = 1, G.STORED_ROWS do
    for c = 1, G.COLS do
      local card = s.board[r][c]
      if not V.sprites[card] then
        local sp = V.newSprite(card, r, c, 0)
        local y = sp.y
        sp.y = y - 500; sp.rot = (love.math.random() - 0.5) * 0.6
        T.to(sp, 0.4, { y = y, a = 1, rot = 0 }, "outBack", 0.35 + 0.05 * ((G.STORED_ROWS - r) * 3 + c))
      end
    end
  end
  V.hero.y = V.rowY(0) + 300
  T.to(V.hero, 0.45, { y = V.rowY(0) }, "outBack", 0.2)
  V.showBanner(s.level.idx, G.floorName(s), s.level.boss and s.level.boss.name, s.level.shrine)
  BK.clear(); V.barkSeen = setmetatable({}, { __mode = "k" })
  T.to({ k = 0 }, 0.01, { k = 1 }, "linear", 0.9, function() V.barkSee() end)
  SND.music(s.level.biome)
end

function V.syncDisp()
  local h = V.s.hero
  local d = V.disp
  d.hp, d.maxHp, d.armor, d.mana, d.maxMana, d.gold, d.trophies = h.hp, h.maxHp, h.armor, h.mana, h.maxMana, h.gold, h.trophies
  d.ash = V.s.ash or 0
  d.st = {}
  for k, v in pairs(h.st) do d.st[k] = v end
end

function V.gridOf(s)
  local g = {}
  for r = 1, G.STORED_ROWS do
    g[r] = {}
    for c = 1, G.COLS do g[r][c] = s.board[r][c] end
  end
  return g
end

function V.slotPos(card, r, c)
  if card.kind == "boss" or card.kind == "shrine" then return A.W / 2, V.rowY(r) end
  return V.laneX(card.lx or c), V.rowY(r)
end

function V.newSprite(card, r, c, alpha)
  local x, y = V.slotPos(card, r, c)
  local sp = { card = card, x = x, y = y, sx = 1, sy = 1, rot = 0, a = alpha or 1, flash = 0, shownV = card.v, r = r, c = c }
  V.sprites[card] = sp
  return sp
end

local function spriteAt(r, c)
  local row = V.vgrid[r]
  local card = row and row[c]
  return card and V.sprites[card], card
end

local function killSprite(sp, how)
  if not sp then return end
  V.sprites[sp.card] = nil
  sp.dying = true
  V.dying = V.dying or {}
  V.dying[#V.dying + 1] = sp
  local function done(o) o.dead = true end
  if how == "shatter" then
    local col = A.colors[sp.card.kind] or A.colors.enemy
    FX.burst("hit", sp.x, sp.y, 26, 40, { col[1] * 1.5, col[2] * 1.5, col[3] * 1.5 })
    FX.burst("dust", sp.x, sp.y, 10, 40)
    T.to(sp, 0.18, { sx = 1.25, sy = 1.25, a = 0 }, "outQuad", 0, done)
  elseif how == "pickup" then
    T.to(sp, 0.2, { sx = 1.3, sy = 1.3, a = 0, y = sp.y - 20 }, "outQuad", 0, done)
  elseif how == "fall" then
    T.to(sp, 0.35, { y = sp.y + 260, a = 0, rot = (love.math.random() - 0.5) * 0.8 }, "inQuad", love.math.random() * 0.1, done)
  else
    T.to(sp, 0.15, { a = 0, sx = 0.8, sy = 0.8 }, "inQuad", 0, done)
  end
end

---------------------------------------------------------------- проигрыватель
local function wait(t) V.waitT = t; coroutine.yield() end

function V.showBanner(idx, biome, boss, shrine)
  V.banner = { a = 0, y = 380, sub = biome .. " — этаж " .. idx }
  T.to(V.banner, 0.25, { a = 1, y = 360 }, "outCubic")
  T.to(V.banner, 0.4, { a = 0 }, "inQuad", os.getenv("CG_BANNER_HOLD") and 99 or 1.3, function() V.banner = nil end)
end

-- выкрики: босс, впервые показавшийся, кричит всегда; обычный монстр — иногда
V.BK = BK
function V.barkSee()
  V.barkSeen = V.barkSeen or setmetatable({}, { __mode = "k" })
  local vr = G.visibleRows(V.s)
  local fresh = {}
  for r = 1, math.min(vr, G.STORED_ROWS) do
    for c = 1, G.COLS do
      local card = V.vgrid[r] and V.vgrid[r][c]
      if card and not V.barkSeen[card] and (card.kind == "enemy" or card.kind == "boss") then
        V.barkSeen[card] = true
        local sp = V.sprites[card]
        if sp and card.kind == "boss" then BK.try(card, "intro", sp, true); return end
        if sp then fresh[#fresh + 1] = sp end
      end
    end
  end
  if #fresh > 0 then local sp = fresh[love.math.random(#fresh)]; BK.try(sp.card, "see", sp) end
end

local H = {}
local hurtNow -- объявлена ниже (после hurtFx)

function H.move(e)
  PL.haptic("select")
  local tx, ty = V.laneX(e.x or e.col), V.rowY(1)
  local hero = V.hero
  SND.play("step", 0.6)
  if e.kind == "enemy" or e.kind == "boss" then
    T.to(hero, 0.12, { x = tx, y = ty + 70, sy = 0.92 }, "outQuad")
    wait(0.12)
  else
    T.to(hero, 0.16, { x = tx, y = ty, sy = 1 }, "outQuad")
    T.to(hero, 0.08, { sx = 1.08, sy = 0.92 }, "outQuad", 0.16)
    T.to(hero, 0.12, { sx = 1, sy = 1 }, "outBack", 0.24)
    local sp = spriteAt(1, e.col)
    if sp and e.kind ~= "path" then
      wait(0.12)
      local burst = ({ gold = "gold", potion = "heal", heart = "heal", mana = "mana", shield = "armor", toxin = "poison", blade = "magic", item = "magic" })[e.kind]
      if burst then FX.burst(burst, sp.x, sp.y, 24, 30) end
      killSprite(sp, "pickup")
      V.vgrid[1][e.col] = nil
      wait(0.06)
    else
      wait(0.16)
    end
  end
end

function H.attack(e)
  PL.haptic("medium")
  local sp = spriteAt(1, e.col)
  local hero = V.hero
  T.to(hero, 0.07, { y = V.rowY(1) + 30 }, "inQuad")
  wait(0.07)
  if sp then sp.flash = 1; T.to(sp, 0.2, { flash = 0 }) end
  if sp then
    if e.boss then BK.try(sp.card, "hurt", sp) end
  end
  SND.play(e.boss and "bosshit" or "hit", 1)
  hurtNow()
  FX.doShake(e.boss and 16 or 9)
  FX.doHitstop(e.boss and 0.12 or 0.07)
  FX.burst("hit", hero.x, hero.y - 60, 30)
  wait(0.1)
  if sp and not e.boss then SND.play("shatter", 0.6); killSprite(sp, "shatter"); V.vgrid[1][e.col] = nil end
  T.to(hero, 0.12, { y = V.rowY(1), sy = 1 }, "outQuad")
  wait(0.08)
end

-- визуал потери HP без паузы (вызывается и в момент удара)
local floatAt -- всплывающее число у счётчика (ниже, после раскладки HUD)
-- значок статуса (кружок цвета статуса с картинкой) для всплывающих чисел; cross — статус снят
local function stIcon(k, cross)
  return function(x, y, a)
    local c = D.ST_COL[k] or { 0.5, 0.5, 0.5 }
    lg.setColor(c[1], c[2], c[3], a)
    lg.circle("fill", x, y, 11)
    D.statusIcon(k, x, y, 7, a)
    if cross then
      lg.setLineWidth(2.5); lg.setColor(1, 0.35, 0.3, a)
      lg.line(x - 10, y + 10, x + 10, y - 10)
    end
  end
end
local function iconFloat(f, fn, w) if f then f.icon, f.iconW = fn, w or 22 end; return f end
local function spriteIcon(name, size)
  return function(x, y, a) D.icon(name, x, y, size or 22, nil, a) end
end
local function hurtFx(e)
  PL.haptic((e.src == "poison" or e.kind == "poison") and "light" or "heavy")
  local d = V.disp
  d.armor = math.max(0, d.armor - (e.armor or 0))
  -- «хвост» полосы HP: светлый кусок держится и тает
  if e.n > 0 then
    V.lag = V.lag or { hp = d.hp }
    if V.lag.hp < d.hp then V.lag.hp = d.hp end
    T.cancel(V.lag)
    T.to(V.lag, 0.35, { hp = d.hp - e.n }, "inQuad", 0.3)
  end
  d.hp = d.hp - e.n
  local hero = V.hero
  if e.src == "poison" then
    SND.play("poison", 0.5, 0.8)
    floatAt("hp", "-" .. e.n, { 0.5, 1, 0.3 }, "num14")
    FX.burst("poison", hero.x, hero.y, 10, 30)
    return "poison"
  end
  if e.armor and e.armor > 0 then floatAt("armor", "-" .. e.armor, { 0.75, 0.8, 0.9 }, "num20"); FX.burst("armor", hero.x, hero.y, 16, 30) end
  if e.n > 0 then
    SND.play("hurt", 0.9)
    floatAt("hp", "-" .. e.n, { 1, 0.3, 0.3 }, "num28", true)
    FX.hurtVignette(math.min(1, 0.3 + e.n / 8))
    hero.flash = 1; T.to(hero, 0.3, { flash = 0 })
  end
end

function H.hurt(e)
  if hurtFx(e) == "poison" then wait(0.08) else wait(0.1) end
end

-- урон от удара показываем ровно в момент контакта: проигрываем ближайшие hurt
-- этой атаки сразу и помечаем их сыгранными
local stopAt = { move = true, attack = true, eattack = true, scroll = true, level = true, power = true, choice = true }
function hurtNow()
  local evs = V.events
  for i = V.evIndex + 1, #evs do
    local ev = evs[i]
    if stopAt[ev.t] then break end
    if ev.t == "hurt" and not ev.done then ev.done = true; hurtFx(ev) end
  end
end

function H.trophy(e)
  V.disp.trophies = V.disp.trophies + e.n
  floatAt("trophies", "+" .. e.n, { 0.95, 0.9, 0.75 }, "num20")
end

function H.heal(e)
  SND.play("heal", 0.8)
  V.disp.hp = math.min(V.disp.maxHp, V.disp.hp + e.n)
  floatAt("hp", "+" .. e.n, { 0.4, 1, 0.5 }, "num20")
  FX.burst("heal", V.hero.x, V.hero.y, 18, 40)
  wait(0.08)
end

function H.maxhp(e)
  SND.play("heal", 0.9, 1.25)
  V.disp.maxHp = V.disp.maxHp + e.n
  V.disp.hp = V.disp.hp + e.n
  iconFloat(floatAt("hp", (e.n >= 0 and "+" or "") .. e.n, { 1, 0.5, 0.6 }, "num20"), spriteIcon("ui_heart_full"))
  FX.burst("heal", V.hero.x, V.hero.y, 24, 40)
  wait(0.1)
end

function H.armor(e)
  if (e.n or 0) > 0 then SND.play("armor", 0.8) end
  V.disp.armor = e.total
  if e.n ~= 0 then
    floatAt("armor", (e.n > 0 and "+" or "") .. e.n, { 0.8, 0.85, 0.95 }, "num20")
  end
  FX.burst("armor", V.hero.x, V.hero.y, 18, 40)
  wait(0.08)
end

function H.mana(e)
  if (e.n or 0) > 0 then SND.play("mana", 0.7) end
  V.disp.mana = math.min(V.disp.maxMana, V.disp.mana + e.n)
  if e.n > 0 then floatAt("mana", "+" .. e.n, { 0.5, 0.7, 1 }, "num20") end
  FX.burst("mana", V.hero.x, V.hero.y, 18, 40)
  wait(0.08)
end

function H.gold(e)
  SND.play("coin", 0.8)
  V.disp.gold = V.disp.gold + e.n
  floatAt("gold", "+" .. e.n, { 1, 0.85, 0.3 }, "num20")
  FX.burst("gold", V.hero.x, V.hero.y - 20, 20, 20)
  wait(0.06)
end

function H.status(e)
  if e.n == 0 then
    -- статус снят (удар из Скрытности раскрывает героя)
    V.disp.st[e.status] = e.total
    iconFloat(floatAt("status", "", { 0.75, 0.75, 0.8 }, "num20"), stIcon(e.status, true))
    wait(0.08)
    return
  end
  PL.haptic("warning")
  if e.status == "poison" then SND.play("poison", 0.7) elseif e.status == "stealth" then SND.play("whoosh", 0.6, 1.6) else SND.play("deny", 0.7) end
  V.disp.st[e.status] = e.total
  local c = statusColors[e.status] or { 1, 1, 1 }
  iconFloat(floatAt("status", "+" .. e.n, c, "num20"), stIcon(e.status))
  if e.status == "poison" then FX.burst("poison", V.hero.x, V.hero.y, 20, 40) end
  wait(0.08)
end

function H.item(e)
  PL.haptic("light")
  SND.play("pickup", 0.9)
  local def = G.Items.list[e.item]
  FX.float(def.name, A.W / 2, 600, D.itemColor(e.item), "ui22b", true)
  FX.burst("magic", V.hero.x, V.hero.y, 30, 30)
  V.invPop[e.item] = 1
  wait(0.2)
end

local GIFT_TXT = { enemy = "Мимик!", gold = "Золото", potion = "Зелье", shield = "Щит", mana = "Мана", item = "Предмет" }
function H.gift(e)
  SND.play(e.kind == "enemy" and "deny" or "chime", 0.8)
  FX.burst(e.kind == "enemy" and "hit" or "gold", V.hero.x, V.hero.y - 40, 26, 60)
  -- что внутри, видно по самой карте и всплывающим числам; подпись — только у мимика
  if e.kind == "enemy" then FX.float("Подарок " .. GIFT_TXT.enemy, V.hero.x, V.hero.y - 130, { 1, 0.45, 0.4 }, "ui16b") end
  wait(0.25)
end

-- надпись от сезонной механики (G.note): над картой или над героем
function H.note(e)
  local x, y = V.hero.x, V.hero.y - 130
  if e.row and e.col then
    local sp = spriteAt(e.row, e.col)
    if sp then x, y = sp.x, sp.y - 70 end
  end
  if e.sound then SND.play(e.sound, 0.7) end
  FX.float(e.text, x, y, e.color or { 1, 0.9, 0.6 }, "ui16b")
  wait(0.12)
end

function H.slide(e)
  SND.play("whoosh", 0.7, 1.3)
  FX.burst("armor", V.hero.x, V.hero.y + 40, 16, 50, { 0.7, 0.9, 1 })
  wait(0.12)
end

function H.proc(e)
  if e.item == "mirror" then
    -- зеркальный монстр отражает урон умения: блик на монстре и надпись над ним
    local sp = spriteAt(e.row, e.col)
    SND.play("proc", 0.8, 1.4)
    if sp then
      sp.flash = 1; T.to(sp, 0.3, { flash = 0 })
      FX.burst("hit", sp.x, sp.y, 18, 36, { 0.75, 0.92, 1 })
      iconFloat(FX.float(tostring(e.n), sp.x, sp.y - 70, { 0.7, 0.9, 1 }, "num20"), stIcon("mirror"))
    end
    wait(0.12)
    return
  end
  if e.item == "chill" then iconFloat(FX.float("÷2", V.hero.x, V.hero.y - 130, { 0.6, 0.85, 1 }, "ui16b"), stIcon("chill")); SND.play("deny", 0.5); wait(0.1); return end
  SND.play("proc", 0.7)
  V.invGlow[e.item] = 1
  wait(0.1)
end

function H.ehit(e)
  SND.play("hit", 0.45, 1.35)
  local sp = spriteAt(e.row, e.col)
  if not sp then return end
  sp.flash = 1; T.to(sp, 0.25, { flash = 0 })
  BK.try(sp.card, "hurt", sp)
  sp.shownV = (sp.shownV or 0) - e.n
  sp.sx, sp.sy = 1.12, 0.9
  T.to(sp, 0.25, { sx = 1, sy = 1 }, "outElastic")
  FX.float("-" .. e.n, sp.x + 20, sp.y - 40, { 1, 0.9, 0.5 }, "num20")
  FX.burst("hit", sp.x, sp.y, 14, 30)
  wait(0.06)
end

function H.bossslain(e)
  PL.haptic("success")
  SND.play("bossdie", 0.8, 1, 0)
  local sp = spriteAt(e.row, 2)
  if sp then
    sp.flash = 1; T.to(sp, 0.4, { flash = 0 })
    sp.sx, sp.sy = 1.08, 0.92
    T.to(sp, 0.4, { sx = 1, sy = 1 }, "outElastic")
    FX.burst("hit", sp.x, sp.y, 60, 140, { 0.8, 0.3, 1 })
    FX.burst("gold", sp.x, sp.y, 40, 120)
  end
  FX.doShake(12); FX.doFlash({ 1, 1, 1 }, 0.5)
  FX.float("БОСС ПОВЕРЖЕН", A.W / 2, 420, { 1, 0.85, 0.4 }, "num14", true)
  wait(0.4)
end

function H.edie(e)
  PL.haptic("light")
  SND.play("shatter", 0.7)
  local sp = spriteAt(e.row, e.col)
  if sp then killSprite(sp, "shatter") end
  V.vgrid[e.row][e.col] = nil
  FX.doShake(5)
  wait(0.08)
end

function H.scroll(e)
  local g = V.vgrid
  local gone = table.remove(g, 1)
  -- пройденный ряд уезжает вниз и гаснет
  local seen = {}
  for c = 1, G.COLS do
    local card = gone and gone[c]
    local sp = card and V.sprites[card]
    if sp and not seen[sp] then
      seen[sp] = true
      V.sprites[card] = nil
      sp.dying = true
      V.dying = V.dying or {}
      V.dying[#V.dying + 1] = sp
      T.to(sp, 0.24, { y = sp.y + V.RS, a = 0, sx = 0.9, sy = 0.9 }, "outCubic", 0, function(o) o.dead = true end)
    end
  end
  local newRow = V.final[G.STORED_ROWS]
  g[G.STORED_ROWS] = { newRow[1], newRow[2], newRow[3] }
  for c = 1, G.COLS do
    local card = newRow[c]
    if not V.sprites[card] then
      local sp = V.newSprite(card, G.STORED_ROWS + 1, c, 0)
    end
  end
  for r = 1, G.STORED_ROWS do
    for c = 1, G.COLS do
      local card = g[r][c]
      local sp = card and V.sprites[card]
      if sp then
        local x, y = V.slotPos(card, r, c)
        T.to(sp, 0.24, { x = x, y = y, a = 1 }, "outCubic", (G.COLS - c) * 0.015)
      end
    end
  end
  T.to(V.hero, 0.24, { y = V.rowY(0) }, "outCubic")
  BK.shift(V.RS, T)
  V.barkSee()
  wait(0.2)
end

function H.eattack(e)
  local sp = spriteAt(e.row, e.col)
  local hero = V.hero
  if sp then
    local ox, oy = sp.x, sp.y
    BK.try(sp.card, "attack", sp)
    SND.play("eswing", 0.7)
    T.to(sp, 0.06, { y = oy - 14, sx = 1.1, sy = 1.1 }, "outQuad")
    wait(0.06)
    T.to(sp, 0.08, { x = ox + (hero.x - ox) * 0.6, y = oy + (hero.y - oy) * 0.6 }, "inQuad")
    wait(0.08)
    SND.play("hit", 0.85, 0.85)
    hurtNow()
    FX.doShake(9)
    FX.doHitstop(0.07)
    FX.burst("hit", hero.x, hero.y - 40, 26)
    killSprite(sp, "fade")
  end
  V.vgrid[e.row][e.col] = nil
  wait(0.04)
end

function H.eblocked(e)
  SND.play("blocked", 0.7)
  local sp = spriteAt(e.row, e.col)
  if sp then
    T.to(sp, 0.06, { rot = 0.12 }, "outQuad")
    T.to(sp, 0.2, { rot = 0 }, "outElastic", 0.06)
    FX.float(e.why == "stealth" and "не видит" or "мимо", sp.x, sp.y + 40, { 0.7, 0.75, 1 }, "ui16b")
  end
  wait(0.1)
end

function H.ebuff(e)
  SND.play("buff", 0.6)
  local sp = spriteAt(e.row, e.col)
  if not sp then return end
  sp.shownV = (sp.shownV or 0) + e.n
  sp.sx, sp.sy = 1.15, 1.15
  T.to(sp, 0.25, { sx = 1, sy = 1 }, "outBack")
  FX.burst("hit", sp.x, sp.y - 40, 6, 20, { 1, 0.3, 0.2 })
end

function H.spawn(e)
  SND.play("spawn", 0.7)
  local old = spriteAt(e.row, e.col)
  if old then killSprite(old, "fade") end
  local card = V.final[e.row][e.col]
  V.vgrid[e.row][e.col] = card
  local sp = V.newSprite(card, e.row, e.col, 0)
  sp.sx, sp.sy = 0.3, 0.3
  T.to(sp, 0.3, { sx = 1, sy = 1, a = 1 }, "outBack")
  FX.burst("dust", sp.x, sp.y, 14, 40)
  wait(0.15)
end

function H.level(e)
  PL.haptic("success")
  SND.play("whoosh", 0.8, 0.8)
  SND.music(V.s.level.biome)
  for card, sp in pairs(V.sprites) do killSprite(sp, "fall") end
  V.sprites = {}
  wait(0.3)
  local s = V.s
  V.vgrid = {}
  -- значения с учётом будущих ehit/ebuff в этой пачке
  local adj = {}
  for i = V.evIndex + 1, #V.events do
    local ev = V.events[i]
    if ev.t == "ehit" then adj[ev.row * 10 + ev.col] = (adj[ev.row * 10 + ev.col] or 0) + ev.n end
    if ev.t == "ebuff" then adj[ev.row * 10 + ev.col] = (adj[ev.row * 10 + ev.col] or 0) - ev.n end
  end
  for r = 1, G.STORED_ROWS do
    V.vgrid[r] = {}
    for c = 1, G.COLS do
      local card = V.final[r][c]
      V.vgrid[r][c] = card
      if not V.sprites[card] then
        local sp = V.newSprite(card, r, c, 0)
        local x, y = sp.x, sp.y
        sp.y = y - 500; sp.rot = (love.math.random() - 0.5) * 0.6
        if card.v then sp.shownV = card.v + (adj[r * 10 + c] or 0) end
        T.to(sp, 0.35, { y = y, a = 1, rot = 0 }, "outBack", 0.05 * ((G.STORED_ROWS - r) * 3 + c))
      end
    end
  end
  T.to(V.hero, 0.3, { x = V.heroX(), y = V.rowY(0) }, "outCubic")
  V.showBanner(e.idx, e.biome, e.boss, e.shrine)
  BK.clear(); V.barkSeen = setmetatable({}, { __mode = "k" })
  wait(0.7)
  V.barkSee()
end

function H.ash(e)
  V.disp.ash = e.total
  floatAt("ash", "+" .. e.n, { 1, 0.62, 0.3 }, "num20")
end

function H.bossdie(e)
  PL.haptic("success")
  SND.play("bossdie", 1, 1, 0)
  local sp = spriteAt(1, 2)
  if sp then
    FX.burst("hit", sp.x, sp.y, 80, 160, { 0.8, 0.3, 1 })
    FX.burst("gold", sp.x, sp.y, 40, 120)
    killSprite(sp, "shatter")
  end
  FX.doShake(18); FX.doFlash({ 1, 1, 1 }, 0.8); FX.doHitstop(0.14)
  FX.float("ПОБЕДА НАД БОССОМ", A.W / 2, 420, { 1, 0.85, 0.4 }, "num14", true)
  wait(0.5)
end

function H.choice(e)
  if e.kind == "boss_reward" then SND.play("levelup", 0.8) else SND.play("chest", 0.9) end
end

function H.chosen(e)
  SND.play(e.idx == 0 and "click" or "pickup", 0.8)
end

function H.spend(e)
  SND.play("coin", 0.7, 0.8)
  if e.cur == "gold" then V.disp.gold = V.disp.gold - e.n else V.disp.trophies = V.disp.trophies - e.n end
  if (e.n or 0) > 0 then floatAt(e.cur == "gold" and "gold" or "trophies", "-" .. e.n, { 0.85, 0.75, 0.6 }, "num20") end
end

function H.power(e)
  SND.play("power", 0.8)
  local cp = V.coachProfile
  if cp and not (cp.seen and cp.seen.powerUsed) then
    cp.seen = cp.seen or {}
    cp.seen.powerUsed = true
    if V.coachSave then V.coachSave() end
  end
  local p = G.Heroes.powers[e.id]
  V.disp.mana = V.disp.mana - e.cost
  FX.doFlash({ 1, 0.85, 0.4 }, 0.5)
  FX.burst("magic", V.hero.x, V.hero.y, 60, 30)
  FX.float(p.name .. "!", A.W / 2, 560, { 1, 0.9, 0.5 }, "ui22b", true)
  V.hero.sx, V.hero.sy = 1.2, 1.2
  T.to(V.hero, 0.3, { sx = 1, sy = 1 }, "outElastic")
  wait(0.25)
end

function H.shuffle(e)
  SND.play("whoosh", 0.7, 1.3)
  local s = V.s
  V.vgrid = V.gridOf(s)
  for r = 1, G.STORED_ROWS do
    for c = 1, G.COLS do
      local card = V.vgrid[r][c]
      local sp = V.sprites[card]
      if sp then
        local x, y = V.slotPos(card, r, c)
        T.to(sp, 0.12, { rot = (love.math.random() - 0.5) * 0.8, sx = 0.85, sy = 0.85 }, "outQuad")
        T.to(sp, 0.35, { x = x, y = y }, "inOutQuad", 0.05)
        T.to(sp, 0.2, { rot = 0, sx = 1, sy = 1 }, "outBack", 0.35)
      end
    end
  end
  wait(0.5)
end

function H.revive(e)
  PL.haptic("success")
  SND.play("chime", 1, 1, 0)
  V.disp.hp = e.hp
  FX.doFlash({ 1, 1, 1 }, 1)
  FX.float("Второе дыхание!", A.W / 2, 520, { 1, 0.9, 0.6 }, "ui22b", true)
  FX.burst("heal", V.hero.x, V.hero.y, 60, 40)
  wait(0.4)
end

function H.death(e)
  PL.haptic("error")
  SND.play("death", 1, 1, 0)
  for card, sp in pairs(V.sprites) do
    if card.kind == "boss" and not sp.fog then BK.try(card, "win", sp, true); break end
  end
  FX.doShake(20)
  FX.hurtVignette(1)
  T.to(V.hero, 0.6, { rot = 0.4, a = 0.3, y = V.hero.y + 30 }, "outQuad")
  wait(0.7)
end

function H.win(e)
  PL.haptic("success")
  SND.play("win", 1, 1, 0)
  FX.doFlash({ 1, 0.9, 0.5 }, 1)
  FX.burst("gold", A.W / 2, 400, 120, 200)
  wait(0.6)
end

local function runBatch(batch)
  V.events = batch.events
  V.final = batch.final
  for i = 1, #batch.events do
    V.evIndex = i
    local e = batch.events[i]
    local h = H[e.t]
    if h and not e.done then h(e) end
  end
  -- финальная синхронизация (страховка от рассинхрона)
  local s = V.s
  V.vgrid = V.gridOf(s)
  local live = {}
  for r = 1, G.STORED_ROWS do
    for c = 1, G.COLS do
      local card = s.board[r][c]
      live[card] = true
      local sp = V.sprites[card]
      if not sp then sp = V.newSprite(card, r, c, 0) end
      local x, y = V.slotPos(card, r, c)
      sp.shownV = card.v
      if math.abs(sp.x - x) > 1 or math.abs(sp.y - y) > 1 or sp.a < 1 then
        T.to(sp, 0.12, { x = x, y = y, a = 1 }, "outQuad")
      end
    end
  end
  for card, sp in pairs(V.sprites) do if not live[card] then killSprite(sp, "fade") end end
  if not s.over then
    T.to(V.hero, 0.12, { x = V.heroX(), y = V.rowY(0) }, "outQuad")
  end
  V.syncDisp()
end

function V.push(events)
  V.queue[#V.queue + 1] = { events = events, final = V.gridOf(V.s) }
  V.previewCache = {}
end

function V.busy()
  return V.co ~= nil or #V.queue > 0
end

function V.update(dt)
  if FX.hitstop > 0 then
    FX.hitstop = FX.hitstop - dt
    dt = dt * 0.05
  end
  local sdt = dt * V.speed
  if V.snow then SN.turn = V.s.turn; SN.update(dt) end
  T.update(sdt)
  FX.update(sdt)
  BK.update(dt)
  if V.dying then
    local i = 1
    while i <= #V.dying do if V.dying[i].dead then table.remove(V.dying, i) else i = i + 1 end end
  end
  for id, v in pairs(V.invGlow) do V.invGlow[id] = v - sdt * 2.5; if V.invGlow[id] <= 0 then V.invGlow[id] = nil end end
  for id, v in pairs(V.invPop) do V.invPop[id] = v - sdt * 2; if V.invPop[id] <= 0 then V.invPop[id] = nil end end
  if not V.co and #V.queue > 0 then
    local batch = table.remove(V.queue, 1)
    V.co = coroutine.create(runBatch)
    V.waitT = 0
    local ok, err = coroutine.resume(V.co, batch)
    if not ok then error(err) end
  elseif V.co then
    V.waitT = V.waitT - sdt
    if V.waitT <= 0 then
      local ok, err = coroutine.resume(V.co)
      if not ok then error(err) end
    end
  end
  if V.co and coroutine.status(V.co) == "dead" then V.co = nil end
  V.speed = (#V.queue > 0) and 2.5 or (V.fast and 2 or 1)
  -- модалка
  local want = (V.s.pending and not V.busy()) and 1 or 0
  if math.abs(V.modalA - want) > 0.001 then
    V.modalA = V.modalA + (want - V.modalA) * math.min(1, dt * 14)
    if math.abs(V.modalA - want) < 0.01 then V.modalA = want end
  end
end

function V.hitHero(x, y)
  return math.abs(x - V.hero.x) < CW / 2 and math.abs(y - V.hero.y) < CH / 2
end

function V.animating()
  return V.dragging or V.busy() or T.active() or FX.busy() or FX.hitstop > 0 or (V.dying and #V.dying > 0)
    or next(V.invGlow) ~= nil or next(V.invPop) ~= nil or V.banner ~= nil or BK.active()
    or (V.s.pending and V.modalA < 1) or (not V.s.pending and V.modalA > 0)
end

---------------------------------------------------------------- ввод
function V.moveTargetAt(x, y, loose)
  local s = V.s
  if s.over or s.pending then return nil end
  local ry = V.rowY(1)
  local pad = loose and 50 or 0
  if y < ry - CH / 2 - pad or y > ry + CH / 2 + pad then return nil end
  local boss = s.board[1][1].kind == "boss" or s.board[1][1].kind == "shrine"
  local best, bd = nil, 1e9
  for c = 1, G.COLS do
    if G.canMove(s, c) then
      local cx = V.laneX(G.laneOf(s, 1, c))
      local dd = math.abs(cx - x)
      -- босс: ближайшая разрешённая колонка; иначе — карта под пальцем
      if (boss or dd < CW / 2 + (loose and 12 or 0)) and dd < bd then best, bd = c, dd end
    end
  end
  return best
end

function V.previewFor(col)
  if not V.previewCache[col] then
    V.previewCache[col] = G.preview(V.s, { type = "move", col = col }) or {}
  end
  return V.previewCache[col]
end

V.menuBtn = { 10, 10, 92, 34 }
V.powerBtn = { x = 486, y = 908, r = 40 }

function V.hitPower(x, y)
  local b = V.powerBtn
  return (x - b.x) ^ 2 + (y - b.y) ^ 2 <= b.r * b.r
end

-- нижняя строка: валюты, разделитель, предметы — до кольца умения
local HUD_Y = 906
local INV_S, INV_G = 34, 6
local function currencyEnd()
  local d, f = V.disp, A.fonts.hud20
  local x = 30 + 32 + f:getWidth(tostring(d.gold))
  x = x + 32 + f:getWidth(tostring(d.trophies))
  return x + 14 + f:getWidth(tostring(d.ash or 0))
end
V.currencyEnd = currencyEnd
-- где на экране счётчик: всплывающее «+N» появляется прямо у него.
-- Нижняя строка: gold, trophies, ash (слой "hud"); карта героя: hp, armor, mana, status.
function V.spot(kind)
  local d, f = V.disp, A.fonts.hud20
  if kind == "gold" or kind == "trophies" or kind == "ash" then
    local gx = 30
    local tx = gx + 32 + f:getWidth(tostring(d.gold))
    local ax = tx + 32 + f:getWidth(tostring(d.trophies))
    local x0 = kind == "gold" and gx or kind == "trophies" and tx or ax
    local v = kind == "gold" and d.gold or kind == "trophies" and d.trophies or (d.ash or 0)
    return x0 + 14 + f:getWidth(tostring(v)) / 2, HUD_Y - 22, "hud"
  end
  local h = V.hero
  local w, hh = D.CW, D.CH
  local fx, fy = -w / 2, -hh / 2
  local lx, ly
  if kind == "hp" then lx, ly = fx + 36, fy + D.TOP / 2 - 6
  elseif kind == "armor" then lx, ly = w / 2 - 34, fy + D.TOP / 2 - 6
  elseif kind == "mana" then lx, ly = fx + 36, hh / 2 - D.TOP / 2 - 10
  else lx, ly = fx + 44, fy + D.TOP + 6 end
  return h.x + lx * (h.sx or 1), h.y + ly * (h.sy or h.sx or 1)
end
function floatAt(kind, text, color, font, big)
  local x, y, layer = V.spot(kind)
  -- у карты героя число едет вместе с картой (герой шагает, карта подпрыгивает)
  local follow = not layer and function() return V.spot(kind) end or nil
  return FX.float(text, x, y, color, font, big, layer, follow)
end
-- раскладка инвентаря: в строку; не влезает — последняя клетка «+N»
function V.invRects()
  local rects = {}
  local x0 = currencyEnd() + 26
  local right = V.powerBtn.x - V.powerBtn.r - 8
  local fit = math.max(1, math.floor((right - x0 + INV_G) / (INV_S + INV_G)))
  local items = V.s.items
  local shown = #items > fit and fit - 1 or #items
  for i = 1, shown do
    rects[i] = { x = x0 + (i - 1) * (INV_S + INV_G), y = HUD_Y - INV_S / 2, w = INV_S, h = INV_S, it = items[i] }
  end
  if #items > shown then
    rects[#rects + 1] = { x = x0 + shown * (INV_S + INV_G), y = HUD_Y - INV_S / 2, w = INV_S, h = INV_S, more = #items - shown }
  end
  return rects, x0
end

function V.itemAt(x, y)
  for _, r in ipairs(V.invRects()) do
    if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then return r end
  end
end

function V.cardAt(x, y)
  for r = 1, G.visibleRows(V.s) do
    for c = 1, G.COLS do
      local card = V.s.board[r][c]
      local cx, cy = V.slotPos(card, r, c)
      local w = (card.kind == "boss" or card.kind == "shrine") and CW * 3 + 2 * D.GAP or CW
      if math.abs(x - cx) < w / 2 and math.abs(y - cy) < CH / 2 then return card, r, c end
    end
  end
end

-- модалка: прямоугольники вариантов
local setHint -- ниже: подсказка набора у предмета
-- заголовок, описание, цвет и (для связки проклятого сундука) строки предметов варианта выбора
local function optionText(o)
  local title, desc, col = "", "", A.colors.text
  local iconKind, bundleLines
  if o.t == "item" then
    local def = G.Items.list[o.id]
    title, desc, col = def.name, def.desc:gsub("\n", ". "), D.itemColor(o.id)
    if def.set then desc = desc .. "\n" .. setHint(o.id) end
    iconKind = "gem"
  elseif o.t == "bundle" then
    local n1 = o.ids[1] and G.Items.list[o.ids[1]].name or "—"
    local n2 = o.ids[2] and G.Items.list[o.ids[2]].name or "—"
    title, desc, col = "Взять оба", "", A.colors.cursed
    iconKind = "gem"
    -- что даёт каждый из двух: польза синим, проклятие красным
    local rare, curse = o.ids[2] and G.Items.list[o.ids[2]], o.ids[1] and G.Items.list[o.ids[1]]
    bundleLines = {}
    if rare then bundleLines[#bundleLines + 1] = { rare.name .. ": " .. rare.desc:gsub("\n", ". "), { 0.5, 0.62, 1 } } end
    if curse then bundleLines[#bundleLines + 1] = { curse.name .. ": " .. curse.desc:gsub("\n", ". "), { 0.95, 0.38, 0.32 } } end
  elseif o.t == "pay_hp" then title, desc = "Откупиться", "−" .. o.v .. " здоровья, без награды"
  elseif o.t == "potion" and o.label == "full" then title, desc = "Лекарь", "Полное лечение"
  elseif o.t == "potion" then title, desc = "Зелье", "+" .. o.v .. " к здоровью"
  elseif o.t == "mana" then title, desc = "Зелье маны", "+" .. o.v .. " маны"
  elseif o.t == "heart" then title, desc = "Сердце", "+1 к макс. здоровью"
  elseif o.t == "shield" then title, desc = "Щит", "Броня " .. o.v
  elseif o.t == "gold" then title, desc = "Золото", "+" .. o.v .. " золота"
  elseif o.t == "omen" then
    local set = G.Items.sets[o.set]
    local parts = {}
    for _, b in ipairs(set.bonuses) do parts[#parts + 1] = b.need .. ": " .. b.desc:gsub("\n", ". ") end
    title, desc, col = "Набор «" .. set.name .. "»", table.concat(parts, " · "), { 1, 0.85, 0.5 }
    iconKind = "gem"
  elseif o.t == "bless" then
    local b = G.BLESS[o.id]
    title, desc, col = b.name, b.desc, { 1, 0.85, 0.5 }
    if o.id == "relic" and o.item then
      local def = G.Items.list[o.item]
      title, desc, col = "Реликвия: " .. def.name, def.desc:gsub("\n", ". "), D.itemColor(o.item)
    end
  end
  return title, desc, col, bundleLines
end

-- высота текста варианта: описание или строки связки, плюс место под цену
local OPT_TEXT_W = A.W - 80 - 120
local function optionHeight(o)
  local _, desc, _, bl = optionText(o)
  local f = A.fonts.ui14
  local th = 0
  if bl then
    for _, l in ipairs(bl) do local _, wr = f:getWrap(l[1], OPT_TEXT_W); th = th + #wr * f:getHeight() + 2 end
  elseif desc ~= "" then
    local _, wr = f:getWrap(desc, OPT_TEXT_W); th = #wr * f:getHeight()
  end
  return math.max(118, 46 + th + (o.price and 30 or 16))
end

function V.optionRects()
  local p = V.s.pending
  if not p then return {} end
  local rects = {}
  local n = #p.options
  local gap = 14
  local hs, total = {}, (n - 1) * gap
  for i = 1, n do hs[i] = optionHeight(p.options[i]); total = total + hs[i] end
  local y0 = math.max(150, 470 - total / 2)
  local y = y0
  for i = 1, n do rects[i] = { x = 40, y = y, w = A.W - 80, h = hs[i], idx = i }; y = y + hs[i] + gap end
  -- «Пропустить» и «Заменить» (Торговец за золото, ритуал «Переброс» — бесплатно) в одном ряду
  local reroll = G.rerollCost(V.s) ~= nil
  if p.canSkip and reroll then
    rects[#rects + 1] = { x = A.W / 2 - 230, y = y0 + total + 26, w = 220, h = 52, idx = 0 }
    rects[#rects + 1] = { x = A.W / 2 + 10, y = y0 + total + 26, w = 220, h = 52, idx = -1 }
  elseif p.canSkip then
    rects[#rects + 1] = { x = A.W / 2 - 110, y = y0 + total + 26, w = 220, h = 52, idx = 0 }
  elseif reroll then
    rects[#rects + 1] = { x = A.W / 2 - 110, y = y0 + total + 26, w = 220, h = 52, idx = -1 }
  end
  return rects
end

-- предметы набора по алфавиту (для иконки Знамения)
local setItemsCache = {}
function V.setItems(set)
  if not setItemsCache[set] then
    local out = {}
    for id, def in pairs(G.Items.list) do if def.set == set and not def.cursed then out[#out + 1] = id end end
    table.sort(out)
    setItemsCache[set] = out
  end
  return setItemsCache[set]
end

function V.optionAt(x, y)
  for _, r in ipairs(V.optionRects()) do
    if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then return r.idx end
  end
end

---------------------------------------------------------------- отрисовка
-- набор предмета: «Набор «Клинки» · есть 1 из 4» (разные предметы одного набора дают бонусы)
function setHint(id)
  local def = G.Items.list[id]
  if not def or not def.set then return nil end
  local st = G.Items.sets[def.set]
  return "Набор «" .. st.name .. "»: собрано " .. G.setCount(V.s, def.set) .. " из 4"
end
V.setHint = setHint
local zoneText = { front = "атакует прямо", left = "атакует влево", right = "атакует вправо", frontleft = "атакует прямо и влево", frontright = "атакует прямо и вправо", fan = "атакует прямо и наискосок", passive = "сам не нападает" }
local ST_INFO = {
  poison = "Яд: 1 урона за шаг сквозь броню, слабеет на 1 за шаг",
  blind = "Слепота: сила монстров скрыта, слабеет на 1 за шаг (не дольше 4)",
  powerless = "Бессилие: умение героя недоступно, слабеет на 1 за шаг (не дольше 4)",
  stealth = "Скрытность: монстры не атакуют, слабеет на 1 за шаг",
  chill = "Холод: зелья здоровья лечат вдвое слабее, слабеет на 1 за шаг",
  guard = "Защита: +1 брони за шаг, слабеет на 1 за шаг",
}
V.ST_INFO = ST_INFO
for k, d in pairs(G.STATUSES) do ST_INFO[k] = d.desc end
local TROPHY_INFO = "Трофеи (череп внизу экрана) дают за убитых монстров. Ими платят в Сундуке трофеев за редкие предметы."
local kindText = {
  potion = function(c) return "Зелье здоровья", "+" .. c.v .. " HP (не выше максимума)." end,
  mana = function(c) return "Зелье маны", "+" .. c.v .. " маны.\nМана наполняет кольцо умения справа внизу. Кольцо заполнилось — нажми его, и герой применит умение." end,
  shield = function(c) return "Щит", "Броня станет " .. c.v .. ". Щит не складывается с текущей бронёй, а заменяет её.\nБроня принимает удары раньше HP." end,
  gold = function(c) return "Золото", "+" .. c.v .. " золота. Золото тратят у Торговца на предметы и лечение." end,
  heart = function(c) return "Сердце", "+1 к максимуму HP." end,
  toxin = function(c) return "Ядовитая лужа", "Наступишь — Яд +" .. c.v .. ".\n" .. ST_INFO.poison end,
  blade = function(c) return "Клинок", "Наступишь — " .. c.v .. " урона всем видимым монстрам: слабые умрут, сильные ослабнут." end,
  chest = function() return "Сундук", "Наступишь — выберешь 1 из 3 наград." end,
  merchant = function() return "Торговец", "Наступишь — сможешь купить предметы и лечение за золото." end,
  trophy_chest = function() return "Сундук трофеев", "Редкие предметы за трофеи.\n" .. TROPHY_INFO end,
  curse_chest = function() return "Проклятый сундук", "Возьмёшь проклятие вместе с редким предметом — или заплатишь 5 HP и уйдёшь." end,
  shrine = function() local sh = G.Seasons.season(V.s and V.s.season).shrine; return sh and sh.name or "Портал", "Выход с этажа. Перед переходом выберешь благословение — постоянный бонус до конца забега." end,
  trace = function(c)
    local t = G.TRACES[c.id]
    local d = t.desc
    if t.fx == "trophy" then d = d .. "\n" .. TROPHY_INFO
    elseif ST_INFO[t.fx or ""] then d = d .. "\n" .. ST_INFO[t.fx] end
    return t.name, d .. "\nОсталось от монстра, который ударил и ушёл."
  end,
}

function V.tooltipFor(card)
  if card.kind == "enemy" then
    local def = G.Enemies.list[card.id]
    local v = card.v
    local reach = ({ front = "прямо перед тобой", fan = "перед тобой или по диагонали", lunge = "прямо перед тобой, даже через ряд" })[card.zone]
    local d
    if card.zone == "passive" then
      d = "Сила " .. v .. ". Мирный: сам не нападает.\nШагнёшь на него — заплатишь " .. v .. " (сначала бронёй, остаток HP), убьёшь его и получишь " .. v .. " трофеев."
      if card.id == "totem" then d = d .. "\nПока он виден, другие враги усиливаются." end
    else
      local tr = def.leaves == "puddle" and "ядовитую лужу" or (def.leaves and G.TRACES[def.leaves] and ("«" .. G.TRACES[def.leaves].name .. "»")) or nil
      d = "Сила " .. v .. ". Агрессивный (скрещённые мечи на карте).\nШагнёшь на него — заплатишь " .. v .. " (сначала бронёй, остаток HP), убьёшь его и получишь " .. v .. " трофеев.\nОбойдёшь — ударит на " .. v .. ", если окажется " .. reach .. ", и уйдёт" .. (tr and (", оставив " .. tr) or "") .. "."
    end
    if card.status then d = d .. "\nЕго удар накладывает: " .. ST_INFO[card.status] end
    if def and def.mirror then d = d .. "\nЗеркальный: урон, который наносят ему умения, отражается в героя (сначала бронёй, остаток HP). Подкуп не отражает." end
    if def and def.desc then d = d .. "\n" .. def.desc end
    d = d .. "\n\nСвоего урона у героя нет: монстра побеждаешь, расплачиваясь его силой."
    return def.name, d
  elseif card.kind == "boss" then
    local bd
    for _, b in ipairs(G.Enemies.bosses) do if b.id == card.id then bd = b end end
    return card.name .. " — " .. card.v, "Босс. Обойти нельзя: шагни в него. " .. (bd and bd.desc or "")
  elseif card.kind == "item" then
    local def = G.Items.list[card.id]
    return def.name, def.desc
  elseif kindText[card.kind] then
    return kindText[card.kind](card)
  elseif G.CARD_KINDS[card.kind] then
    local ck = G.CARD_KINDS[card.kind]
    return ck.name, ck.desc and ck.desc(card) or ""
  end
end

-- пиксельная панель: чёрный контур, фаска, тёмная середина
-- гладкая тёмная панель: скругление, мягкая тень, тонкая линия цвета
local function panel(x, y, w, h, a, col)
  col = col or { 0.62, 0.47, 0.24 }
  for i = 3, 0, -1 do
    lg.setColor(0, 0, 0, 0.12 * a)
    lg.rectangle("fill", x - i, y + 4 - i, w + 2 * i, h + 2 * i, 12 + i, 12 + i)
  end
  lg.setColor(0.085, 0.07, 0.09, 0.97 * a)
  lg.rectangle("fill", x, y, w, h, 12, 12)
  lg.setLineWidth(1.5)
  lg.setColor(col[1], col[2], col[3], 0.7 * a)
  lg.rectangle("line", x + 0.75, y + 0.75, w - 1.5, h - 1.5, 12, 12)
end
V.panel = panel

local function drawTooltip(title, desc, x, y)
  local w = 330
  lg.setFont(A.fonts.ui14)
  local _, lines = A.fonts.ui14:getWrap(desc or "", w - 24)
  local h = 42 + #lines * A.fonts.ui14:getHeight()
  x = math.max(10, math.min(A.W - w - 10, x - w / 2))
  y = math.max(70, y - h - 10)
  -- подсказка как карточка из того же бумажного набора
  lg.setColor(0, 0, 0, 0.35)
  lg.rectangle("fill", x + 3, y + 5, w, h, 8, 8)
  lg.setColor(0.3, 0.24, 0.19)
  lg.rectangle("fill", x - 1, y - 1, w + 2, h + 2, 9, 9)
  lg.setColor(0.93, 0.89, 0.8)
  lg.rectangle("fill", x, y, w, h, 8, 8)
  lg.setFont(A.fonts.ui16b)
  lg.setColor(0.45, 0.12, 0.1)
  lg.print(title, x + 12, y + 8)
  lg.setFont(A.fonts.ui14)
  lg.setColor(0.16, 0.12, 0.1)
  lg.printf(desc or "", x + 12, y + 32, w - 24)
end

local function bar(x, y, w, h, v, max, col, label, lag)
  lg.setColor(0.02, 0.015, 0.03)
  lg.rectangle("fill", x - 2, y - 2, w + 4, h + 4)
  lg.setColor(col[1] * 0.25, col[2] * 0.25, col[3] * 0.25)
  lg.rectangle("fill", x, y, w, h)
  local p = math.max(0, math.min(1, v / max))
  local fw = math.floor(w * p / 4) * 4
  if lag and lag > v then
    local lw = math.floor(w * math.max(0, math.min(1, lag / max)) / 2) * 2
    lg.setColor(1, 0.92, 0.85)
    lg.rectangle("fill", x, y, lw, h)
  end
  lg.setColor(col)
  if p > 0 then lg.rectangle("fill", x, y, math.max(4, fw), h) end
  lg.setColor(1, 1, 1, 0.25)
  lg.rectangle("fill", x, y, fw, 2)
  lg.setColor(0, 0, 0, 0.25)
  lg.rectangle("fill", x, y + h - 2, fw, 2)
  if label then
    lg.setFont(A.fonts.px10)
    lg.setColor(1, 1, 1)
    lg.printf(label, x, y + h / 2 - 5, w, "center")
  end
end

-- мягкое затемнение без жёстких краёв (верх/низ экрана, чтобы текст читался)
local fadeMesh
local function fade(y0, y1, a0, a1)
  local m = love.graphics.newMesh({
    { 0, y0, 0, 0, 0, 0, 0, a0 }, { A.W, y0, 0, 0, 0, 0, 0, a0 },
    { A.W, y1, 0, 0, 0, 0, 0, a1 }, { 0, y1, 0, 0, 0, 0, 0, a1 },
  }, "fan", "static")
  return m
end

function V.drawHud()
  local s, d = V.s, V.disp
  -- Порядок рисования — слоями: подложки и фигуры, потом значки-спрайты, потом тексты по шрифтам.
  -- Одинаковое подряд склеивается в один вызов отрисовки (в Safari на iPhone кадр дорожает с их числом).
  if not fadeMesh then fadeMesh = { top = fade(0, 70, 0.6, 0), bot = fade(830, 960, 0, 0.85) } end
  lg.setColor(0.03, 0.025, 0.04, 1)
  lg.draw(fadeMesh.top)
  lg.draw(fadeMesh.bot)

  local b = V.menuBtn
  local my = HUD_Y
  local f16, f20, f12 = A.fonts.ui16b, A.fonts.hud20, A.fonts.ui12
  local gx = 30
  local tx = gx + 32 + f20:getWidth(tostring(d.gold))
  local ax = tx + 32 + f20:getWidth(tostring(d.trophies))
  local pb = V.powerBtn
  local p = G.Heroes.powers[s.hero.power]
  local cost = G.powerCost(s)
  local can = G.canUsePower(s) and not V.busy()
  local t = love.timer.getTime()
  local charges = cost > 0 and math.floor(d.mana / cost) or 0
  local rects, ix0 = V.invRects()
  local function itemAt(r) -- центр и масштаб значка предмета (всплывает и светится при получении)
    local pop = V.invPop[r.it.id] or 0
    local glow = V.invGlow[r.it.id] or 0
    return r.x + r.w / 2, r.y + r.h / 2, 1 + pop * 0.4 + glow * 0.15, glow
  end

  -- 1. подложки и фигуры
  lg.setColor(0.06, 0.05, 0.06, 0.75)
  lg.rectangle("fill", b[1], b[2], b[3], b[4], b[4] / 2, b[4] / 2)
  D.suit("gold", gx, my + 1, 1, 18)
  D.ember(ax, my, 9)
  lg.setColor(0.07, 0.055, 0.09, 0.95)
  lg.circle("fill", pb.x, pb.y, pb.r)
  lg.setLineWidth(3)
  lg.setColor(0.25, 0.22, 0.3)
  lg.circle("line", pb.x, pb.y, pb.r - 4)
  -- кольцо из делений по цене умения: каждое деление — единица маны
  do
    local n = math.max(1, cost)
    local have = math.min(n, math.floor(d.mana + 0.001))
    local gap = n > 1 and 0.16 or 0
    local seg = math.pi * 2 / n
    lg.setLineWidth(5)
    for i = 1, n do
      local a0 = -math.pi / 2 + (i - 1) * seg + gap / 2
      local a1 = a0 + seg - gap
      if i <= have then
        if can then lg.setColor(0.95, 0.78, 0.4, 0.85 + 0.15 * math.sin(t * 4)) else lg.setColor(0.42, 0.6, 1) end
      else
        lg.setColor(0.25, 0.27, 0.38)
      end
      lg.arc("line", "open", pb.x, pb.y, pb.r - 4, a0, a1, 24)
    end
  end
  if can then
    lg.setColor(1, 0.85, 0.4, 0.18 + 0.1 * math.sin(t * 4))
    lg.circle("fill", pb.x, pb.y, pb.r - 7)
  end
  if #rects > 0 then
    lg.setColor(0.85, 0.75, 0.58, 0.35)
    lg.setLineWidth(2)
    lg.line(ix0 - 13, my - 15, ix0 - 13, my + 15)
  end
  for _, r in ipairs(rects) do
    if r.more then
      lg.setColor(0.85, 0.75, 0.58, 0.18)
      lg.circle("fill", r.x + r.w / 2, r.y + r.h / 2, r.w / 2)
    else
      local cx, cy, sc = itemAt(r)
      local c = D.itemColor(r.it.id)
      lg.setColor(c[1], c[2], c[3], 0.18)
      lg.circle("fill", cx, cy, (r.w / 2 + 1) * sc)
    end
  end

  -- 2. значки-спрайты
  D.icon("skull", tx, my, 18)
  D.powerIcon(s.hero.power, pb.x, pb.y, 19, can and 1 or 0.45)
  for _, r in ipairs(rects) do
    if not r.more then
      local cx, cy, sc = itemAt(r)
      lg.push()
      lg.translate(cx, cy)
      lg.scale(sc)
      D.itemIcon(r.it.id, 0, 0, math.min(r.w, r.h) - 6)
      lg.pop()
    end
  end

  -- 3. кружки поверх значков: число зарядов умения и число одинаковых предметов
  if charges >= 2 then
    lg.setColor(0.95, 0.78, 0.4)
    lg.circle("fill", pb.x + pb.r * 0.72, pb.y - pb.r * 0.72, 11)
  end
  for _, r in ipairs(rects) do
    if not r.more and r.it.n > 1 then
      local cx, cy, sc = itemAt(r)
      lg.setColor(0.05, 0.04, 0.05, 0.85)
      lg.circle("fill", cx + (r.w / 2 - 3) * sc, cy + (r.h / 2 - 3) * sc, 8 * sc)
    end
  end

  -- 4. тексты: по шрифту за раз
  lg.setFont(f16)
  lg.setColor(0.92, 0.87, 0.78)
  lg.printf("‹  Меню", b[1], b[2] + b[4] / 2 - f16:getHeight() / 2, b[3], "center")
  lg.setColor(0.85, 0.75, 0.58, 0.9)
  -- между кнопкой «Меню» и правым краем; длинное название ужимается
  local head = G.floorName(s) .. " — этаж " .. s.level.idx .. (G.endless(s) and "" or (" / " .. G.floors(s)))
  local hw = f16:getWidth(head)
  local hk = math.min(1, (A.W - 2 * (b[1] + b[3] + 6)) / hw)
  lg.print(head, A.W / 2 - hw * hk / 2, b[2] + b[4] / 2 - f16:getHeight() * hk / 2, 0, hk, hk)
  for _, r in ipairs(rects) do
    if r.more then
      lg.setColor(0.95, 0.9, 0.8)
      lg.printf("+" .. r.more, r.x - 4, r.y + r.h / 2 - f16:getHeight() / 2, r.w + 8, "center")
    end
  end
  lg.setFont(f20)
  lg.setColor(1, 0.84, 0.4)
  lg.print(tostring(d.gold), gx + 14, my - 13)
  lg.setColor(0.93, 0.9, 0.84)
  lg.print(tostring(d.trophies), tx + 14, my - 13)
  lg.setColor(1, 0.7, 0.4)
  lg.print(tostring(d.ash or 0), ax + 14, my - 13)
  lg.setFont(f12)
  if charges >= 2 then
    lg.setColor(0.1, 0.07, 0.05)
    lg.printf("×" .. charges, pb.x + pb.r * 0.72 - 14, pb.y - pb.r * 0.72 - 8, 28, "center")
  end
  -- подпись у кнопки — пока умение ни разу не применяли; дальше хватает пульса кольца
  local cp = V.coachProfile
  if can and not (cp and cp.seen and cp.seen.powerUsed) then
    lg.setColor(1, 0.88, 0.5, 0.75 + 0.25 * math.sin(t * 5))
    lg.printf(p.name .. " — нажми", pb.x - 160, pb.y - pb.r - 20, 200, "right")
  end
  for _, r in ipairs(rects) do
    if not r.more and r.it.n > 1 then
      local cx, cy, sc = itemAt(r)
      lg.setColor(1, 1, 1)
      lg.printf(tostring(r.it.n), cx + (r.w / 2 - 13) * sc, cy + (r.h / 2 - 11) * sc, 20 * sc, "center")
    end
  end

  -- 5. вспышка нового предмета (редко)
  for _, r in ipairs(rects) do
    if not r.more then
      local cx, cy, sc, glow = itemAt(r)
      if glow > 0 then
        local c = D.itemColor(r.it.id)
        lg.setBlendMode("add")
        lg.setColor(c[1], c[2], c[3], glow)
        lg.circle("fill", cx, cy, (r.w / 2 + 4) * sc)
        lg.setBlendMode("alpha")
      end
    end
  end
end

function V.drawBoard()
  local s = V.s
  local vr = G.visibleRows(s)
  local blind = (V.disp.st.blind or 0) > 0
  local hoverCol = (not V.busy() and V.dragging) and V.hover or nil
  -- снизу вверх, туман сверху
  local list = {}
  for card, sp in pairs(V.sprites) do list[#list + 1] = sp end
  table.sort(list, function(a, b) return a.y < b.y end)
  for _, sp in ipairs(list) do
    local r = 0
    for rr = 1, G.STORED_ROWS do
      for cc = 1, G.COLS do if V.vgrid[rr] and V.vgrid[rr][cc] == sp.card then r = rr end end
    end
    sp.fog = (r > vr) or (r == 0 and sp.y < V.rowY(vr) - 20)
    sp.blind = blind
    sp.hl = false
    if hoverCol and r == 1 and not V.busy() then
      if sp.card.kind == "boss" or sp.card.kind == "shrine" or sp.card == s.board[1][hoverCol] then sp.hl = true end
    end
  end
  -- слоями по всем картам (см. D.card): карты на поле не перекрываются
  for _, pass in ipairs(D.PASSES) do
    if pass == "shadow" then D.shadowPass = true; lg.setBlendMode("alpha", "premultiplied") end
    for _, sp in ipairs(list) do D.card(sp.card, sp, pass) end
    if pass == "shadow" then D.shadowPass = false; lg.setBlendMode("alpha") end
  end
  if V.snow then
    for _, sp in ipairs(list) do
      if sp.card.kind ~= "path" and sp.card.kind ~= "none" then
        local wide = sp.card.kind == "boss" or sp.card.kind == "shrine"
        SN.cap(sp.card, sp, wide and (D.CW * 3 + 2 * D.GAP) or D.CW, D.CH)
      end
    end
  end
  if V.dying then for _, sp in ipairs(V.dying) do D.card(sp.card, sp) end end
  V.hero.run = V.dragging
  V.hero.hp, V.hero.maxHp, V.hero.armor = V.disp.hp, V.disp.maxHp, V.disp.armor
  V.hero.st = V.disp.st
  V.hero.mana, V.hero.cost = V.disp.mana, G.powerCost(s)
  D.hero(V.hero, G.Heroes.list[s.heroId].name, s.heroId)
end

-- подсказка первого хода: призрак карты героя едет на карту ряда впереди
function V.drawTutorial()
  local s = V.s
  if not V.tutorial or V.busy() or V.dragging or s.pending or s.over then return end
  local target
  for _, c in ipairs({ 2, 1, 3 }) do if G.canMove(s, c) then target = c; break end end
  if not target then return end
  local tt = love.timer.getTime() % 2.4
  local p = math.min(1, math.max(0, (tt - 0.4) / 1.1))
  p = p * p * (3 - 2 * p)
  local a = tt < 0.4 and tt / 0.4 or (tt > 2.0 and math.max(0, (2.4 - tt) / 0.4) or 1)
  local x0, y0 = V.heroX(), V.rowY(0)
  local x1, y1 = V.laneX(G.laneOf(s, 1, target)), V.rowY(1)
  local x, y = x0 + (x1 - x0) * p, y0 + (y1 - y0) * p
  lg.setColor(1, 0.86, 0.45, 0.16 * a)
  lg.rectangle("fill", x - CW / 2, y - CH / 2, CW, CH, 9, 9, 6)
  lg.setLineWidth(2.5)
  lg.setColor(1, 0.86, 0.45, 0.9 * a)
  lg.rectangle("line", x - CW / 2, y - CH / 2, CW, CH, 9, 9, 6)
  -- палец
  lg.setColor(1, 1, 1, 0.92 * a)
  lg.circle("fill", x + 14, y + 26, 14)
  lg.setColor(0.2, 0.15, 0.1, 0.5 * a)
  lg.setLineWidth(2)
  lg.circle("line", x + 14, y + 26, 14)
  -- подпись на плашке между рядом и героем
  local txt = "Перетащи героя на карту впереди"
  local f = A.fonts.ui16b
  lg.setFont(f)
  local tw = f:getWidth(txt) + 36
  local py = (V.rowY(1) + CH / 2 + V.rowY(0) - CH / 2) / 2
  lg.setColor(0.07, 0.055, 0.09, 0.92)
  lg.rectangle("fill", A.W / 2 - tw / 2, py - 19, tw, 38, 19, 19, 8)
  lg.setColor(1, 0.86, 0.45, 0.8)
  lg.setLineWidth(1.5)
  lg.rectangle("line", A.W / 2 - tw / 2, py - 19, tw, 38, 19, 19, 8)
  lg.setColor(0.98, 0.93, 0.82)
  lg.print(txt, A.W / 2 - f:getWidth(txt) / 2, py - f:getHeight() / 2)
end

-- подсказки при первой встрече с механикой: одна за раз, один раз на профиль
-- только то, что не видно по картинке; зелья, щит, сундук и торговец объясняют себя сами
local COACH = {
  { key = "enemy", test = function(c) return c.kind == "enemy" end, text = "Число монстра — урон: сперва по броне" },
  { key = "strike", test = function(c) return c.kind == "enemy" and c.zone ~= "passive" end, text = "Грязь внизу — куда бьёт монстр" },
  { key = "mana", test = function(c) return c.kind == "mana" end, text = "Мана — для умения справа внизу" },
  { key = "blade", test = function(c) return c.kind == "blade" end, text = "Клинок бьёт всех видимых монстров" },
  { key = "status", test = function(c) return c.kind == "enemy" and c.status ~= nil end, text = "Кружок в углу — эффект от удара" },
  { key = "boss", test = function(c) return c.kind == "boss" and c.v > 0 end, text = "Босса не обойти. Умения его ранят" },
}
local function coachPick(s, seen)
  local vr = G.visibleRows(s)
  for _, h in ipairs(COACH) do
    if not seen[h.key] then
      for r = 1, (h.key == "boss" and vr or 1) do
        for c = 1, G.COLS do
          local card = s.board[r] and s.board[r][c]
          if card and h.test(card) then return h end
        end
      end
    end
  end
end
-- вызывается каждый кадр из update: выбрать/снять подсказку (true — нужна перерисовка)
function V.updateCoach()
  local s, p = V.s, V.coachProfile
  if not s or not p or V.tutorial or s.over then
    local had = V.coach ~= nil; V.coach = nil; return had
  end
  local now = love.timer.getTime()
  local ch = V.coach
  if ch then
    if (s.turn ~= ch.turn and now - ch.t0 > 2.5) or now - ch.t0 > 9 then V.coach = nil; return true end
    return now - ch.t0 < 0.35 -- плавное появление
  end
  if V.busy() or V.dragging or s.pending or V.info then return false end
  if (p.runs or 0) >= 3 then return false end -- подсказки — только в первых забегах
  p.seen = p.seen or {}
  local h = coachPick(s, p.seen)
  if not h then return false end
  p.seen[h.key] = true
  if V.coachSave then V.coachSave() end
  V.coach = { text = h.text, t0 = now, turn = s.turn }
  return true
end
function V.drawCoach()
  local s, ch = V.s, V.coach
  if not ch or s.pending or V.info then return end
  local now = love.timer.getTime()
  local a = math.min(1, (now - ch.t0) / 0.3)
  local f = A.fonts.ui16b
  lg.setFont(f)
  local tw = f:getWidth(ch.text) + 30
  -- под картой героя, над нижней панелью: так подсказка не закрывает ни здоровье героя, ни имена монстров;
  -- кнопку умения справа внизу не задевает
  local py = V.rowY(0) + CH / 2 + 16
  local cx = math.max(tw / 2 + 8, math.min(A.W / 2, V.powerBtn.x - V.powerBtn.r - 6 - tw / 2))
  local k = math.min(1, (V.powerBtn.x - V.powerBtn.r - 14) / tw)
  if k < 1 then cx = 8 + tw * k / 2 end
  lg.push(); lg.translate(cx, py); lg.scale(k, k)
  lg.setColor(0.07, 0.055, 0.09, 0.92 * a)
  lg.rectangle("fill", -tw / 2, -14, tw, 28, 14, 14, 8)
  lg.setColor(1, 0.86, 0.45, 0.8 * a)
  lg.setLineWidth(1.5)
  lg.rectangle("line", -tw / 2, -14, tw, 28, 14, 14, 8)
  lg.setColor(0.98, 0.93, 0.82, a)
  lg.print(ch.text, -f:getWidth(ch.text) / 2, -f:getHeight() / 2)
  lg.pop()
end

-- цена: число и значок валюты (монета или череп-трофей), по центру cx
local function priceTag(n, cur, cx, cy, ok, a)
  local f = A.fonts.ui16b
  local txt = tostring(n)
  local w = f:getWidth(txt) + 24
  lg.setFont(f)
  if ok then lg.setColor(1, 0.85, 0.4, a) else lg.setColor(1, 0.3, 0.3, a) end
  lg.print(txt, cx - w / 2, cy - f:getHeight() / 2)
  D.icon(cur == "gold" and "coin" or "skull", cx + w / 2 - 9, cy, 18, nil, a * (ok and 1 or 0.6))
end

function V.drawModal()
  local a = V.modalA
  if a <= 0.01 then return end
  local p = V.s.pending
  lg.setColor(0, 0, 0, 0.65 * a)
  lg.rectangle("fill", 0, 0, A.W, A.H)
  if not p then return end
  local titles = { ritual_gift = "Ритуал: Дар", ritual_omen = "Ритуал: Знамение", chest = "Сундук", merchant = "Торговец", trophy_chest = "Сундук трофеев", curse_chest = "Проклятый сундук", boss_reward = "Награда за босса", shrine = "Святилище" }
  local off = (1 - a) * 60
  local rects = V.optionRects()
  local ty = (rects[1] and rects[1].y or 300) - 64 + off
  lg.setFont(A.fonts.px20)
  lg.setColor(1, 0.85, 0.45, a)
  lg.printf(titles[p.kind] or "", 0, ty, A.W, "center")
  for _, r in ipairs(V.optionRects()) do
    local y = r.y + off
    if r.idx == 0 then
      panel(r.x, y, r.w, r.h, a)
      lg.setFont(A.fonts.ui16b)
      lg.setColor(0.85, 0.85, 0.9, a)
      lg.printf("Пропустить", r.x, y + 15, r.w, "center")
    elseif r.idx == -1 then
      local cost = G.rerollCost(V.s) or 0
      local ok = G.canReroll(V.s)
      panel(r.x, y, r.w, r.h, a)
      lg.setFont(A.fonts.ui16b)
      lg.setColor(0.85, 0.85, 0.9, a * (ok and 1 or 0.72))
      lg.printf("Заменить", r.x, y + 6, r.w, "center")
      lg.setFont(A.fonts.ui14)
      if cost == 0 then
        lg.setColor(0.6, 0.85, 0.6, a)
        lg.printf("бесплатно ×" .. (V.s.flags.freeRerolls or 0), r.x, y + 28, r.w, "center")
      else
        priceTag(cost, "gold", r.x + r.w / 2, y + 38, ok, a)
      end
    else
      local o = p.options[r.idx]
      local afford = G.canAfford(V.s, o)
      panel(r.x, y, r.w, r.h, a)
      local title, desc, col, bundleLines = optionText(o)
      -- иконка
      local icx, icy = r.x + 52, y + r.h / 2
      if o.t == "bless" and o.id == "relic" and o.item then D.itemIcon(o.item, icx, icy, 56, a)
      elseif o.t == "bless" then D.icon(G.BLESS[o.id].icon or "angel", icx, icy, 56, nil, a)
      elseif o.t == "item" then D.itemIcon(o.id, icx, icy, 56, a)
      elseif o.t == "omen" then
        local ic
        for _, iid in ipairs(V.setItems(o.set)) do if G.Items.list[iid].rarity ~= "common" then ic = iid; break end end
        ic = ic or V.setItems(o.set)[1]
        if ic then D.itemIcon(ic, icx, icy, 56, a) end
      elseif o.t == "bundle" then D.icon("chest_mimic_open", icx, icy, 56, nil, a)
      else
        local ic = ({ potion = "flask_big_red", mana = "flask_big_blue", heart = "ui_heart_full", shield = "px_shield", gold = "coin", pay_hp = "ui_heart_empty" })[o.t]
        if ic then D.icon(ic, icx, icy, 56, nil, a) end
      end
      lg.setFont(A.fonts.ui22b)
      lg.setColor(col[1], col[2], col[3], a * (afford and 1 or 0.75))
      lg.print(title, r.x + 100, y + 14)
      lg.setFont(A.fonts.ui14)
      lg.setColor(A.colors.text[1], A.colors.text[2], A.colors.text[3], a * (afford and 1 or 0.75))
      lg.printf(desc, r.x + 100, y + 46, r.w - 120)
      if bundleLines then
        local by = y + 44
        local bf = A.fonts.ui14
        for _, bl in ipairs(bundleLines) do
          lg.setColor(bl[2][1], bl[2][2], bl[2][3], a)
          lg.printf(bl[1], r.x + 100, by, r.w - 120)
          local _, wr = bf:getWrap(bl[1], r.w - 120)
          by = by + #wr * bf:getHeight() + 2
        end
      end
      if o.price then
        local pf = A.fonts.ui16b
        local pw = pf:getWidth(tostring(o.price)) + 24
        priceTag(o.price, o.cur, r.x + r.w - 14 - pw / 2, y + r.h - 14, afford, a)
      end
    end
  end
end

function V.drawBanner()
  local b = V.banner
  if not b then return end
  -- подложка, чтобы название читалось поверх карт
  panel(30, b.y, A.W - 60, 66, b.a, { 0.75, 0.58, 0.3 })
  local f = A.fonts.card34
  lg.setFont(f)
  lg.setColor(0.96, 0.92, 0.84, b.a)
  -- длинное название этажа ужимается в плашку, а не уходит на вторую строку
  local tw = f:getWidth(b.sub)
  local k = math.min(1, (A.W - 60 - 28) / tw)
  lg.print(b.sub, A.W / 2 - tw * k / 2, b.y + 33 - f:getHeight() * k / 2, 0, k, k)
end

---------------------------------------------------------------- экран «что это за карта»
-- V.info = { card = c, r = row, c = col } | { item = it } | { hero = true }
-- Разметка как в «анатомии карты»: выноски к частям карты, теги и пара коротких строк.
-- цвета строк, как в описаниях предметов Diablo
local CW_ = { 0.93, 0.91, 0.86 }   -- обычное свойство
local CB_ = { 0.5, 0.62, 1 }       -- польза / магия
local CR_ = { 0.95, 0.38, 0.32 }   -- вред
local CG_ = { 0.86, 0.72, 0.42 }   -- пояснение
local CS_ = { 0.6, 0.58, 0.55 }    -- служебное
-- цвета редкости как в ММО: зелёный, синий, фиолетовый, оранжевый
local RARITY_COL = { common = { 0.3, 0.85, 0.3 }, rare = { 0.3, 0.6, 1.0 }, epic = { 0.72, 0.4, 1.0 }, legendary = { 1.0, 0.55, 0.1 } }
local RARITY_NAME = { common = "Необычный предмет", rare = "Редкий предмет", epic = "Эпический предмет", legendary = "Легендарный предмет" }
local ZONE_SHORT = { front = "Атакует прямо", left = "Атакует влево-вниз", right = "Атакует вправо-вниз",
  frontleft = "Атакует прямо и влево", frontright = "Атакует прямо и вправо",
  fan = "Атакует прямо и наискосок", lunge = "Атакует через ряд" }

-- склонение: 1 трофей, 2 трофея, 5 трофеев
local function plural(n, one, few, many)
  local m10, m100 = n % 10, n % 100
  if m10 == 1 and m100 ~= 11 then return one end
  if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14) then return few end
  return many
end
local function trophies(n) return n .. " " .. plural(n, "трофей", "трофея", "трофеев") end

-- Описание в духе Diablo: имя, тип, свойства короткими строками
-- (польза синим, вред красным, база белым), пояснение серым в конце.
-- Выноски только называют части карты, без чисел — числа видны на самой карте.
function V.infoSpec(info)
  local s = V.s
  local w, h, T, B = D.CW, D.CH, D.TOP, D.BOT
  local P = {
    value = { -w / 2 + 9, -h / 2 + T / 2 + 2 }, corner = { w / 2 - 7, -h / 2 + T / 2 + 2 },
    swords = { w / 2 - 6, h / 2 - B - 12 }, arrows = { -26, h / 2 - B - 11 },
  }
  local sp = { call = {}, lines = {}, titleCol = CW_ }
  local function call(at, text, side) sp.call[#sp.call + 1] = { at = at, text = text, side = side or (at[1] < 0 and "L" or "R") } end
  local function line(t, col) sp.lines[#sp.lines + 1] = { t, col or CW_ } end
  local function gap() sp.lines[#sp.lines + 1] = { "", CW_, gap = true } end
  local RAR = RARITY_NAME
  -- строки предмета: эффекты, уникальность, набор и его бонусы
  local function itemLines(id)
    local def = G.Items.list[id]
    for l in (def.desc .. "\n"):gmatch("([^\n]*)\n") do line(l, def.cursed and CR_ or CB_) end
    if def.unique then line("Уникальный: второй не выпадет", CS_) end
    if def.set then
      local st, cnt = G.Items.sets[def.set], G.setCount(s, def.set)
      gap()
      line(setHint(id), CG_)
      for _, b in ipairs(st.bonuses) do line(b.need .. " предмета: " .. b.desc, cnt >= b.need and CB_ or CS_) end
    end
  end

  if info.hero then
    local hh = s.hero
    local p = G.Heroes.powers[hh.power]
    sp.title, sp.titleCol, sp.type = G.Heroes.list[s.heroId].name, CG_, "Герой"
    call(P.value, "Здоровье")
    if hh.armor > 0 then call(P.corner, "Броня") end
    line("Броня принимает удары первой", CS_)
    line("Своего урона нет", CS_)
    gap()
    line("Умение: " .. p.name, CB_)
    line("Стоимость: " .. G.powerCost(s) .. " маны")
    line(p.desc, CS_)
    local stList = { "poison", "blind", "powerless", "chill", "stealth", "guard" }
    for k in pairs(G.STATUSES) do stList[#stList + 1] = k end
    for _, k in ipairs(stList) do
      if (hh.st[k] or 0) > 0 then
        gap()
        local good = k == "stealth" or k == "guard" or (G.STATUSES[k] and G.STATUSES[k].good)
        line(statusNames[k] .. ": " .. hh.st[k], good and CB_ or CR_)
        line(ST_INFO[k], CS_)
      end
    end
    line("При 0 здоровья забег окончен", CS_)
    return sp
  end
  if info.item then
    local def = G.Items.list[info.item.id]
    sp.title = def.name .. (info.item.n > 1 and (" ×" .. info.item.n) or "")
    sp.titleCol = def.cursed and A.colors.cursed or RARITY_COL[def.rarity]
    sp.type = def.cursed and "Проклятие" or RAR[def.rarity]
    itemLines(info.item.id)
    return sp
  end

  local card = info.card
  local k = card.kind
  local blind = (V.disp.st.blind or 0) > 0
  if k == "enemy" then
    local def = G.Enemies.list[card.id]
    local v = card.v
    sp.title, sp.titleCol = def.name, CR_
    if blind then
      sp.title, sp.type = "???", "Монстр"
      call(P.value, "Сила скрыта")
      line(ST_INFO.blind, CS_)
      return sp
    end
    sp.type = card.zone == "passive" and "Монстр · мирный" or "Монстр · агрессивный"
    call(P.value, "Сила: урон")
    line("Атака героя: −" .. v .. " брони и здоровья", CR_)
    if card.zone ~= "passive" then
      line("Атака монстра: −" .. v, CR_)
    end
    if card.status then
      call(P.corner, statusNames[card.status])
      line("Удар накладывает: " .. statusNames[card.status] .. " +" .. v, CR_)
    end
    if def.steal then line("Атака монстра: −" .. (2 * v) .. " золота вместо здоровья", CR_) end
    if def.burn then line("Атака монстра сжигает " .. def.burn .. " маны", CR_) end
    if def.grow then line("Пока виден, каждые 2 хода сила +1 (до +4)", CR_) end
    if def.mirror then line("Зеркальный: урон умений отражается в героя", CR_) end
    if def.desc then for l in (def.desc .. "\n"):gmatch("([^\n]*)\n") do if l ~= "" then line(l, CR_) end end end
    line("+" .. trophies(v) .. " за победу", CB_)
    if def.reward == "maxhp" then line("+1 к макс. здоровью за победу", CB_) end
    local tr = def.leaves == "puddle" and "Ядовитая лужа" or (def.leaves and G.TRACES[def.leaves] and G.TRACES[def.leaves].name) or nil
    if tr and card.zone ~= "passive" then line("После удара оставляет: " .. tr, CS_) end
    if card.status then gap(); line(ST_INFO[card.status], CS_) end
  elseif k == "boss" then
    sp.title, sp.titleCol, sp.type = card.name, RARITY_COL.legendary, "Босс"
    if card.v <= 0 then
      sp.title, sp.type = "Сокровища босса", card.name .. " повержен"
      line("Повержен: подойти и забрать награду", CB_)
    else
      line("Атака героя: −" .. card.v .. " брони и здоровья", CR_)
      line("Обойти нельзя", CR_)
      line("Умения и предметы ранят и могут добить", CS_)
    end
    if card.v > 0 then
      for _, b in ipairs(G.Enemies.bosses) do if b.id == card.id and b.desc then line(b.desc, CS_) end end
    end
  elseif k == "shrine" then
    local shn = G.Seasons.season(s.season).shrine
    sp.title, sp.titleCol, sp.type = shn and shn.name or "Портал", { 0.4, 0.22, 0.66 }, "Выход с этажа"
    line("Переход на следующий этаж", CB_)
    line("Благословение на выбор", CB_)
  elseif k == "trace" then
    local t = G.TRACES[card.id]
    sp.title = t.name
    sp.type = (t.fx and t.fx ~= "trophy") and "Ловушка" or "Останки"
    if t.fx == "dmg" then call(P.value, "Урон"); line("−" .. card.v .. " брони и здоровья", CR_)
    elseif t.fx == "trophy" then call(P.value, "Трофеи"); line("+" .. trophies(card.v), CB_); line("Трофеи тратятся в Сундуке трофеев", CS_)
    elseif t.apply then line(t.desc, G.traceHarmful(t) and CR_ or CB_)
    elseif t.fx == "slide" then line(t.desc, CB_); line("Если впереди есть карта — сразу шаг на неё, выбора нет", CS_)
    elseif t.fx then call(P.value, statusNames[t.fx]); line(statusNames[t.fx] .. " +" .. card.v, (G.STATUSES[t.fx] and G.STATUSES[t.fx].good) and CB_ or CR_); line(ST_INFO[t.fx], CS_)
    else line("Ничего не даёт", CS_) end
  elseif k == "toxin" then
    sp.title, sp.type = "Ядовитая лужа", "Ловушка"
    call(P.value, "Яд")
    line("Яд +" .. G.pickValue(V.s, card), CR_)
    line(ST_INFO.poison, CS_)
  elseif k == "potion" then
    sp.title, sp.type = "Зелье здоровья", "Припас"; call(P.value, "Лечение")
    line("+" .. G.pickValue(V.s, card) .. " к здоровью", CB_); line("Не выше максимума", CS_)
  elseif k == "heart" then
    sp.title, sp.type = "Сердце", "Припас"; call(P.value, "Макс. здоровье")
    line("+" .. G.pickValue(V.s, card) .. " к максимуму здоровья", CB_)
  elseif k == "mana" then
    sp.title, sp.type = "Зелье маны", "Припас"; call(P.value, "Мана")
    line("+" .. G.pickValue(V.s, card) .. " маны", CB_); line("Мана копится для умения героя", CS_)
  elseif k == "shield" then
    sp.title, sp.type = "Щит", "Припас"; call(P.value, "Броня")
    line("Броня становится " .. G.pickValue(V.s, card), CB_); line("Старая броня не суммируется", CS_)
  elseif k == "gold" then
    sp.title, sp.type = "Золото", "Припас"; call(P.value, "Золото")
    line("+" .. G.pickValue(V.s, card) .. " золота", CB_); line("Тратится у Торговца", CS_)
  elseif k == "blade" then
    sp.title, sp.type = "Клинок", "Припас"; call(P.value, "Урон")
    line(G.pickValue(V.s, card) .. " урона всем видимым монстрам", CB_)
  elseif k == "item" then
    local def = G.Items.list[card.id]
    sp.title, sp.titleCol = def.name, RARITY_COL[def.rarity] or CW_
    sp.type = RAR[def.rarity]
    itemLines(card.id)
  elseif k == "chest" then
    sp.title, sp.titleCol, sp.type = "Сундук", CG_, "Находка"
    line("Награда на выбор: 1 из 3", CB_)
  elseif k == "merchant" then
    sp.title, sp.titleCol, sp.type = "Торговец", CG_, "Находка"
    line("Продаёт предметы за золото", CB_); line("Лечит за золото", CB_)
  elseif k == "trophy_chest" then
    sp.title, sp.titleCol, sp.type = "Сундук трофеев", CG_, "Находка"
    line("Редкие предметы за трофеи", CB_)
  elseif k == "curse_chest" then
    sp.title, sp.titleCol, sp.type = "Проклятый сундук", A.colors.cursed, "Находка"
    line("Редкий предмет", CB_)
    line("Плата: проклятие или −5 здоровья", CR_)
  elseif G.CARD_KINDS[k] then
    -- свой вид карты сезонного пака: описание построчно
    local ck = G.CARD_KINDS[k]
    local CATN = { supply = "Припас", find = "Находка", hazard = "Ловушка", item = "Предмет", remains = "Останки" }
    sp.title, sp.titleCol, sp.type = ck.name, ck.cat == "hazard" and CR_ or CG_, CATN[ck.cat or "find"] or "Находка"
    local d = ck.desc and ck.desc(card) or ""
    for l in (d .. "\n"):gmatch("([^\n]*)\n") do if l ~= "" then line(l, ck.cat == "hazard" and CR_ or CB_) end end
  else return nil end
  return sp
end

-- выноска: дуга окружности от подписи к детали карты
local function sketchLine(x1, y1, x2, y2, dir, up)
  local dx, dy = x2 - x1, y2 - y1
  local L = math.sqrt(dx * dx + dy * dy)
  if L < 1 then return end
  local nx, ny = -dy / L, dx / L -- нормаль к хорде
  local bulge = up and -1 or 1
  if ny * bulge < 0 then nx, ny = -nx, -ny end -- выпуклость вверх/вниз
  local sag = math.max(10, L * 0.28)
  local R = (L * L / 4 + sag * sag) / (2 * sag)
  local mx, my = (x1 + x2) / 2, (y1 + y2) / 2
  local ccx, ccy = mx - nx * (R - sag), my - ny * (R - sag)
  local a1 = math.atan2(y1 - ccy, x1 - ccx)
  local a2 = math.atan2(y2 - ccy, x2 - ccx)
  local da = a2 - a1
  if da > math.pi then da = da - 2 * math.pi elseif da < -math.pi then da = da + 2 * math.pi end
  local pts = {}
  local N = 40
  for i = 0, N do
    local an = a1 + da * i / N
    pts[#pts + 1] = ccx + R * math.cos(an)
    pts[#pts + 1] = ccy + R * math.sin(an)
  end
  -- наконечник по касательной в конце дуги
  -- направление наконечника: по хорде последнего участка дуги длиной ~12px
  local back = math.max(1, math.floor(N * math.min(0.5, 12 / (math.abs(da) * R))))
  local bx, by = pts[(N - back) * 2 + 1], pts[(N - back) * 2 + 2]
  local ang = math.atan2(y2 - by, x2 - bx)
  local HL, HW = 13, 6
  local cx2, sy2 = math.cos(ang), math.sin(ang)
  local baseX, baseY = x2 - cx2 * HL, y2 - sy2 * HL
  -- линия заканчивается у основания наконечника
  local cut = {}
  for i = 1, (N - back) * 2 + 2 do cut[i] = pts[i] end
  cut[#cut + 1] = baseX; cut[#cut + 1] = baseY
  lg.setLineJoin("bevel")
  lg.setLineStyle("smooth")
  lg.setColor(0.96, 0.47, 0.1)
  lg.setLineWidth(3)
  lg.line(cut)
  lg.polygon("fill", x2, y2, baseX - sy2 * HW, baseY + cx2 * HW, baseX + sy2 * HW, baseY - cx2 * HW)
end

-- список предметов: иконка, имя цветом редкости, короткое описание; ниже — наборы.
-- Длинный список прокручивается перетаскиванием (V.invScroll).
V.invScroll = 0
local function invContentHeight()
  local nf, df = A.fonts.ui16b, A.fonts.ui14
  local tw = A.W - 120
  local h = 0
  for _, it in ipairs(V.s.items) do
    local def = G.Items.list[it.id]
    local _, wrap = df:getWrap(def.desc, tw)
    h = h + math.max(52, nf:getHeight() + (#wrap + (def.set and 1 or 0)) * df:getHeight() + 14) + 8
  end
  local sets = {}
  for _, id in ipairs(G.Items.setOrder) do if G.setCount(V.s, id) > 0 then sets[#sets + 1] = id end end
  if #sets > 0 then h = h + 50 + df:getHeight() + 12 + #sets * 70 end
  return h
end
function V.invMaxScroll()
  return math.max(0, invContentHeight() - (A.H - 132 - 90))
end

local function drawInventory()
  lg.setColor(0.03, 0.025, 0.04, 0.94)
  lg.rectangle("fill", 0, 0, A.W, A.H)
  local items = V.s.items
  local nf, df = A.fonts.ui16b, A.fonts.ui14
  local tw = A.W - 120
  V.invScroll = math.max(0, math.min(V.invScroll, V.invMaxScroll()))
  -- ножницы в экранных координатах: через текущее преобразование (сдвиг полей и масштаб в браузере)
  local osx, osy, osw, osh = lg.getScissor()
  local x1, y1 = lg.transformPoint(0, 120)
  local x2, y2 = lg.transformPoint(A.W, A.H - 80)
  lg.intersectScissor(x1, y1, x2 - x1, y2 - y1)
  local y = 132 - V.invScroll
  if #items == 0 then
    lg.setFont(df); lg.setColor(CS_[1], CS_[2], CS_[3])
    lg.printf("Пока ничего нет", 0, y + 10, A.W, "center")
  end
  for _, it in ipairs(items) do
    local def = G.Items.list[it.id]
    local col = def.cursed and A.colors.cursed or RARITY_COL[def.rarity] or CW_
    local _, wrap = df:getWrap(def.desc, tw)
    local rh = math.max(52, nf:getHeight() + (#wrap + (def.set and 1 or 0)) * df:getHeight() + 14)
    local c = D.itemColor(it.id)
    lg.setColor(c[1], c[2], c[3], 0.22)
    lg.circle("fill", 52, y + 24, 22)
    lg.setLineWidth(2)
    lg.setColor(col[1], col[2], col[3], 0.8)
    lg.circle("line", 52, y + 24, 22)
    D.itemIcon(it.id, 52, y + 24, 38)
    lg.setFont(nf)
    lg.setColor(col[1], col[2], col[3])
    lg.print(def.name, 90, y + 2)
    if it.n > 1 then
      lg.setColor(0.95, 0.78, 0.4)
      lg.circle("fill", 70, y + 42, 10)
      lg.setFont(A.fonts.ui12)
      lg.setColor(0.1, 0.07, 0.05)
      lg.printf(tostring(it.n), 60, y + 34, 20, "center")
      lg.setFont(nf)
      lg.setColor(0.95, 0.78, 0.4)
      lg.print("×" .. it.n, 90 + nf:getWidth(def.name) + 10, y + 2)
    end
    lg.setFont(df)
    lg.setColor(def.cursed and CR_[1] or 0.8, def.cursed and CR_[2] or 0.77, def.cursed and CR_[3] or 0.72)
    lg.printf(def.desc, 90, y + 4 + nf:getHeight(), tw)
    if def.set then
      lg.setColor(0.95, 0.85, 0.5, 0.85)
      lg.print(setHint(it.id), 90, y + 4 + nf:getHeight() + #wrap * df:getHeight())
    end
    y = y + rh + 8
  end
  -- наборы: сколько собрано и какие бонусы действуют
  local sets = {}
  for _, id in ipairs(G.Items.setOrder) do if G.setCount(V.s, id) > 0 then sets[#sets + 1] = id end end
  if #sets > 0 then
    y = y + 10
    lg.setFont(A.fonts.px14 or nf)
    lg.setColor(CG_[1], CG_[2], CG_[3])
    lg.printf("Наборы", 0, y, A.W, "center")
    y = y + 34
    lg.setFont(df); lg.setColor(CS_[1], CS_[2], CS_[3])
    lg.printf("Разные предметы одного набора дают бонусы", 0, y, A.W, "center")
    y = y + df:getHeight() + 12
    for _, id in ipairs(sets) do
      local st = G.Items.sets[id]
      local cnt = G.setCount(V.s, id)
      lg.setFont(nf)
      lg.setColor(0.95, 0.85, 0.5)
      lg.print("«" .. st.name .. "»  " .. cnt .. " / 4", 40, y)
      y = y + nf:getHeight() + 2
      lg.setFont(df)
      for _, b in ipairs(st.bonuses) do
        local on = cnt >= b.need
        if on then lg.setColor(CB_[1], CB_[2], CB_[3]) else lg.setColor(0.5, 0.48, 0.45) end
        lg.print(b.need .. " предмета: " .. b.desc, 56, y)
        y = y + df:getHeight() + 2
      end
      y = y + 12
    end
  end
  if osx then lg.setScissor(osx, osy, osw, osh) else lg.setScissor() end
  -- шапка поверх прокрутки
  lg.setColor(0.03, 0.025, 0.04, 1)
  lg.rectangle("fill", 0, 0, A.W, 120)
  lg.setFont(A.fonts.px20)
  lg.setColor(CG_[1], CG_[2], CG_[3])
  lg.printf("Предметы", 0, 70, A.W, "center")
  lg.setColor(CG_[1], CG_[2], CG_[3], 0.45)
  lg.setLineWidth(1)
  lg.line(A.W / 2 - 90, 112, A.W / 2 + 90, 112)
  if V.invMaxScroll() > 0 then
    -- полоса прокрутки
    local top, hgt = 132, A.H - 132 - 90
    local frac = hgt / (hgt + V.invMaxScroll())
    local bh = math.max(30, hgt * frac)
    local by = top + (hgt - bh) * (V.invScroll / V.invMaxScroll())
    lg.setColor(0.85, 0.75, 0.58, 0.35)
    lg.rectangle("fill", A.W - 10, by, 4, bh, 2, 2)
  end
  lg.setFont(A.fonts.ui14)
  lg.setColor(0.7, 0.66, 0.6, 0.8)
  lg.printf("Нажми, чтобы закрыть · листай пальцем", 0, A.H - 60, A.W, "center")end

function V.drawInfo()
  local info = V.info
  if not info then return end
  if info.inv then drawInventory(); return end
  local sp = V.infoSpec(info)
  if not sp then V.info = nil; return end
  lg.setColor(0.03, 0.025, 0.04, 0.9)
  lg.rectangle("fill", 0, 0, A.W, A.H)
  local cx, cy = A.W / 2, 270
  local wide = info.card and (info.card.kind == "boss" or info.card.kind == "shrine")
  local sc = wide and 1.05 or 1.55
  if info.hero then
    D.hero({ x = cx, y = cy, sx = sc, sy = sc, hp = V.disp.hp, maxHp = V.disp.maxHp, armor = V.disp.armor, st = V.disp.st }, sp.title, V.s.heroId)
  elseif info.item then
    D.itemIcon(info.item.id, cx, cy, 150)
  else
    D.card(info.card, { x = cx, y = cy, sx = sc, sy = sc, a = 1, blind = (V.disp.st.blind or 0) > 0 })
  end
  -- выноски: подпись сбоку, тонкая линия к части карты
  local f = A.fonts.ui16b
  local cardHalf = (wide and (D.CW * 3 + 2 * D.GAP) or D.CW) * sc / 2
  local placed = { L = {}, R = {} }
  table.sort(sp.call, function(a, b) return a.at[2] < b.at[2] end)
  for _, c in ipairs(sp.call) do
    local ax, ay = cx + c.at[1] * sc, cy + c.at[2] * sc
    local colW = cx - cardHalf - 26
    local _, wrap = f:getWrap(c.text, colW)
    local th = #wrap * f:getHeight()
    local ty = ay - th / 2
    -- верхние подписи поднимаем над деталью, чтобы дуга не была куцей
    if ay < cy - 40 then
      ty = math.max(70, ay - th - 22)
      -- стрелка сверху упирается в верх значка, а не в его бок
      ay = ay - 11
      ax = ax + (c.side == "L" and 7 or -7)
    end
    for _, p in ipairs(placed[c.side]) do if ty < p + 6 then ty = p + 6 end end
    placed[c.side][#placed[c.side] + 1] = ty + th
    local tx = c.side == "L" and 12 or (cx + cardHalf + 14)
    local ly = ty + th / 2
    local ex = c.side == "L" and (12 + colW + 4) or (tx - 4)
    sketchLine(ex, ly, ax, ay, c.side == "L" and 1 or -1, ay <= cy)
    lg.setFont(f)
    lg.setColor(0.97, 0.93, 0.85)
    lg.printf(c.text, tx, ty, colW, c.side == "L" and "right" or "left")
  end
  -- описание в духе Diablo: имя цветом, строка типа, разделитель, свойства по строке
  local y = cy + D.CH * (wide and 1.05 or 1.55) / 2 + 22
  lg.setFont(A.fonts.px20)
  local tc = sp.titleCol or CW_
  lg.setColor(tc[1], tc[2], tc[3])
  lg.printf(sp.title, 20, y, A.W - 40, "center")
  local _, tw = A.fonts.px20:getWrap(sp.title, A.W - 40)
  y = y + 38 + (#tw - 1) * A.fonts.px20:getHeight()
  if sp.type then
    lg.setFont(A.fonts.ui14)
    lg.setColor(CS_[1], CS_[2], CS_[3])
    lg.printf(sp.type, 20, y, A.W - 40, "center")
    y = y + 24
  end
  lg.setColor(CG_[1], CG_[2], CG_[3], #sp.lines > 0 and 0.45 or 0)
  lg.setLineWidth(1)
  lg.line(cx - 90, y + 4, cx + 90, y + 4)
  y = y + 16
  local lf = A.fonts.ui16b
  lg.setFont(lf)
  for _, l in ipairs(sp.lines) do
    if l.gap then y = y + 8 else
    local c = l[2]
    lg.setColor(c[1], c[2], c[3])
    local _, wrap = lf:getWrap(l[1], A.W - 90)
    lg.printf(l[1], 45, y, A.W - 90, "center")
    y = y + #wrap * lf:getHeight() + 5
    end
  end
  lg.setFont(A.fonts.ui14)
  lg.setColor(0.7, 0.66, 0.6, 0.8)
  lg.printf("Нажми, чтобы закрыть", 0, A.H - 60, A.W, "center")
end

function V.drawTooltips(mx, my)
  do return end -- подсказки при наведении отключены
  if V.busy() or V.s.pending or V.dragging then return end
  local it = mx and V.itemAt(mx, my)
  if it then
    local def = G.Items.list[it.it.id]
    local rar = def.cursed and "Проклятие" or ({ common = "Необычный", rare = "Редкий", epic = "Эпический", legendary = "Легендарный" })[def.rarity]
    drawTooltip(def.name .. (it.it.n > 1 and (" ×" .. it.it.n) or ""), rar .. ". " .. def.desc:gsub("\n", ". "), it.x + it.w / 2, it.y)
    return
  end
  if mx and my < 865 then
    local card, r, c = V.cardAt(mx, my)
    if card and card.kind ~= "path" and r <= G.visibleRows(V.s) then
      local t, d = V.tooltipFor(card)
      if t and (V.disp.st.blind or 0) > 0 and card.kind == "enemy" then t, d = "???", "Вы ослеплены." end
      if t then
        -- для соседних клеток — точный итог шага
        if r == 1 and math.abs(c - V.s.hero.col) <= 1 then
          local pv = V.previewFor(c)
          if pv and pv.hp then
            local o
            if pv.dead then o = "смерть"
            elseif pv.hp < 0 then o = pv.hp .. " HP"
            elseif pv.hp > 0 then o = "+" .. pv.hp .. " HP"
            else o = "HP не изменится" end
            if pv.armor and pv.armor ~= 0 and not pv.dead then o = o .. ", броня " .. (pv.armor > 0 and "+" or "") .. pv.armor end
            d = d .. "\n\nШагнёшь сюда — итог хода вместе с ударами врагов: " .. o .. "."
          end
        end
        local x, y = V.slotPos(card, r, c)
        drawTooltip(t, d, x, y - CH / 2)
      end
    end
  end
end

return V
