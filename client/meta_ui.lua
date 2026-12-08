-- Экраны мета-прогрессии: меню, Путь славы, достижения, тосты, экран наград.
local A = require("client.assets")
local D = require("client.draw")
local V = require("client.view")
local FX = require("client.fx")
local G = require("core.game")
local M = require("core.meta")
local SND = require("client.sfx")

local MU = { toasts = {} }
local lg = love.graphics
local app

function MU.init(a) app = a end

local function inRect(x, y, r) return r and x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] end
MU.inRect = inRect

local function textC(txt, x, y, w, font, col, a)
  lg.setFont(font)
  lg.setColor(0, 0, 0, 0.45 * (a or 1))
  lg.printf(txt, x + 1, y + 2, w, "center")
  lg.setColor(col[1], col[2], col[3], a or 1)
  lg.printf(txt, x, y, w, "center")
end

-- Кнопки в духе карт. Главная — лист бумаги, как лицо карты: чернильная надпись, ромбы по краям.
-- Второстепенная (передан цвет) — тёмная, с тонкой двойной линией этого цвета.
local function diamond(x, y, r)
  lg.polygon("fill", x, y - r, x + r * 0.75, y, x, y + r, x - r * 0.75, y)
end
local function cta(x, y, w, h, label, col, font, enabled)
  local off = enabled == false
  font = font or A.fonts.px20
  lg.setFont(font)
  local ty = y + h / 2 - font:getHeight() / 2 - 1
  for i = 3, 0, -1 do
    lg.setColor(0, 0, 0, 0.12)
    lg.rectangle("fill", x - i, y + 5 - i, w + 2 * i, h + 2 * i, 9 + i, 9 + i)
  end
  if not col then
    lg.setColor(0.3, 0.24, 0.19)
    lg.rectangle("fill", x, y, w, h, 9, 9)
    lg.setColor(off and 0.6 or 0.9, off and 0.57 or 0.85, off and 0.52 or 0.74)
    lg.rectangle("fill", x + 1, y + 1, w - 2, h - 2, 8, 8)
    lg.setLineWidth(1)
    lg.setColor(0.64, 0.14, 0.12, off and 0.3 or 0.55)
    lg.rectangle("line", x + 5.5, y + 5.5, w - 11, h - 11, 5, 5)
    local tw = font:getWidth(label)
    lg.setColor(0.64, 0.14, 0.12, off and 0.4 or 1)
    diamond(x + w / 2 - tw / 2 - 22, y + h / 2, 5)
    diamond(x + w / 2 + tw / 2 + 22, y + h / 2, 5)
    lg.setColor(0.2, 0.12, 0.09, off and 0.45 or 1)
    lg.printf(label, x, ty, w, "center")
  else
    lg.setColor(0.08, 0.065, 0.075, 0.96)
    lg.rectangle("fill", x, y, w, h, 9, 9)
    lg.setLineWidth(1)
    lg.setColor(col[1] * 1.5, col[2] * 1.5, col[3] * 1.5, 0.8)
    lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1, 9, 9)
    lg.setColor(col[1] * 1.5, col[2] * 1.5, col[3] * 1.5, 0.35)
    lg.rectangle("line", x + 4.5, y + 4.5, w - 9, h - 9, 6, 6)
    lg.setColor(0.94, 0.89, 0.8, off and 0.5 or 1)
    lg.printf(label, x, ty, w, "center")
  end
  return { x, y, w, h }
end
MU.cta = cta

local function xpBar(x, y, w, h, p, xp, lvl)
  local need = M.xpFor(lvl)
  local r = h / 2
  lg.setColor(0.2, 0.15, 0.1, 0.9)
  lg.rectangle("fill", x, y, w, h, r, r)
  local fw = w * math.min(1, xp / need)
  if fw > 1 then
    lg.setColor(0.95, 0.72, 0.3)
    lg.rectangle("fill", x, y, math.max(fw, h), h, r, r)
  end
  lg.setFont(A.fonts.ui12)
  local f = A.fonts.ui12
  lg.setColor(0.75, 0.68, 0.58)
  lg.print(math.floor(xp) .. " / " .. need, x + w + 8, y + h / 2 - f:getHeight() / 2)
end

-- спрайт и подпись награды
local function rewardInfo(r)
  if not r then return nil end
  if r.hero then return "Герой: " .. G.Heroes.list[r.hero].name, D.S.hero[r.hero], true end
  if r.item then return G.Items.list[r.item].name, D.S.item[r.item] or "px_gem" end
end
MU.rewardInfo = rewardInfo

local function nextReward(p)
  for l = p.level + 1, M.TRACK_MAX do if M.TRACK[l] then return l, M.TRACK[l] end end
end

