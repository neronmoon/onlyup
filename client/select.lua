-- Выбор перед забегом — как ход в забеге: внизу карта героя (игровой размер), выше ряд карт-вариантов.
-- Героя перетаскивают на карту (как ход) — выбор; тап по карте показывает описание, второй тап — выбор.
-- После выбора герой шагает на карту, ряд уезжает вниз, сверху приходит следующий ряд.
-- Шаги: Сезон → Уровень → Сложность → Умение → Ритуал → «В путь» (герой выбирается в главном меню).
-- Передумать: значки выборов вверху (тап — к шагу), «‹ Сменить …» внизу, системная «Назад».
local A = require("client.assets")
local D = require("client.draw")
local G = require("core.game")
local M = require("core.meta")
local SND = require("client.sfx")
local PL = require("client.platform")
local S = G.Seasons

local SEL = {}
local lg = love.graphics
local app, MU

function SEL.init(a, mu) app, MU = a, mu end

local function inRect(x, y, r) return r and x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] end
local function textC(txt, x, y, w, font, col, a)
  lg.setFont(font)
  lg.setColor(0, 0, 0, 0.45 * (a or 1))
  lg.printf(txt, x + 1, y + 2, w, "center")
  lg.setColor(col[1], col[2], col[3], a or 1)
  lg.printf(txt, x, y, w, "center")
end

-- открытые сезоны (список с сервера или встроенный)
function SEL.openSeasons()
  local out = {}
  local open = app.openSeasons or S.defaultOpen
  for _, id in ipairs(S.order) do if open[id] or id == "dungeon" then out[#out + 1] = id end end
  return out
end

local STEP_TITLE = { hero = "Герой", season = "Сезон", level = "Уровень", diff = "Сложность", power = "Умение", ritual = "Ритуал", go = "В путь" }
local STEP_HINT = {
  hero = "Свой запас здоровья, предмет на старте и умения.",
  ritual = "Сделка перед забегом за пепел: бонус вместе с ценой.",
  go = "Всё выбрано. Герой на портал — забег начнётся.",
  season = "Сезон — тема башен: свои монстры, предметы и вещи для Комнаты.",
  level = "Уровень — одна башня сезона. Финальный босс уровня даёт вещи для Комнаты.",
  diff = "Сложнее — больше монстров и злее боссы, зато вещи для Комнаты чаще редкие и золотые.",
  power = "Умение — кнопка в правом нижнем углу забега. Мана копится от зелий маны и убийств.",
}
local BACK_LABEL = { hero = "‹ Сменить героя", season = "‹ Сменить сезон", level = "‹ Сменить уровень", diff = "‹ Сменить сложность", power = "‹ Сменить умение", ritual = "‹ Сменить ритуал" }
local TRANS_T = 0.34

local function hero() return app.heroes[app.heroIdx] end
local function firstRun() return (app.profile.runs or 0) == 0 and not app.allOpen end

-- значения по умолчанию и проверка, что выбор ещё допустим
local function normalize()
  local seasons = SEL.openSeasons()
  local okS = false
  for _, id in ipairs(seasons) do if id == app.season then okS = true end end
  if not okS then app.season = "dungeon" end
  local lv = S.list[app.season].levels
  local okL = false
  for _, id in ipairs(lv) do if id == app.tower then okL = true end end
  if not okL then app.tower = lv[1] end
  local L = S.level(app.tower)
  local open = L.diffs and M.diffOpen(app.profile, app.tower) or 1
  if app.allOpen and L.diffs then open = #S.DIFFS end
  app.diff = math.max(1, math.min(app.diff or 1, open))
  return seasons, lv, open
end

function SEL.steps()
  if firstRun() then app.season, app.tower, app.diff = "dungeon", "tower", 1; return { "power", "go" } end
  local seasons, lv, open = normalize()
  local st = {}
  if #seasons > 1 then st[#st + 1] = "season" end
  if #lv > 1 then st[#st + 1] = "level" end
  if open > 1 then st[#st + 1] = "diff" end
  st[#st + 1] = "power"
  st[#st + 1] = "ritual"
  st[#st + 1] = "go"
  return st
end

function SEL.open()
  local steps = SEL.steps()
  app.sel = { steps = steps, i = 1, pos = 1, target = 1, t0 = love.timer.getTime() }
  app.sel.choose = function(i) SEL._choose(i) end
  SEL.focusCurrent()
  app.scene = "setup"
  app.dirty = true
end

local function curStep() return app.sel.steps[app.sel.i] end

-- карточки текущего шага: { id, title, sub, sprite, tint, locked, lock, note }
local BOSS_SPRITE = function(id)
  local b = D.S.boss and D.S.boss[id]
  if b then return b[1], b[2] end
  return "big_demon"
end
function SEL.cards(step)
  local p = app.profile
  local out = {}
  if step == "hero" then
    for i, hid in ipairs(app.heroes) do
      local hd = G.Heroes.list[hid]
      local op = M.heroUnlocked(p, hid) or app.allOpen
      out[#out + 1] = { id = i, title = hd.name, sub = hd.desc or hd.about or "", sprite = D.S.hero[hid] or "knight_m",
        note = "Здоровье " .. (hd.hp or "?") .. (hd.armor and hd.armor > 0 and ("  ·  Броня " .. hd.armor) or ""),
        locked = not op, lock = "Откроется на " .. (M.heroUnlockLevel(hid) or "?") .. "-м уровне профиля" }
    end
  elseif step == "ritual" then
    local ash = p.ash or 0
    out[#out + 1] = { id = false, title = "Без ритуала", sub = "", sprite = "skull", note = "Пепла: " .. ash }
    for _, r in ipairs(M.RITUALS) do
      out[#out + 1] = { id = r.id, title = r.name, sub = "+ " .. r.plus .. "\nЦена: " .. r.minus, sprite = ({ loot = "chest_full_open", greed = "coin", gift = "chest_mimic_open", omen = "flask_big_yellow", reroll = "bomb", glass = "flask_big_blue" })[r.id] or "skull", note = r.cost .. " пепла",
        locked = ash < r.cost, lock = "Нужно " .. r.cost .. " пепла, есть " .. ash }
    end
  elseif step == "go" then
    -- что выбрано, видно по значкам сверху — тут только портал
    out[#out + 1] = { id = 1, title = "В путь", sub = "", sprite = "portal" }
  elseif step == "season" then
    for _, id in ipairs(SEL.openSeasons()) do
      local sd = S.list[id]
      local spr, tint = BOSS_SPRITE(S.level(sd.levels[1]).final)
      out[#out + 1] = { id = id, title = sd.name, sub = sd.about or ("Уровней: " .. #sd.levels), sprite = sd.sprite or spr, tint = sd.tint or tint, bg = sd.bg }
    end
  elseif step == "level" then
    for _, id in ipairs(S.list[app.season].levels) do
      local L = S.level(id)
      local rec = p.towers and p.towers[id] or {}
      local spr, tint = BOSS_SPRITE(L.final)
      if not L.floors then spr, tint = "portal", nil end
      local wins = rec.wins or {}
      local cups = 0
      for d = 1, #S.DIFFS do if (wins[d] or 0) > 0 then cups = cups + 1 end end
      out[#out + 1] = { id = id, title = L.name, sub = L.about, sprite = L.sprite or spr, tint = L.tint or tint,
        note = "Рекорд: этаж " .. math.max(1, rec.best or 0) .. (L.floors and cups > 0 and ("  ·  пройдено сложностей: " .. cups) or ""),
        bg = L.bg }
    end
  elseif step == "diff" then
    local open = M.diffOpen(p, app.tower)
    if app.allOpen then open = #S.DIFFS end
    local DESC = {
      "Обычная башня. Монстры и боссы чуть мягче.",
      "Боссы +2, цены +25%, здоровье −2 на старте, усиленные монстры вдвое чаще. Вещи для Комнаты — редкие.",
      "Всё, что на Героической, и ещё: зелья слабее, проклятие на старте, монстры злее с 4-го этажа, финальный босс +5. Вещи — золотые.",
    }
    for d, x in ipairs(S.DIFFS) do
      out[#out + 1] = { id = d, title = x.name, sub = DESC[d], sprite = d == 1 and "skull" or (d == 2 and "big_zombie" or "big_demon"),
        tint = d == 3 and { 1, 0.75, 0.3 } or nil, locked = d > open, lock = "Откроется победой на сложности «" .. S.DIFFS[math.max(1, d - 1)].name .. "»" }
    end
  elseif step == "power" then
    local hd = G.Heroes.list[hero()]
    for i, pid in ipairs(hd.powers) do
      local pw = G.Heroes.powers[pid]
      out[#out + 1] = { id = i, title = pw.name, sub = pw.desc, note = pw.cost .. " маны", power = pid, tip = pw.tip }
    end
  end
  return out
end

local function chosenIndex(step, cards)
  local v
  if step == "season" then v = app.season elseif step == "level" then v = app.tower
  elseif step == "diff" then v = app.diff elseif step == "power" then v = app.powerIdx[hero()] or 1
  elseif step == "hero" then v = app.heroIdx elseif step == "ritual" then v = app.ritual or false
  elseif step == "go" then v = 1 end
  for i, c in ipairs(cards) do if c.id == v then return i end end
  return 1
end

-- лента начинается с первой карты слева: центр ленты не уходит дальше 2-й и n-1-й карты
function SEL.clampPos(p, n)
  if not p or n <= 3 then return p end
  return math.max(2, math.min(n - 1, p))
end

function SEL.focusCurrent()
  local cards = SEL.cards(curStep())
  local i = chosenIndex(curStep(), cards)
  local p = SEL.clampPos(i, #cards)
  app.sel.pos, app.sel.target = p, p
  app.sel.focus = i
  app.sel.cards = cards
end

local function chipText(step)
  if step == "hero" then return G.Heroes.list[hero()].name end
  if step == "ritual" then local r = app.ritual and M.RITUAL_BY_ID[app.ritual]; return r and r.name or "Без ритуала" end
  if step == "season" then return S.list[app.season].name end
  if step == "level" then return S.level(app.tower).name end
  if step == "diff" then return S.DIFFS[app.diff].name end
  if step == "power" then local hd = G.Heroes.list[hero()]; return G.Heroes.powers[hd.powers[app.powerIdx[hero()] or 1]].name end
end

-- выбрать карточку текущего шага и перейти дальше (на «В путь» — начать забег)
local function choose(idx, adv)
  local step = curStep()
  local c = app.sel.cards[idx]
  if not c then return end
  if c.locked then SND.play("click", 0.5, 0.7); app.sel.shake = love.timer.getTime(); return end
  if step == "season" then
    if app.season ~= c.id then app.season = c.id; app.tower = nil end
  elseif step == "level" then app.tower = c.id
  elseif step == "diff" then app.diff = c.id
  elseif step == "power" then app.powerIdx[hero()] = c.id
  elseif step == "hero" then app.heroIdx = c.id; app.carX = c.id
  elseif step == "ritual" then app.ritual = c.id or nil
  elseif step == "go" then app.sel.startAt = love.timer.getTime() + 0.22 end
  app.sel.target = idx
  app.sel.picked = { idx = idx, t = love.timer.getTime() }
  SND.play("click", 0.7, 1.2); PL.haptic("select")
  if adv and step ~= "go" then app.sel.advanceAt = love.timer.getTime() + 0.2 end
  app.dirty = true
end

SEL._choose = function(i) choose(i, true) end

local function goStep(i)
  -- шаги могли поменяться (другой сезон — другие уровни и сложности)
  local cur = curStep()
  local old = { step = cur, cards = app.sel.cards, pos = app.sel.pos, i = app.sel.i, rpos = #(app.sel.cards or {}) > 3 and SEL.clampPos(app.sel.pos, #app.sel.cards) or 0, hx = app.sel.flyX }
  app.sel.fly, app.sel.flyX, app.sel.back = nil, nil, nil
  app.sel.steps = SEL.steps()
  local n = #app.sel.steps
  if type(i) == "string" then
    for k, s in ipairs(app.sel.steps) do if s == i then i = k end end
    if type(i) == "string" then i = 1 end
  end
  app.sel.i = math.max(1, math.min(n, i))
  app.sel.advanceAt, app.sel.picked = nil, nil
  SEL.focusCurrent()
  if old.step and old.step ~= curStep() then
    old.dir = app.sel.i >= old.i and 1 or -1
    old.t0 = love.timer.getTime()
    app.sel.trans = old
  end
  app.dirty = true
end
SEL.goStep = goStep

function SEL.back()
  if not app.sel then app.scene = "menu"; return end
  if app.sel.i > 1 then goStep(app.sel.i - 1) else app.scene = "menu" end
  app.dirty = true
end

function SEL.update(dt)
  local s = app.sel
  if not s then return end
  if s.trans and love.timer.getTime() - s.trans.t0 > TRANS_T then s.trans = nil; app.dirty = true end
  if s.startAt and love.timer.getTime() >= s.startAt then s.startAt = nil; return "start" end
  if s.back and love.timer.getTime() - s.back.t0 > 0.25 then s.back = nil end
  if s.target and not s.swipe and #(s.cards or {}) > 3 then
    s.target = SEL.clampPos(s.target, #(s.cards or {}))
    local d = s.target - s.pos
    if math.abs(d) > 0.001 then s.pos = s.pos + d * math.min(1, dt * 11); app.dirty = true else s.pos = s.target end
  end
  if s.advanceAt and love.timer.getTime() >= s.advanceAt then
    s.advanceAt = nil
    local cur = curStep()
    app.sel.steps = SEL.steps()
    local k = 1
    for i, x in ipairs(app.sel.steps) do if x == cur then k = i end end
    goStep(k + 1)
  end
  if s.drag or s.advanceAt or s.trans or s.startAt or s.fly or s.back or s.picked and love.timer.getTime() - s.picked.t < 0.6 then app.dirty = true end
end
function SEL.animating()
  local s = app.sel
  return s and ((s.target and #(s.cards or {}) > 3 and math.abs(s.target - s.pos) > 0.001) or s.drag ~= nil or s.advanceAt ~= nil or s.swipe ~= nil or s.trans ~= nil or s.startAt ~= nil or s.fly ~= nil or s.back ~= nil
    or (s.picked and love.timer.getTime() - s.picked.t < 0.6)) or false
end

-- цвета фона для текущего выбора (сезон/уровень задают тип этажа)
function SEL.bg()
  local L = app.tower and S.level(app.tower)
  local b = L and L.biomes and G.Enemies.biomes[G.Enemies.biomeIdx[L.biomes[1]]]
  return b and b.bg
end

---------------------------------------------------------------- рисование
-- раскладка как в забеге: ряд выбора на месте первого ряда поля, герой — на своём месте
local CW, CH, GAP = D.CW, D.CH, D.GAP
local HERO_Y, RS = 765, 200
local ROW_Y = HERO_Y - RS
local STEP_W = CW + GAP
local CATS_OF = { season = "portal", level = "find", diff = "remains", power = "supply", ritual = "item", go = "portal" }

local function ease(x) x = math.max(0, math.min(1, x)); return 1 - (1 - x) ^ 3 end

-- карта шага в виде игровой карты (кэш по шагу и индексу — у карты должна быть постоянная таблица)
local function asCard(step, c, i)
  app.sel.cc = app.sel.cc or {}
  local key = step .. ":" .. i .. ":" .. tostring(c.title) .. ":" .. tostring(c.locked)
  local cc = app.sel.cc[key]
  if not cc then
    cc = { kind = "choice", id = step .. ":" .. tostring(c.id), title = c.title, sprite = (not c.power) and c.sprite or nil, tint = c.tint, power = c.power, locked = c.locked, cat = CATS_OF[step] }
    app.sel.cc[key] = cc
  end
  return cc
end

-- x карты i в ряду из n: до трёх — по местам дорожек, больше — лента со сдвигом
local function rowX(i, n, pos)
  if n <= 3 then return A.W / 2 + (i - (n + 1) / 2) * STEP_W end
  return A.W / 2 + (i - pos) * STEP_W
end
local function rowPos(s, n)
  if n <= 3 then return 0 end
  return SEL.clampPos(s.pos, n)
end

local function drawRow(step, cards, pos, y, a, live, t)
  local s = app.sel
  local n = #cards
  local chosen = chosenIndex(step, cards)
  for i, c in ipairs(cards) do
    local x = rowX(i, n, pos)
    if x > -CW and x < A.W + CW then
      local hover = live and s.drag and s.dragOver == i
      local lift = (live and (s.focus == i)) and -6 or 0
      D.card(asCard(step, c, i), { x = x, y = y + lift, a = a, hl = live and (hover or (i == chosen and step ~= "go" and not s.drag)) })
    end
  end
end

-- описание карты в фокусе — над рядом
local function drawInfo(step, c, a)
  if not c or step == "go" then return end
  local y = 330
  textC(c.title, 30, y, A.W - 60, A.fonts.ui22b, c.locked and { 0.65, 0.6, 0.65 } or { 1, 0.9, 0.7 }, a)
  lg.setFont(A.fonts.ui14)
  local tc = c.locked and { 1, 0.5, 0.45 } or A.colors.text
  lg.setColor(tc[1], tc[2], tc[3], a)
  lg.printf(c.locked and c.lock or (c.sub or ""), 40, y + 36, A.W - 80, "center")
  if c.note and not c.locked then
    local _, wr = A.fonts.ui14:getWrap(c.sub or "", A.W - 80)
    lg.setFont(A.fonts.ui14)
    lg.setColor(1, 0.8, 0.45, a)
    lg.printf(c.note, 40, y + 42 + #wr * A.fonts.ui14:getHeight(), A.W - 80, "center")
  end
end

local function heroPos(s, t)
  if s.drag then return s.drag.x, s.drag.y, s.drag.rot end
  if s.fly then
    local e = ease((t - s.fly.t0) / 0.18)
    return s.fly.x0 + (s.fly.x1 - s.fly.x0) * e, s.fly.y0 + (s.fly.y1 - s.fly.y0) * e, 0
  end
  if s.trans and s.trans.dir > 0 and s.trans.hx then
    local e = ease((t - s.trans.t0) / TRANS_T)
    return s.trans.hx + (A.W / 2 - s.trans.hx) * e, ROW_Y + RS * e, 0
  end
  if s.back then
    local e = ease((t - s.back.t0) / 0.25)
    return s.back.x + (A.W / 2 - s.back.x) * e, s.back.y + (HERO_Y - s.back.y) * e, 0
  end
  return A.W / 2, HERO_Y, 0
end

function SEL.draw()
  local s = app.sel
  if not s then SEL.open(); s = app.sel end
  local t = love.timer.getTime()
  local step = curStep()
  -- заголовок шага
  local ta = s.trans and ease((t - s.trans.t0) / TRANS_T) or 1
  textC(STEP_TITLE[step], 0, 20, A.W, A.fonts.px28, { 0.98, 0.84, 0.55 }, ta)
  -- пояснение шага — только в самом первом забеге (дальше всё видно по картам)
  if firstRun() and STEP_HINT[step] and step ~= "go" then
    lg.setFont(A.fonts.ui14)
    local dc = A.colors.dim
    lg.setColor(dc[1], dc[2], dc[3], ta)
    lg.printf(STEP_HINT[step], 40, 64, A.W - 80, "center")
  end
  -- значки сделанных выборов (тап — вернуться к шагу)
  s.chips = {}
  local items = { { "menu", G.Heroes.list[hero()].name } }
  for k = 1, s.i - 1 do if s.steps[k] ~= "go" then items[#items + 1] = { s.steps[k], chipText(s.steps[k]) } end end
  local f = A.fonts.ui14
  lg.setFont(f)
  local rows, row, rw = {}, {}, 0
  for _, it in ipairs(items) do
    local w = f:getWidth(it[2]) + 16
    if #row > 0 and rw + w + 10 > A.W - 24 then rows[#rows + 1] = { row, rw }; row, rw = {}, 0 end
    row[#row + 1] = { it, w }
    rw = rw + w + (#row > 1 and 10 or 0)
  end
  if #row > 0 then rows[#rows + 1] = { row, rw } end
  local cy = 130
  for _, rr in ipairs(rows) do
    local x = (A.W - rr[2]) / 2
    for _, e in ipairs(rr[1]) do
      local it, w = e[1], e[2]
      lg.setColor(0.2, 0.15, 0.11, 0.9)
      lg.rectangle("fill", x, cy - 14, w, 28, 14, 14)
      lg.setColor(1, 0.85, 0.55)
      lg.print(it[2], x + 8, cy - f:getHeight() / 2)
      s.chips[#s.chips + 1] = { it[1], { x, cy - 16, w, 32 } }
      x = x + w + 10
    end
    cy = cy + 34
  end
  -- ряд карт: при переходе старый уезжает вниз (вперёд) или вверх (назад), новый приходит
  local cards = s.cards
  if s.trans then
    local e = ease((t - s.trans.t0) / TRANS_T)
    local d = s.trans.dir
    local on = #s.trans.cards
    drawRow(s.trans.step, s.trans.cards, s.trans.rpos or 0, ROW_Y + d * RS * e, 1 - e, false, t)
    drawRow(step, cards, rowPos(s, #cards), ROW_Y - d * RS * (1 - e), e, true, t)
    drawInfo(step, cards[s.focus or 1], e * e * e)
  else
    drawRow(step, cards, rowPos(s, #cards), ROW_Y, 1, true, t)
    drawInfo(step, cards[s.focus or 1], 1)
  end
  -- точки ленты, если карт больше трёх
  if #cards > 3 then
    for i = 1, #cards do
      if i == (s.focus or 1) then lg.setColor(1, 0.8, 0.35) else lg.setColor(0.3, 0.26, 0.32) end
      lg.circle("fill", A.W / 2 + (i - (#cards + 1) / 2) * 16, ROW_Y - CH / 2 - 16, 3.5)
    end
  end
  -- герой
  local hx, hy, hr = heroPos(s, t)
  D.hero({ x = hx, y = hy, sx = 1, sy = 1, run = s.drag ~= nil or s.fly ~= nil, rot = hr }, G.Heroes.list[hero()].name, hero())
  s.heroRect = { A.W / 2 - CW / 2, HERO_Y - CH / 2, CW, CH }
  -- подсказка и возврат — под героем
  if not s.drag and firstRun() then
    lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
    lg.printf(step == "go" and "перетащите героя на портал" or "перетащите героя на карту  ·  тап — описание", 0, HERO_Y + CH / 2 + 8, A.W, "center")
  end
  local prev = s.steps[s.i - 1]
  local bl = prev and BACK_LABEL[prev] or "‹ Сменить героя"
  textC(bl, 0, HERO_Y + CH / 2 + 34, A.W, A.fonts.ui16b, { 0.88, 0.8, 0.98 })
  local bw = A.fonts.ui16b:getWidth(bl) + 40
  s.backRect = { (A.W - bw) / 2, HERO_Y + CH / 2 + 26, bw, 40 }
end

---------------------------------------------------------------- ввод
local function cardAt(vx, vy)
  local s = app.sel
  if vy < ROW_Y - CH / 2 - 10 or vy > ROW_Y + CH / 2 + 10 then return nil end
  local n = #s.cards
  local pos = rowPos(s, n)
  for i = 1, n do
    local x = rowX(i, n, pos)
    if math.abs(vx - x) <= CW / 2 + GAP / 2 then return i end
  end
end

local function busy(s) return s.trans or s.fly or s.startAt or s.advanceAt end

function SEL.press(vx, vy)
  local s = app.sel
  if not s or busy(s) then return end
  if s.heroRect and vx >= s.heroRect[1] and vx <= s.heroRect[1] + s.heroRect[3] and vy >= s.heroRect[2] and vy <= s.heroRect[2] + s.heroRect[4] then
    s.drag = { x = A.W / 2, y = HERO_Y, ox = vx - A.W / 2, oy = vy - HERO_Y, lx = vx, rot = 0 }
    s.back = nil
    return
  end
  for _, ch in ipairs(s.chips or {}) do
    if inRect(vx, vy, ch[2]) then
      if ch[1] == "menu" then app.scene = "menu" else goStep(ch[1]) end
      return
    end
  end
  if inRect(vx, vy, s.backRect) then SEL.back(); return end
  if vy > ROW_Y - CH / 2 - 10 and vy < ROW_Y + CH / 2 + 10 then
    s.swipe = { x0 = vx, dx = 0, p0 = s.pos, lx = vx, lt = love.timer.getTime(), v = 0 }
  end
end

function SEL.move(vx, vy)
  local s = app.sel
  if not s then return end
  if s.drag then
    local d = s.drag
    d.rot = math.max(-0.18, math.min(0.18, d.rot + (vx - d.lx) * 0.004))
    d.lx = vx
    d.x, d.y = vx - d.ox, vy - d.oy
    s.dragOver = cardAt(d.x, d.y)
    if s.dragOver then s.focus = s.dragOver end
    app.dirty = true
  elseif s.swipe then
    local sw, n = s.swipe, #s.cards
    sw.dx = vx - sw.x0
    if n > 3 then
      -- лента идёт за пальцем; за краем — с сопротивлением
      local p = sw.p0 - sw.dx / STEP_W
      if p < 1 then p = 1 - (1 - p) * 0.3 elseif p > n then p = n + (p - n) * 0.3 end
      s.pos = p
      s.focus = math.max(1, math.min(n, math.floor(p + 0.5)))
      local now = love.timer.getTime()
      local dt = math.max(1 / 240, now - sw.lt)
      sw.v = sw.v * 0.6 + ((vx - sw.lx) / dt) * 0.4
      sw.lx, sw.lt = vx, now
      s.target = nil
    end
    app.dirty = true
  end
end

-- выбор: герой шагает на карту, затем ряд уезжает
local function pick(i, fromX, fromY)
  local s = app.sel
  local c = s.cards[i]
  if not c then return end
  if c.locked then SND.play("click", 0.5, 0.7); s.shake = love.timer.getTime(); s.back = { x = fromX, y = fromY, t0 = love.timer.getTime() }; return end
  local x = rowX(i, #s.cards, rowPos(s, #s.cards))
  s.fly = { x0 = fromX, y0 = fromY, x1 = x, y1 = ROW_Y, t0 = love.timer.getTime() }
  s.flyX = x
  SND.play("whoosh", 0.5, 1.1)
  s.choose(i)
end

function SEL.release(vx, vy)
  local s = app.sel
  if not s then return end
  if s.drag then
    local d = s.drag
    s.drag = nil
    local i = s.dragOver
    s.dragOver = nil
    if i then pick(i, d.x, d.y)
    else s.back = { x = d.x, y = d.y, t0 = love.timer.getTime() } end
    app.dirty = true
    return
  end
  if s.swipe then
    local dx = vx - s.swipe.x0
    local n = #s.cards
    if n > 3 and math.abs(dx) > 10 then
      -- инерция: быстрый взмах уводит дальше, останавливаемся ровно на карте
      local v = (love.timer.getTime() - s.swipe.lt > 0.08) and 0 or s.swipe.v
      local p = s.pos - (v / STEP_W) * 0.22
      s.target = math.max(1, math.min(n, math.floor(p + 0.5)))
      if s.focus ~= s.target then SND.play("click", 0.4, 1.3) end
      s.focus = s.target
    elseif math.abs(dx) < 10 then
      local i = cardAt(vx, vy)
      if i then
        if s.focus == i then pick(i, A.W / 2, HERO_Y)
        else
          s.focus = i; SND.play("click", 0.5, 1.3)
          if n > 3 then s.target = i end   -- лента плавно подъезжает к карте
        end
      end
    end
    s.swipe = nil
    app.dirty = true
  end
end

return SEL