---------------------------------------------------------------- тосты
function MU.toast(title, sub, icon)
  MU.toasts[#MU.toasts + 1] = { title = title, sub = sub, icon = icon, t = 0 }
  SND.play("chime", 0.9, 1, 0)
  FX.burst("gold", A.W / 2, 90, 40, 120)
  FX.burst("magic", A.W / 2, 90, 20, 60)
end

function MU.update(dt)
  for i = #MU.toasts, 1, -1 do
    local t = MU.toasts[i]
    t.t = t.t + dt
    if t.t > 3 then table.remove(MU.toasts, i) end
  end
  if #MU.toasts > 0 then app.dirty = true end
  if MU.rw then MU.updateRewards(dt) end
end

function MU.animating() return #MU.toasts > 0 or (MU.rw and not MU.rw.done) end

function MU.drawToasts()
  for i, t in ipairs(MU.toasts) do
    if i > 2 then break end
    local k = t.t < 0.35 and (1 - (1 - t.t / 0.35) ^ 3) or (t.t > 2.6 and math.max(0, 1 - (t.t - 2.6) / 0.4) or 1)
    local y = -80 + (150 + (i - 1) * 76) * k
    local x, w, h = 50, A.W - 100, 64
    V.panel(x, y, w, h, 1, { 0.85, 0.65, 0.25 })
    if t.icon then D.icon(t.icon, x + 36, y + h / 2, 36) end
    lg.setFont(A.fonts.ui14)
    lg.setColor(1, 0.85, 0.5)
    lg.print(t.title, x + 70, y + 12)
    lg.setFont(A.fonts.ui16b)
    lg.setColor(A.colors.text)
    lg.print(t.sub, x + 70, y + 32)
  end
end

---------------------------------------------------------------- меню
function MU.drawMenu()
  local p = app.profile
  local t = love.timer.getTime()
  app.menuRects = {}
  textC("Глубины", 0, 26, A.W, A.fonts.px40, { 0.98, 0.84, 0.55 })
  -- звук вкл/выкл: просто значок
  local sx, sy = A.W - 56, 36
  lg.setColor(SND.muted and { 0.5, 0.45, 0.5 } or { 1, 0.85, 0.5 })
  lg.polygon("fill", sx + 6, sy + 12, sx + 11, sy + 12, sx + 17, sy + 6, sx + 17, sy + 26, sx + 11, sy + 20, sx + 6, sy + 20)
  if SND.muted then
    lg.setLineWidth(2); lg.setColor(0.95, 0.3, 0.25); lg.line(sx + 20, sy + 10, sx + 28, sy + 22); lg.line(sx + 28, sy + 10, sx + 20, sy + 22)
  else
    lg.setLineWidth(2)
    lg.arc("line", "open", sx + 17, sy + 16, 7, -0.8, 0.8, 12)
    lg.arc("line", "open", sx + 17, sy + 16, 12, -0.8, 0.8, 16)
  end
  app.soundRect = { sx - 4, sy - 4, 40, 40 }
  -- уровень профиля и Слава — одной строкой, без рамки
  local by = 100
  lg.setFont(A.fonts.ui16b)
  lg.setColor(1, 0.85, 0.5)
  local lv = "Уровень " .. p.level
  local lw = A.fonts.ui16b:getWidth(lv)
  local bw = 180
  local x0 = (A.W - (lw + 14 + bw + 70)) / 2
  lg.print(lv, x0, by - 2)
  xpBar(x0 + lw + 14, by + 4, bw, 8, p, p.xp, p.level)
  local nl, nr = nextReward(p)
  lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
  lg.printf(nr and ("Ур. " .. nl .. ": " .. (rewardInfo(nr))) or "Путь славы пройден!", 0, by + 22, A.W, "center")
  app.profileRect = { x0, by - 6, lw + 16 + bw, 46 }

  -- режим: Башня / Бесконечная — две вкладки текстом
  app.mode = app.mode or "tower"
  local tabs = { { "tower", "Башня" }, { "endless", "Бесконечная" } }
  app.modeRects = {}
  local tw2 = 150
  for i, tb in ipairs(tabs) do
    local cx = A.W / 2 + (i - 1.5) * (tw2 + 20)
    local sel = app.mode == tb[1]
    lg.setFont(A.fonts.ui16b)
    lg.setColor(sel and { 1, 0.88, 0.6 } or { 0.55, 0.5, 0.58 })
    lg.printf(tb[2], cx - tw2 / 2, 158, tw2, "center")
    if sel then
      lg.setColor(1, 0.8, 0.35, 0.9)
      lg.rectangle("fill", cx - 30, 184, 60, 3, 1.5, 1.5)
    end
    app.modeRects[i] = { cx - tw2 / 2, 148, tw2, 44, mode = tb[1] }
  end
  lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
  local rec = app.mode == "tower" and ("10 этажей, на 3, 6 и 9 — святилища · рекорд: этаж " .. math.max(1, p.bestLevel))
    or ("Этажи без конца · рекорд: этаж " .. math.max(1, p.bestEndless or 0))
  lg.printf(rec, 0, 196, A.W, "center")

  -- выбор героя: фигурки в ряд, без рамок
  local n = #app.heroes
  local step = 130
  local hy = 360
  for i, id in ipairs(app.heroes) do
    local open = M.heroUnlocked(p, id) or app.allOpen
    local sel = app.heroIdx == i
    local cx = A.W / 2 + (i - (n + 1) / 2) * step
    local base = D.S.hero[id] or "knight_m"
    local sc = D.S.fit(base, 110, sel and 130 or 80, 2, sel and 8 or 4)
    lg.setColor(0, 0, 0, 0.35)
    lg.ellipse("fill", cx, hy, 30, 6)
    if open then lg.setColor(1, 1, 1, sel and 1 or 0.55) else lg.setColor(0.08, 0.07, 0.1, 1) end
    D.S.draw(base, cx, hy, { scale = sc, t = sel and t or 0, fps = 7 })
    if not open then D.icon("px_lock", cx, hy - 34, 30) end
    if sel then
      lg.setColor(1, 0.8, 0.35, 0.8 + 0.2 * math.sin(t * 3))
      lg.rectangle("fill", cx - 26, hy + 12, 52, 3, 1.5, 1.5)
    end
    app.menuRects[#app.menuRects + 1] = { x = cx - step / 2, y = hy - 140, w = step, h = 160, hero = i, locked = not open }
  end

  -- описание выбранного героя
  local id = app.heroes[app.heroIdx]
  local hd = G.Heroes.list[id]
  local open = M.heroUnlocked(p, id) or app.allOpen
  local ty = 400
  textC(hd.name, 0, ty, A.W, A.fonts.ui22b, open and { 1, 0.9, 0.7 } or { 0.6, 0.55, 0.6 })
  if not open then
    lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
    lg.printf("Откроется на " .. (M.heroUnlockLevel(id) or "?") .. "-м уровне профиля.\nКаждый забег приносит Славу.", 40, ty + 40, A.W - 80, "center")
  else
    local items = {}
    for _, it in ipairs(hd.items) do items[#items + 1] = G.Items.list[it].name end
    local wins = p.winsByHero[id] or 0
    lg.setFont(A.fonts.ui14); lg.setColor(A.colors.text)
    lg.printf("HP " .. hd.hp .. " · Броня " .. hd.armor .. " · " .. table.concat(items, ", ") .. (wins > 0 and ("  ★" .. wins) or ""), 0, ty + 36, A.W, "center")
    -- умение: кружки-иконки, выбранное подсвечено; ниже название, цена в мане и что делает
    local sel = app.powerIdx[id]
    local pw = G.Heroes.powers[hd.powers[sel]]
    local py = ty + 92
    local nPw = #hd.powers
    for i, pid in ipairs(hd.powers) do
      local cx = A.W / 2 + (i - (nPw + 1) / 2) * 74
      local on = i == sel
      lg.setColor(0.07, 0.055, 0.09, 0.95)
      lg.circle("fill", cx, py, 26)
      lg.setLineWidth(on and 2.5 or 1.5)
      if on then lg.setColor(1, 0.8, 0.35, 0.8 + 0.2 * math.sin(t * 3)) else lg.setColor(0.32, 0.28, 0.38) end
      lg.circle("line", cx, py, 26)
      D.powerIcon(pid, cx, py, 15, on and 1 or 0.45)
      app.menuRects[#app.menuRects + 1] = { x = cx - 34, y = py - 34, w = 68, h = 68, hero = app.heroIdx, powerIdx = i }
    end
    lg.setFont(A.fonts.ui16b); lg.setColor(0.95, 0.85, 1)
    lg.printf(pw.name .. "  ·  " .. pw.cost .. " маны", 0, py + 36, A.W, "center")
    lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
    lg.printf(pw.desc .. " Копи ману, потом нажми кнопку умения в забеге.", 50, py + 60, A.W - 100, "center")
  end

  -- Восхождение: строка с ‹ ›
  local y = 590
  app.ascRects = nil
  if p.maxAsc > 0 and app.mode == "tower" then
    local a = app.asc or 0
    lg.setFont(A.fonts.ui22b); lg.setColor(1, 0.85, 0.5)
    lg.printf("‹", 40, y - 2, 40, "center")
    lg.printf("›", A.W - 80, y - 2, 40, "center")
    lg.setFont(A.fonts.ui16b)
    lg.setColor(a > 0 and { 1, 0.55, 0.45 } or A.colors.text)
    lg.printf(a == 0 and "Обычная сложность" or ("Восхождение " .. a .. ": " .. G.ASCENSION[a].name), 80, y, A.W - 160, "center")
    lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
    lg.printf(a == 0 and ("Открыто ступеней: " .. p.maxAsc) or (G.ASCENSION[a].desc .. "  Слава +" .. (15 * a) .. "%"), 80, y + 22, A.W - 160, "center")
    app.ascRects = { { 30, y - 8, 70, 50 }, { A.W - 100, y - 8, 70, 50 } }
  end
  app.continueRect = nil
  if app.hasRun then
    app.continueRect = cta(60, 650, A.W - 120, 52, "Продолжить", { 0.24, 0.42, 0.32 }, A.fonts.px14)
  end
  app.startRect = cta(60, 716, A.W - 120, 70, app.hasRun and "Новый забег" or "Вперёд", nil, A.fonts.px20, open)
  -- нижние ссылки текстом
  local nDone = 0
  for _ in pairs(p.ach) do nDone = nDone + 1 end
  local d = p.daily
  local qDone = 0
  if d then for _, q in ipairs(d.quests) do if q.done then qDone = qDone + 1 end end end
  local lw2 = (A.W - 60) / 2
  textC("Путь славы  " .. qDone .. "/3", 30, 822, lw2, A.fonts.ui16b, { 0.88, 0.8, 0.98 })
  textC("Достижения  " .. nDone .. "/" .. #M.ACH, 30 + lw2, 822, lw2, A.fonts.ui16b, { 0.88, 0.8, 0.98 })
  app.pathRect = { 30, 810, lw2, 44 }
  app.achRect = { 30 + lw2, 810, lw2, 44 }
  if qDone < 3 then
    local tw = A.fonts.ui16b:getWidth("Путь славы  " .. qDone .. "/3")
    lg.setColor(0.95, 0.25, 0.2)
    lg.circle("fill", 30 + lw2 / 2 + tw / 2 + 9, 826, 4)
  end
  -- улучшения за пепел
  local ul = "Улучшения  " .. (p.ash or 0)
  lg.setFont(A.fonts.ui16b)
  local ulw = A.fonts.ui16b:getWidth(ul)
  local ux = (A.W - ulw - 22) / 2
  lg.setColor(1, 0.72, 0.42)
  lg.print(ul, ux, 862)
  D.ember(ux + ulw + 14, 873, 8)
  local canBuy = false
  for _, u in ipairs(M.UPGRADES) do local c = M.upgCost(p, u.id); if c and c <= (p.ash or 0) then canBuy = true end end
  if canBuy then lg.setColor(0.95, 0.25, 0.2); lg.circle("fill", ux + ulw + 30, 866, 4) end
  app.upgRect = { ux - 20, 852, ulw + 60, 40 }
  lg.setFont(A.fonts.ui12)
  lg.setColor(A.colors.dim)
  lg.printf("Забегов " .. p.runs .. " · Побед " .. p.wins .. " · Рекорд " .. p.bestScore, 0, 910, A.W, "center")
end

function MU.pressMenu(vx, vy)
  local p = app.profile
  for _, r in ipairs(app.menuRects or {}) do
    if r.powerIdx and vx >= r.x and vx <= r.x + r.w and vy >= r.y and vy <= r.y + r.h then
      app.powerIdx[app.heroes[r.hero]] = r.powerIdx
      return
    elseif vx >= r.x and vx <= r.x + r.w and vy >= r.y and vy <= r.y + r.h then
      app.heroIdx = r.hero
      return
    end
  end
  for _, r in ipairs(app.modeRects or {}) do
    if inRect(vx, vy, r) then app.mode = r.mode; return end
  end
  if inRect(vx, vy, app.upgRect) then app.scene = "upg"; return end
  if app.ascRects and app.mode == "tower" then
    if inRect(vx, vy, app.ascRects[1]) then app.asc = math.max(0, (app.asc or 0) - 1); return end
    if inRect(vx, vy, app.ascRects[2]) then app.asc = math.min(p.maxAsc, (app.asc or 0) + 1); return end
  end
  if inRect(vx, vy, app.continueRect) then return "continue" end
  if inRect(vx, vy, app.startRect) then
    local hero = app.heroes[app.heroIdx]
    if M.heroUnlocked(p, hero) or app.allOpen then return "start" end
    return
  end
  if inRect(vx, vy, app.pathRect) or inRect(vx, vy, app.profileRect) then app.scene = "path"; return end
  if inRect(vx, vy, app.achRect) then app.scene = "ach"; return end
end

---------------------------------------------------------------- Путь славы
function MU.drawPath()
  local p = app.profile
  textC("Путь славы", 0, 16, A.W, A.fonts.px20, { 0.98, 0.84, 0.55 })
  -- задания дня
  local d = p.daily
  V.panel(30, 62, A.W - 60, 132, 1, { 0.45, 0.35, 0.6 })
  lg.setFont(A.fonts.ui16b)
  lg.setColor(0.85, 0.75, 1)
  lg.print("Задания дня", 46, 72)
  lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
  lg.print("+" .. M.QUEST_XP .. " славы за каждое", 46 + A.fonts.ui16b:getWidth("Задания дня") + 10, 76)
  if d then
    for i, q in ipairs(d.quests) do
      local y = 98 + (i - 1) * 30
      lg.setFont(A.fonts.ui14)
      lg.setColor(q.done and { 0.5, 1, 0.5 } or A.colors.text)
      lg.print(q.desc, 46, y)
      local bw = 120
      local bx = A.W - 60 - bw
      lg.setColor(0.2, 0.16, 0.28)
      lg.rectangle("fill", bx, y + 8, bw - 44, 6, 3, 3)
      local fw = (bw - 44) * math.min(1, q.n / q.goal)
      if fw > 0 then
        lg.setColor(q.done and { 0.45, 0.85, 0.45 } or { 0.7, 0.55, 1 })
        lg.rectangle("fill", bx, y + 8, math.max(6, fw), 6, 3, 3)
      end
      lg.setFont(A.fonts.ui12)
      lg.setColor(q.done and { 0.55, 0.95, 0.55 } or A.colors.dim)
      lg.printf(q.done and "готово" or (math.min(q.n, q.goal) .. "/" .. q.goal), bx + bw - 44, y + 2, 44, "right")
    end
  end
  -- карта наград: извилистая тропа снизу вверх
  local t = love.timer.getTime()
  local nodes = {}
  local top, bottom = 230, 850
  local n = M.TRACK_MAX - 1
  for l = 2, M.TRACK_MAX do
    local i = l - 2
    local y = bottom - i * (bottom - top) / (n - 1)
    local x = A.W / 2 + math.sin(i * 0.9) * 150
    nodes[l] = { x = x, y = y }
  end
  -- тропа
  for l = 2, M.TRACK_MAX - 1 do
    local a, b = nodes[l], nodes[l + 1]
    local reached = p.level >= l + 1
    lg.setLineWidth(2)
    if reached then lg.setColor(1, 0.8, 0.35, 0.8) else lg.setColor(0.4, 0.35, 0.45, 0.45) end
    lg.line(a.x, a.y, b.x, b.y)
  end
  for l = 2, M.TRACK_MAX do
    local nd = nodes[l]
    local r = M.TRACK[l]
    local got = p.level >= l
    local isNext = l == p.level + 1
    local s = 22
    if isNext then s = 24 + 3 * math.sin(t * 5) end
    local col = got and { 0.85, 0.62, 0.22 } or (isNext and { 0.6, 0.45, 0.9 } or { 0.25, 0.22, 0.3 })
    lg.setColor(0.07, 0.06, 0.08)
    lg.circle("fill", nd.x, nd.y, s)
    lg.setLineWidth(2)
    lg.setColor(col)
    lg.circle("line", nd.x, nd.y, s)
    local name, icon = rewardInfo(r)
    if icon then
      local a = (got or isNext) and 1 or 0.35
      if got or isNext then D.icon(icon, nd.x, nd.y, 2 * s - 12, nil, a)
      else D.icon(icon, nd.x, nd.y, 2 * s - 12, { 0.15, 0.13, 0.2 }, 1) end
    end
    -- подпись сбоку
    local left = nd.x > A.W / 2
    lg.setFont(A.fonts.ui12)
    lg.setColor(got and { 1, 0.85, 0.5 } or (isNext and { 0.85, 0.75, 1 } or A.colors.dim))
    local label = l .. ". " .. (name or "")
    if left then lg.printf(label, nd.x - s - 210, nd.y - 8, 200, "right")
    else lg.print(label, nd.x + s + 10, nd.y - 8) end
  end
  app.backRect = cta(A.W / 2 - 100, 884, 200, 50, "Назад", { 0.35, 0.3, 0.5 }, A.fonts.px14)
end

---------------------------------------------------------------- достижения
function MU.drawAch()
  local p = app.profile
  textC("Достижения", 0, 16, A.W, A.fonts.px20, { 0.98, 0.84, 0.55 })
  for i, a in ipairs(M.ACH) do
    local y = 64 + (i - 1) * 50
    local got = p.ach[a.id]
    lg.setColor(got and 0.16 or 0.07, got and 0.12 or 0.06, got and 0.06 or 0.09, 0.95)
    lg.rectangle("fill", 24, y, A.W - 48, 44, 10, 10)
    if got then
      lg.setLineWidth(1)
      lg.setColor(0.85, 0.62, 0.22, 0.5)
      lg.rectangle("line", 24.5, y + 0.5, A.W - 49, 43, 10, 10)
    end
    D.icon(got and "px_trophy" or "px_lock", 50, y + 22, 26)
    lg.setFont(A.fonts.ui16b)
    lg.setColor(got and { 1, 0.88, 0.55 } or { 0.7, 0.66, 0.72 })
    lg.print(a.name, 76, y + 3)
    lg.setFont(A.fonts.ui12)
    lg.setColor(got and A.colors.text or A.colors.dim)
    lg.print(a.desc, 76, y + 24)
    lg.setFont(A.fonts.ui14)
    lg.setColor(got and { 0.6, 1, 0.6 } or { 1, 0.8, 0.4 })
    lg.printf(got and "готово" or ("+" .. a.xp), A.W - 140, y + 13, 100, "right")
  end
  app.backRect = cta(A.W / 2 - 100, 884, 200, 50, "Назад", { 0.35, 0.3, 0.5 }, A.fonts.px14)
end

function MU.drawUpg()
  local p = app.profile
  textC("Улучшения", 0, 16, A.W, A.fonts.px20, { 0.98, 0.84, 0.55 })
  local bal = "Пепел: " .. (p.ash or 0)
  lg.setFont(A.fonts.ui16b)
  local bw = A.fonts.ui16b:getWidth(bal)
  lg.setColor(1, 0.72, 0.42)
  lg.print(bal, (A.W - bw) / 2 - 10, 62)
  D.ember((A.W + bw) / 2 + 6, 73, 8)
  lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
  lg.printf("Пепел падает с боссов и остаётся после смерти. Улучшения действуют в каждом забеге.", 40, 90, A.W - 80, "center")
  app.upgRects = {}
  for i, u in ipairs(M.UPGRADES) do
    local y = 140 + (i - 1) * 104
    local lvl, cost = M.upgLevel(p, u.id), M.upgCost(p, u.id)
    lg.setColor(0.09, 0.075, 0.11, 0.95)
    lg.rectangle("fill", 24, y, A.W - 48, 92, 12, 12)
    lg.setFont(A.fonts.ui22b); lg.setColor(1, 0.9, 0.7)
    lg.print(u.name, 44, y + 10)
    lg.setFont(A.fonts.ui14); lg.setColor(A.colors.text)
    lg.print(u.desc, 44, y + 42)
    for k = 1, #u.costs do
      if k <= lvl then lg.setColor(1, 0.72, 0.35) else lg.setColor(0.3, 0.26, 0.32) end
      lg.circle("fill", 50 + (k - 1) * 18, y + 74, 5)
    end
    local bx, bwid = A.W - 170, 128
    if cost then
      local ok = cost <= (p.ash or 0)
      lg.setColor(ok and { 0.86, 0.8, 0.68 } or { 0.2, 0.17, 0.22 })
      lg.rectangle("fill", bx, y + 22, bwid, 48, 10, 10)
      lg.setFont(A.fonts.ui16b)
      lg.setColor(ok and { 0.18, 0.12, 0.08 } or { 0.55, 0.5, 0.55 })
      local ct = tostring(cost)
      local cw = A.fonts.ui16b:getWidth(ct)
      lg.print(ct, bx + bwid / 2 - cw / 2 - 8, y + 35)
      D.ember(bx + bwid / 2 + cw / 2 + 6, y + 46, 8, ok and 1 or 0.5)
      app.upgRects[#app.upgRects + 1] = { bx, y + 16, bwid, 60, id = u.id }
    else
      lg.setFont(A.fonts.ui16b); lg.setColor(0.6, 1, 0.6)
      lg.printf("максимум", bx, y + 35, bwid, "center")
    end
  end
  app.backRect = cta(A.W / 2 - 100, 884, 200, 50, "Назад", { 0.35, 0.3, 0.5 }, A.fonts.px14)
end

-- true, если купили (для звука и сохранения)
function MU.pressUpg(vx, vy)
  for _, r in ipairs(app.upgRects or {}) do
    if inRect(vx, vy, r) then return M.buyUpgrade(app.profile, r.id) end
  end
  if inRect(vx, vy, app.backRect) then app.scene = "menu" end
  return false
end

function MU.pressBack(vx, vy)
  if inRect(vx, vy, app.backRect) then app.scene = "menu" end
end

---------------------------------------------------------------- экран наград
-- Анимация: строки Славы по одной -> полоса заполняется -> повышения с открытием наград.
function MU.startRewards(rep, s)
  local lines = {}
  for _, pt in ipairs(rep.parts) do lines[#lines + 1] = pt end
  MU.rw = {
    rep = rep, s = s, t = 0, lines = lines, shownLines = 0,
    level = rep.levelStart, xp = rep.xpStart, pool = 0, total = rep.xp,
    reveals = {}, done = false, flash = 0,
    near = (not s.won) and M.nearest(app.profile, s) or nil,
  }
end

function MU.updateRewards(dt)
  local rw = MU.rw
  if rw.done then return end
  app.dirty = true
  rw.t = rw.t + dt * (rw.fast and 6 or 1)
  local step = dt * (rw.fast and 6 or 1)
  -- строки
  local want = math.min(#rw.lines, math.floor((rw.t - 0.5) / 0.4) + 1)
  while rw.shownLines < want do
    rw.shownLines = rw.shownLines + 1
    rw.pool = rw.pool + rw.lines[rw.shownLines].xp
    SND.play("coin", 0.6, 1 + rw.shownLines * 0.05, 0)
  end
  -- перелив Славы из «пула» в полосу
  rw.added = rw.added or 0
  if rw.added < rw.pool then
    local rate = math.max(80, rw.total / 1.2)
    local inc = math.min(rw.pool - rw.added, rate * step)
    rw.added = rw.added + inc
    rw.xp = rw.xp + inc
    rw.tickT = (rw.tickT or 0) - dt
    if rw.tickT <= 0 then rw.tickT = 0.07; SND.play("tick", 0.6, 0.9 + 0.4 * rw.xp / M.xpFor(rw.level), 0) end
    while rw.xp >= M.xpFor(rw.level) do
      rw.xp = rw.xp - M.xpFor(rw.level)
      rw.level = rw.level + 1
      rw.flash = 1
      local r = M.TRACK[rw.level]
      rw.reveals[#rw.reveals + 1] = { level = rw.level, reward = r, t = 0 }
      SND.play("levelup", 1, 1, 0)
      FX.burst("gold", A.W / 2, 560, 60, 160)
      FX.burst("magic", A.W / 2, 640, 40, 80)
      FX.doShake(4)
    end
  elseif rw.shownLines >= #rw.lines then
    rw.done = true
    rw.xp = app.profile.xp; rw.level = app.profile.level
  end
  rw.flash = math.max(0, rw.flash - dt * 2)
  for _, r in ipairs(rw.reveals) do r.t = r.t + dt end
end

function MU.drawRewards()
  local rw = MU.rw
  if not rw then return end
  local s, rep = rw.s, rw.rep
  lg.setColor(0, 0, 0, 0.78)
  lg.rectangle("fill", 0, 0, A.W, A.H)
  V.panel(24, 110, A.W - 48, 760, 1, s.won and { 0.85, 0.65, 0.25 } or { 0.55, 0.2, 0.2 })
  textC(s.won and "Победа" or "Вы пали", 24, 134, A.W - 48, A.fonts.px28, s.won and { 1, 0.85, 0.4 } or { 1, 0.4, 0.35 })
  lg.setFont(A.fonts.ui16b)
  lg.setColor(A.colors.text)
  lg.printf((s.mode == "endless" and ("Этаж " .. s.level.idx) or ("Этаж " .. s.level.idx .. "/" .. G.LEVELS)) .. " · Счёт " .. (s.score or 0) .. ((s.asc or 0) > 0 and (" · Восх. " .. s.asc) or ""), 24, 180, A.W - 48, "center")
  if rep.newBest then
    local k = 0.75 + 0.25 * math.sin(love.timer.getTime() * 6)
    textC("Новый рекорд!", 24, 206, A.W - 48, A.fonts.px10, { 1, 0.85 * k, 0.3 })
  end
  -- картинка: герой и тот, кто его сразил (или герой-победитель)
  do
    local cx, cy = A.W / 2, 312
    local hid = s.heroId or "wanderer"
    if s.won then
      D.hero({ x = cx, y = cy, sx = 0.6, sy = 0.6, rot = 0.03 }, G.Heroes.list[hid].name, hid)
    else
      local k = s.lastHit
      D.hero({ x = cx - 48, y = cy + 6, sx = 0.6, sy = 0.6, rot = -0.32 }, G.Heroes.list[hid].name, hid)
      if k then
        local card = { kind = k.kind == "boss" and "enemy" or k.kind, id = k.id, v = k.v, zone = k.zone }
        if k.kind == "boss" or not (G.Enemies.list[k.id]) then card = { kind = "boss", id = k.id, name = k.name, v = k.v } end
        if card.kind == "boss" then
          D.card(card, { x = cx + 48, y = cy - 4, sx = 0.6, sy = 0.6, rot = 0.14, narrow = true })
        else
          D.card(card, { x = cx + 48, y = cy - 4, sx = 0.6, sy = 0.6, rot = 0.14 })
        end
        lg.setFont(A.fonts.ui14); lg.setColor(0.85, 0.55, 0.5)
        lg.printf("Сразил: " .. (k.name or G.Enemies.list[k.id].name), 24, cy + 66, A.W - 48, "center")
      end
    end
  end
  -- строки Славы
  local y = 400
  local maxLines = 2
  for i = 1, math.min(rw.shownLines, maxLines) do
    local ln = rw.lines[i]
    lg.setFont(A.fonts.ui14)
    lg.setColor(A.colors.text)
    lg.printf(ln.label, 50, y, A.W - 190)
    lg.setFont(A.fonts.ui16b)
    lg.setColor(1, 0.8, 0.35)
    lg.printf("+" .. ln.xp, A.W - 140, y, 90, "right")
    y = y + 28
  end
  if rw.shownLines > maxLines then
    lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
    lg.printf("…и ещё " .. (rw.shownLines - maxLines), 50, y, A.W - 100)
  end
  -- полоса уровня
  local by = 486
  lg.setFont(A.fonts.ui16b)
  lg.setColor(1, 0.85, 0.5)
  lg.print("Уровень " .. rw.level, 50, by + 1)
  xpBar(150, by + 6, A.W - 270, 10, app.profile, rw.xp, rw.level)
  if rw.flash > 0 then
    lg.setBlendMode("add")
    lg.setColor(1, 0.8, 0.3, rw.flash * 0.6)
    lg.rectangle("fill", 150, by + 6, A.W - 270, 10, 5, 5)
    lg.setBlendMode("alpha")
  end
  -- открытия
  local ry = 530
  local last = rw.reveals[#rw.reveals]
  if last then
    local k = math.min(1, last.t / 0.35)
    local sc = 0.6 + 0.4 * (1 - (1 - k) ^ 3) + 0.08 * math.sin(math.min(1, last.t / 0.6) * math.pi)
    textC("Уровень " .. last.level .. "!", 24, ry, A.W - 48, A.fonts.px20, { 1, 0.85, 0.4 }, k)
    local name, icon, isHero = rewardInfo(last.reward)
    if name then
      lg.push(); lg.translate(A.W / 2, ry + 92); lg.scale(sc)
      lg.setColor(0.07, 0.06, 0.08); lg.circle("fill", 0, 0, 46)
      lg.setLineWidth(2); lg.setColor(0.85, 0.62, 0.22); lg.circle("line", 0, 0, 46)
      if icon then D.icon(icon, 0, 0, 64) end
      lg.pop()
      textC("Открыто: " .. name, 24, ry + 150, A.W - 48, A.fonts.ui16b, { 0.6, 1, 0.6 }, k)
    else
      textC("Слава растёт!", 24, ry + 80, A.W - 48, A.fonts.ui16b, A.colors.text, k)
    end
    if #rw.reveals > 1 then
      lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
      lg.printf("Новых уровней: " .. #rw.reveals, 24, ry + 174, A.W - 48, "center")
    end
  elseif rw.done then
    local nl, nr = nextReward(app.profile)
    if nr then
      local name, icon = rewardInfo(nr)
      lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
      lg.printf("Следующая награда на ур. " .. nl .. ":", 24, ry + 20, A.W - 48, "center")
      if icon then D.icon(icon, A.W / 2, ry + 80, 56) end
      textC(name, 24, ry + 120, A.W - 48, A.fonts.ui16b, { 0.85, 0.75, 1 })
    end
  end
  if (rep.ash or 0) > 0 then
    local at = "+" .. rep.ash .. " пепла  ·  всего " .. (app.profile.ash or 0)
    lg.setFont(A.fonts.ui16b)
    local aw = A.fonts.ui16b:getWidth(at)
    lg.setColor(1, 0.72, 0.42)
    lg.print(at, (A.W - aw) / 2 + 10, 686)
    D.ember((A.W - aw) / 2 - 6, 697, 8)
  end
  if rep.ascUnlocked and rw.done then
    textC("Открыто Восхождение " .. rep.ascUnlocked .. "!", 24, 716, A.W - 48, A.fonts.ui16b, { 1, 0.5, 0.4 })
  elseif rw.near and rw.done then
    lg.setFont(A.fonts.ui14)
    lg.setColor(1, 0.75, 0.5)
    lg.printf("Ещё чуть-чуть: «" .. rw.near.a.name .. "» " .. rw.near.v .. "/" .. rw.near.a.goal, 24, 728, A.W - 48, "center")
  end
  if rw.done then
    app.againRect = cta(50, 760, (A.W - 120) / 2, 70, "Ещё раз", nil, A.fonts.px14)
    app.menuRect = cta(70 + (A.W - 120) / 2, 760, (A.W - 120) / 2, 70, "Меню", { 0.35, 0.3, 0.5 }, A.fonts.px14)
  else
    app.againRect, app.menuRect = nil, nil
    lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
    lg.printf("нажми, чтобы ускорить", 24, 800, A.W - 48, "center")
  end
end

function MU.pressRewards(vx, vy)
  local rw = MU.rw
  if not rw then return end
  if not rw.done then rw.fast = true; return end
  if inRect(vx, vy, app.againRect) then MU.rw = nil; return "again" end
  if inRect(vx, vy, app.menuRect) then MU.rw = nil; return "menu" end
end

return MU
