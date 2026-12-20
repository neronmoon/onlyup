-- Экраны мета-прогрессии: меню, Путь славы, достижения, тосты, экран наград.
local A = require("client.assets")
local D = require("client.draw")
local V = require("client.view")
local FX = require("client.fx")
local G = require("core.game")
local M = require("core.meta")
local SND = require("client.sfx")
local LB = require("client.leaderboard")
local PL = require("client.platform")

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
  if r.item then return G.Items.list[r.item].name, D.itemSprite(r.item) or "px_gem" end
  if r.items and r.items[1] then
    local names = {}
    for _, id in ipairs(r.items) do names[#names + 1] = G.Items.list[id].name end
    return table.concat(names, ", "), D.itemSprite(r.items[1]) or "px_gem"
  end
end
MU.rewardInfo = rewardInfo
-- все части награды уровня: герой и/или предметы { name, icon, hero }
function MU.rewardList(r)
  local out = {}
  if not r then return out end
  if r.hero then out[#out + 1] = { name = "Герой: " .. G.Heroes.list[r.hero].name, icon = D.S.hero[r.hero], hero = true } end
  if r.item then out[#out + 1] = { name = G.Items.list[r.item].name, icon = D.itemSprite(r.item) or "px_gem" } end
  for _, id in ipairs(r.items or {}) do out[#out + 1] = { name = G.Items.list[id].name, icon = D.itemSprite(id) or "px_gem" } end
  return out
end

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
  if app.carX and app.heroIdx then
    local d = app.heroIdx - app.carX
    if math.abs(d) > 0.001 then app.carX = app.carX + d * math.min(1, dt * 12); app.dirty = true else app.carX = app.heroIdx end
  end
end

function MU.animating() return #MU.toasts > 0 or (MU.rw and not MU.rw.done) or app.swipe ~= nil or (app.carX and math.abs(app.carX - app.heroIdx) > 0.001) end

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
  -- следующая награда: номер уровня и значки (названия — на экране «Путь славы»)
  local nl, nr = nextReward(p)
  if nr then
    local list = MU.rewardList(nr)
    lg.setFont(A.fonts.ui12)
    local lt = "Ур. " .. nl
    local tw = A.fonts.ui12:getWidth(lt)
    local rw = tw + 6 + #list * 22
    local rx = (A.W - rw) / 2
    lg.setColor(A.colors.dim)
    lg.print(lt, rx, by + 22)
    for k, e in ipairs(list) do
      if e.icon then D.icon(e.icon, rx + tw + 6 + (k - 1) * 22 + 10, by + 30, 18) end
    end
  end
  app.profileRect = { x0, by - 6, lw + 16 + bw, 46 }

  -- выбор героя: карусель, листается свайпом (или ‹ ›, или тапом по соседу)
  local n = #app.heroes
  app.carX = app.carX or app.heroIdx
  local pos = app.carX - (app.swipe and app.swipe.dx or 0) / 300
  local hy = 372
  for i, hid in ipairs(app.heroes) do
    local off = i - pos
    if math.abs(off) < 1.6 then
      local op = M.heroUnlocked(p, hid) or app.allOpen
      local cx = A.W / 2 + off * 210
      local k = math.max(0, 1 - math.abs(off) * 0.55)
      local base = D.S.hero[hid] or "knight_m"
      lg.setColor(0, 0, 0, 0.35 * k)
      lg.ellipse("fill", cx, hy, 40 * k + 10, 8)
      if op then lg.setColor(1, 1, 1, 0.35 + 0.65 * k) else lg.setColor(0.08, 0.07, 0.1, 1) end
      D.S.draw(base, cx, hy, { scale = D.S.fit(base, 150, 60 + 130 * k, 2, 10), t = math.abs(off) < 0.5 and t or 0, fps = 7 })
      if not op then D.icon("px_lock", cx, hy - 50 * k - 20, 26 + 10 * k) end
    end
  end
  lg.setFont(A.fonts.ui22b); lg.setColor(1, 0.85, 0.5, 0.8)
  if app.heroIdx > 1 then lg.printf("‹", 0, hy - 110, 50, "center") end
  if app.heroIdx < n then lg.printf("›", A.W - 50, hy - 110, 50, "center") end
  app.carPrev = { 0, hy - 200, 120, 220 }
  app.carNext = { A.W - 120, hy - 200, 120, 220 }
  for i = 1, n do
    if i == app.heroIdx then lg.setColor(1, 0.8, 0.35) else lg.setColor(0.3, 0.26, 0.32) end
    lg.circle("fill", A.W / 2 + (i - (n + 1) / 2) * 16, hy + 22, 3.5)
  end
  local id = app.heroes[app.heroIdx]
  local hd = G.Heroes.list[id]
  local open = M.heroUnlocked(p, id) or app.allOpen
  textC(hd.name, 0, hy + 38, A.W, A.fonts.ui22b, open and { 1, 0.9, 0.7 } or { 0.6, 0.55, 0.6 })
  if not open then
    -- закрыт: замок и уровень профиля, на котором откроется
    local lt = "Ур. " .. (M.heroUnlockLevel(id) or "?")
    local f = A.fonts.ui16b
    local w = f:getWidth(lt) + 28
    D.icon("px_lock", (A.W - w) / 2 + 10, hy + 92, 20)
    lg.setFont(f); lg.setColor(A.colors.dim)
    lg.print(lt, (A.W - w) / 2 + 28, hy + 92 - f:getHeight() / 2)
  else
    -- здоровье и броня — значками с числами
    local f = A.fonts.ui22b
    local hpT, arT = tostring(hd.hp), tostring(hd.armor)
    local w = 26 + f:getWidth(hpT) + 30 + 26 + f:getWidth(arT)
    local sx2 = (A.W - w) / 2
    local sy2 = hy + 96
    lg.setFont(f)
    D.icon("ui_heart_full", sx2 + 10, sy2, 22)
    lg.setColor(1, 0.55, 0.55)
    lg.print(hpT, sx2 + 26, sy2 - f:getHeight() / 2)
    local ax2 = sx2 + 26 + f:getWidth(hpT) + 30
    D.icon("px_shield", ax2 + 10, sy2, 22)
    lg.setColor(0.8, 0.85, 0.95)
    lg.print(arT, ax2 + 26, sy2 - f:getHeight() / 2)
    for k, itId in ipairs(hd.items) do
      local def = G.Items.list[itId]
      local y = hy + 128 + (k - 1) * 44
      D.itemIcon(itId, 64, y + 18, 30)
      lg.setFont(A.fonts.ui14); lg.setColor(D.itemColor(itId))
      lg.print(def.name, 90, y + 0)
      lg.setColor(A.colors.dim)
      lg.print(def.desc, 90, y + 18)
    end
  end

  app.continueRect = nil
  if app.hasRun then
    app.continueRect = cta(60, 632, A.W - 120, 48, "Продолжить забег", { 0.24, 0.42, 0.32 }, A.fonts.px14)
  end
  app.startRect = cta(60, 692, A.W - 120, 64, open and ("Играть: " .. hd.name) or "Герой закрыт", nil, A.fonts.px20, open)
  if not open then app.startRect = nil end
  -- нижние ссылки текстом
  local nDone = 0
  for _ in pairs(p.ach) do nDone = nDone + 1 end
  local d = p.daily
  local qDone = 0
  if d then for _, q in ipairs(d.quests) do if q.done then qDone = qDone + 1 end end end
  local lw2 = (A.W - 40) / 3
  textC("Путь славы  " .. qDone .. "/3", 20, 790, lw2, A.fonts.ui16b, { 0.88, 0.8, 0.98 })
  textC("Лидеры", 20 + lw2, 790, lw2, A.fonts.ui16b, { 0.88, 0.8, 0.98 })
  textC("Достижения  " .. nDone .. "/" .. #M.ACH, 20 + 2 * lw2, 790, lw2, A.fonts.ui16b, { 0.88, 0.8, 0.98 })
  app.pathRect = { 20, 778, lw2, 44 }
  app.lbRect = { 20 + lw2, 778, lw2, 44 }
  app.achRect = { 20 + 2 * lw2, 778, lw2, 44 }
  if qDone < 3 then
    local tw = A.fonts.ui16b:getWidth("Путь славы  " .. qDone .. "/3")
    lg.setColor(0.95, 0.25, 0.2)
    lg.circle("fill", 20 + lw2 / 2 + tw / 2 + 9, 794, 4)
  end
  -- улучшения за пепел
  local ul = "Улучшения  " .. (p.ash or 0)
  lg.setFont(A.fonts.ui16b)
  local ulw = A.fonts.ui16b:getWidth(ul)
  local ux = A.W * 0.72 - (ulw + 22) / 2
  lg.setColor(1, 0.72, 0.42)
  lg.print(ul, ux, 838)
  D.ember(ux + ulw + 14, 849, 8)
  -- Комната
  local nNew = 0
  for id, c in pairs(p.decor or {}) do nNew = nNew + c end
  textC("Комната", 20, 838, A.W * 0.5 - 20, A.fonts.ui16b, { 0.75, 0.9, 1 })
  app.roomRect = { 40, 828, A.W * 0.5 - 60, 40 }
  local canBuy = false
  for _, u in ipairs(M.UPGRADES) do local c = M.upgCost(p, u.id); if c and c <= (p.ash or 0) then canBuy = true end end
  if canBuy then lg.setColor(0.95, 0.25, 0.2); lg.circle("fill", ux + ulw + 30, 842, 4) end
  app.upgRect = { ux - 20, 828, ulw + 60, 40 }
  lg.setFont(A.fonts.ui12)
  lg.setColor(0.75, 0.7, 0.8, 0.8)
  lg.printf("Авторы и лицензии", 0, 922, A.W, "center")
  app.creditsRect = { A.W / 2 - 90, 914, 180, 34 }
end

function MU.pressMenu(vx, vy)
  if inRect(vx, vy, app.soundRect) then return "sound" end
  if inRect(vx, vy, app.continueRect) then return "continue" end
  if inRect(vx, vy, app.startRect) then MU.SEL.open(); return end
  -- карусель: начало свайпа (тап по краю — соседний герой, решается на отпускании)
  if vy > 160 and vy < 600 then app.swipe = { x0 = vx, y0 = vy, dx = 0 } end
  if inRect(vx, vy, app.upgRect) then app.scene = "upg"; return end
  if inRect(vx, vy, app.roomRect) then MU.RM.open(); return end
  if inRect(vx, vy, app.pathRect) or inRect(vx, vy, app.profileRect) then app.scene = "path"; return end
  if inRect(vx, vy, app.achRect) then app.scene = "ach"; return end
  if inRect(vx, vy, app.lbRect) then MU.openLb(); return end
  if inRect(vx, vy, app.creditsRect) then app.scene = "credits"; return end
end

function MU.moveMenu(vx, vy)
  if app.swipe then app.swipe.dx = vx - app.swipe.x0 end
end
function MU.releaseMenu(vx, vy)
  local sw = app.swipe
  if not sw then return end
  app.swipe = nil
  local n = #app.heroes
  local dx = vx - sw.x0
  local before = app.heroIdx
  -- продолжить с текущей точки карусели, чтобы не дёргалось
  app.carX = app.carX - dx / 300
  if dx < -50 then app.heroIdx = math.min(n, app.heroIdx + 1)
  elseif dx > 50 then app.heroIdx = math.max(1, app.heroIdx - 1)
  elseif math.abs(dx) < 10 then
    if inRect(vx, vy, app.carPrev) then app.heroIdx = math.max(1, app.heroIdx - 1)
    elseif inRect(vx, vy, app.carNext) then app.heroIdx = math.min(n, app.heroIdx + 1) end
  end
  return app.heroIdx ~= before
end

---------------------------------------------------------------- новый забег: умение -> режим
local function setupHeader(step, title, hint)
  lg.setFont(A.fonts.ui16b)
  lg.setColor(0.85, 0.8, 0.9)
  lg.print("‹  Назад", 24, 28)
  app.setupBack = { 10, 14, 120, 48 }
  lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
  lg.printf("Шаг " .. step .. " из 2", 0, 32, A.W - 24, "right")
  -- точки шагов
  for i = 1, 2 do
    if i <= step then lg.setColor(1, 0.8, 0.35) else lg.setColor(0.3, 0.26, 0.32) end
    lg.circle("fill", A.W / 2 + (i - 1.5) * 18, 40, 4)
  end
  textC(title, 0, 72, A.W, A.fonts.px28, { 0.98, 0.84, 0.55 })
  lg.setFont(A.fonts.ui14); lg.setColor(A.colors.text)
  lg.printf(hint, 40, 124, A.W - 80, "center")
end

local function choiceRow(x, y, w, h, sel)
  lg.setColor(sel and 0.14 or 0.08, sel and 0.11 or 0.065, sel and 0.08 or 0.1, 0.95)
  lg.rectangle("fill", x, y, w, h, 12, 12)
  if sel then
    lg.setLineWidth(2)
    lg.setColor(1, 0.8, 0.35, 0.9)
    lg.rectangle("line", x + 1, y + 1, w - 2, h - 2, 12, 12)
  end
end

function MU.drawSetup()
  local p = app.profile
  local t = love.timer.getTime()
  local step = app.setupStep or 1
  local id = app.heroes[app.heroIdx]
  local hd = G.Heroes.list[id]
  local open = M.heroUnlocked(p, id) or app.allOpen
  app.setupRects = {}
  if step == 1 then
    setupHeader(1, "Умение", "Умение — кнопка в правом нижнем углу забега. Мана копится от зелий маны и убийств. Когда кольцо заполнится, нажми кнопку.")
    local sel = app.powerIdx[id]
    for i, pid in ipairs(hd.powers) do
      local pw = G.Heroes.powers[pid]
      local y = 200 + (i - 1) * 182
      local on = i == sel
      choiceRow(30, y, A.W - 60, 168, on)
      lg.setColor(0.07, 0.055, 0.09, 1)
      lg.circle("fill", 82, y + 60, 32)
      lg.setLineWidth(2)
      if on then lg.setColor(1, 0.8, 0.35) else lg.setColor(0.32, 0.28, 0.38) end
      lg.circle("line", 82, y + 60, 32)
      D.powerIcon(pid, 82, y + 60, 19, on and 1 or 0.6)
      lg.setFont(A.fonts.ui22b); lg.setColor(on and { 1, 0.9, 0.7 } or { 0.85, 0.8, 0.85 })
      lg.print(pw.name, 132, y + 16)
      lg.setFont(A.fonts.ui14); lg.setColor(0.6, 0.72, 1)
      lg.print(pw.cost .. " маны", 132, y + 50)
      lg.setFont(A.fonts.ui14); lg.setColor(A.colors.text)
      lg.printf(pw.desc, 132, y + 76, A.W - 190)
      lg.setColor(A.colors.dim)
      lg.printf(pw.tip or "", 132, y + 116, A.W - 190)
      app.setupRects[#app.setupRects + 1] = { 30, y, A.W - 60, 168, power = i }
    end
    app.setupNext = cta(60, 840, A.W - 120, 64, "Дальше: режим", nil, A.fonts.px20, true)
  else
    setupHeader(2, "Режим", "Где проверить себя: пройти башню до конца или забраться как можно выше.")
    app.mode = app.mode or "tower"
    local modes = {
      { "tower", "Башня", "10 этажей. На каждом этаже в конце босс, после него выбор предмета. Этажи 3, 6 и 9 — святилища: босса нет, вместо него благословение. На 10-м — финальный босс. Победа открывает Восхождение.", "Рекорд: этаж " .. math.max(1, p.bestLevel) },
      { "endless", "Бесконечная башня", "Та же башня, но без конца: этажи всё сильнее, а победы нет. Цель — подняться как можно выше. Чем выше этаж, тем больше пепла с боссов.", "Рекорд: этаж " .. math.max(1, p.bestEndless or 0) },
    }
    for i, md in ipairs(modes) do
      local y = 190 + (i - 1) * 220
      local on = app.mode == md[1]
      choiceRow(30, y, A.W - 60, 204, on)
      lg.setFont(A.fonts.ui22b); lg.setColor(on and { 1, 0.9, 0.7 } or { 0.85, 0.8, 0.85 })
      lg.print(md[2], 54, y + 16)
      lg.setFont(A.fonts.ui14); lg.setColor(A.colors.text)
      lg.printf(md[3], 54, y + 54, A.W - 108)
      lg.setColor(1, 0.8, 0.45)
      lg.print(md[4], 54, y + 172)
      app.setupRects[#app.setupRects + 1] = { 30, y, A.W - 60, 204, mode = md[1] }
    end
    -- Восхождение (только башня)
    app.ascRects = nil
    if p.maxAsc > 0 and app.mode == "tower" then
      local a = app.asc or 0
      local y = 650
      lg.setFont(A.fonts.ui22b); lg.setColor(1, 0.85, 0.5)
      lg.printf("‹", 40, y - 2, 40, "center")
      lg.printf("›", A.W - 80, y - 2, 40, "center")
      lg.setFont(A.fonts.ui16b)
      lg.setColor(a > 0 and { 1, 0.55, 0.45 } or A.colors.text)
      lg.printf(a == 0 and "Обычная сложность" or ("Восхождение " .. a .. ": " .. G.ASCENSION[a].name), 80, y, A.W - 160, "center")
      lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
      lg.printf(a == 0 and ("Восхождение — добровольное усложнение, за него больше Славы. Открыто ступеней: " .. p.maxAsc) or (G.ASCENSION[a].desc .. "  Слава +" .. (15 * a) .. "%"), 80, y + 24, A.W - 160, "center")
      app.ascRects = { { 30, y - 8, 70, 60 }, { A.W - 100, y - 8, 70, 60 } }
    end
    -- ритуал перед забегом за пепел (один на забег, тратится при старте)
    app.ritRects = nil
    do
      local y = 740
      local r = app.ritual and M.RITUAL_BY_ID[app.ritual]
      local ash = p.ash or 0
      local ok = not r or ash >= r.cost
      lg.setFont(A.fonts.ui22b); lg.setColor(1, 0.85, 0.5)
      lg.printf("‹", 40, y - 2, 40, "center")
      lg.printf("›", A.W - 80, y - 2, 40, "center")
      lg.setFont(A.fonts.ui16b)
      if r then lg.setColor(ok and { 1, 0.9, 0.7 } or { 1, 0.4, 0.35 }) else lg.setColor(A.colors.text) end
      lg.printf(r and ("Ритуал: " .. r.name .. " · " .. r.cost .. " пепла") or "Без ритуала", 80, y, A.W - 160, "center")
      lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
      if r then
        lg.setColor(0.6, 0.9, 0.6); lg.printf("+ " .. r.plus, 80, y + 24, A.W - 160, "center")
        lg.setColor(1, 0.5, 0.45); lg.printf("Цена: " .. r.minus, 80, y + 42, A.W - 160, "center")
        if not ok then lg.setColor(A.colors.dim); lg.printf("Не хватает пепла (есть " .. ash .. ")", 80, y + 60, A.W - 160, "center") end
      else
        lg.printf("Сделка перед забегом: бонус за цену. Пепла: " .. ash, 80, y + 24, A.W - 160, "center")
      end
      app.ritRects = { { 30, y - 8, 70, 60 }, { A.W - 100, y - 8, 70, 60 } }
    end
    app.setupNext = cta(60, 840, A.W - 120, 64, "В путь", nil, A.fonts.px20, true)
  end
end

-- "start" — начать забег
function MU.pressSetup(vx, vy)
  local p = app.profile
  local step = app.setupStep or 1
  if inRect(vx, vy, app.setupBack) then
    if step == 1 then app.scene = "menu" else app.setupStep = step - 1 end
    return
  end
  for _, r in ipairs(app.setupRects or {}) do
    if inRect(vx, vy, r) then
      if r.power then app.powerIdx[app.heroes[app.heroIdx]] = r.power
      elseif r.mode then app.mode = r.mode end
      return
    end
  end
  if step == 2 and app.ascRects then
    if inRect(vx, vy, app.ascRects[1]) then app.asc = math.max(0, (app.asc or 0) - 1); return end
    if inRect(vx, vy, app.ascRects[2]) then app.asc = math.min(p.maxAsc, (app.asc or 0) + 1); return end
  end
  if step == 2 and app.ritRects then
    local list = { false }
    for _, r in ipairs(M.RITUALS) do list[#list + 1] = r.id end
    local cur = 1
    for i, id in ipairs(list) do if id == (app.ritual or false) then cur = i end end
    local d = inRect(vx, vy, app.ritRects[1]) and -1 or inRect(vx, vy, app.ritRects[2]) and 1 or 0
    if d ~= 0 then
      app.ritual = list[(cur - 1 + d) % #list + 1] or nil
      return
    end
  end
  if inRect(vx, vy, app.setupNext) then
    if step < 2 then app.setupStep = step + 1 else return "start" end
  end
end

function MU.drawPath()
  local p = app.profile
  local t = love.timer.getTime()
  textC("Путь славы", 0, 16, A.W, A.fonts.px20, { 0.98, 0.84, 0.55 })
  -- уровень и слава до следующего
  local need = M.xpFor(p.level)
  local maxed = p.level >= M.TRACK_MAX
  lg.setFont(A.fonts.ui14)
  lg.setColor(A.colors.text)
  local lvl = "Уровень " .. p.level .. (maxed and "" or ("  ·  " .. p.xp .. " / " .. need .. " славы"))
  lg.printf(lvl, 0, 54, A.W, "center")
  if not maxed then
    local bw, bx = A.W - 120, 60
    lg.setColor(0.2, 0.16, 0.12)
    lg.rectangle("fill", bx, 78, bw, 5, 2.5, 2.5)
    lg.setColor(1, 0.8, 0.35)
    lg.rectangle("fill", bx, 78, math.max(5, bw * math.min(1, p.xp / need)), 5, 2.5, 2.5)
  end
  -- задания дня, без рамки
  local d = p.daily
  lg.setFont(A.fonts.ui14b or A.fonts.ui16b)
  lg.setColor(0.85, 0.75, 1)
  lg.print("Задания дня", 36, 100)
  lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
  lg.printf("+" .. M.QUEST_XP .. " славы за каждое", 36, 103, A.W - 72, "right")
  if d then
    for i, q in ipairs(d.quests) do
      local y = 124 + (i - 1) * 22
      lg.setFont(A.fonts.ui12)
      lg.setColor(q.done and { 0.5, 0.9, 0.5 } or A.colors.text)
      lg.print(q.desc, 36, y)
      lg.setColor(q.done and { 0.55, 0.95, 0.55 } or A.colors.dim)
      lg.printf(q.done and "готово" or (math.min(q.n, q.goal) .. "/" .. q.goal), 36, y, A.W - 72, "right")
    end
  end
  -- награды списком: уровень, значки, названия
  local top, rowH = 206, 34
  for l = 2, M.TRACK_MAX do
    local r = M.TRACK[l]
    local y = top + (l - 2) * rowH
    local got = p.level >= l
    local isNext = l == p.level + 1
    local cy = y + rowH / 2
    if isNext then
      lg.setColor(1, 0.8, 0.35, 0.08 + 0.04 * math.sin(t * 4))
      lg.rectangle("fill", 22, y + 1, A.W - 44, rowH - 2, 8, 8)
    end
    lg.setFont(A.fonts.ui14)
    lg.setColor(got and { 1, 0.82, 0.45 } or (isNext and { 1, 0.9, 0.7 } or { 0.64, 0.6, 0.64 }))
    lg.printf(tostring(l), 26, cy - A.fonts.ui14:getHeight() / 2, 28, "right")
    local list = MU.rewardList(r)
    local x = 66
    local a = (got or isNext) and 1 or 0.4
    for _, e in ipairs(list) do
      if e.icon then D.icon(e.icon, x + 12, cy, 24, nil, a) end
      x = x + 28
    end
    local names = {}
    for _, e in ipairs(list) do names[#names + 1] = e.name end
    lg.setFont(list[1] and list[1].hero and A.fonts.ui14 or A.fonts.ui12)
    lg.setColor(got and { 0.85, 0.8, 0.72 } or (isNext and { 1, 0.95, 0.85 } or { 0.64, 0.6, 0.64 }))
    local full = table.concat(names, ", ")
    local txt = full
    local fnt = lg.getFont()
    local maxW = A.W - 40 - x - 8
    if fnt:getWidth(txt) > maxW then
      local utf8 = require("utf8")
      while fnt:getWidth(txt .. "…") > maxW and utf8.len(txt) > 2 do txt = txt:sub(1, utf8.offset(txt, -1) - 1) end
      txt = txt .. "…"
    end
    lg.print(txt, x + 6, cy - fnt:getHeight() / 2)
    if got then
      lg.setColor(0.55, 0.85, 0.45, 0.9)
      lg.setLineWidth(2)
      lg.line(A.W - 44, cy, A.W - 39, cy + 5, A.W - 30, cy - 5)
    end
  end
  app.backRect = cta(A.W / 2 - 100, 884, 200, 50, "Назад", { 0.35, 0.3, 0.5 }, A.fonts.px14)
end

---------------------------------------------------------------- авторы и лицензии
local CREDITS = {
  { "Графика", {
    { "16x16 DungeonTileset II", "0x72 (Robert)", "CC0 — общественное достояние", "0x72.itch.io/dungeontileset-ii" },
    { "Герои: 16x16 Fantasy RPG Characters", "Superdark", "бесплатно, в том числе в коммерческих играх", "superdark.itch.io/16x16-free-npc-pack" },
    { "Иконки предметов «Roguelike/RPG Items»", "Joe Williamson (@JoeCreates)", "CC BY-SA 3.0", "opengameart.org/content/roguelikerpg-items" },
    { "Иконки умений «Skill Icons»", "pbarry", "свободно, в том числе в коммерческих играх", "pbarry.itch.io/ability-icons" },
    { "Портал «Portal»", "Ruxar", "свободно, в том числе в коммерческих играх", "ruxar.itch.io/portal" },
  } },
  { "Новогодний сезон и Комната", {
    { "Мебель «Isometric Room Maker» и Christmas update", "Bongseng", "можно использовать в играх, без перепродажи пака", "bongseng.itch.io" },
    { "Монстры и иконки: Monster Pack 85, Christmas icons, Winter RPG Enemies, Pixel Snowman", "Admurin, Akari21, althaj, Colorsqueaks", "бесплатные паки авторов, itch.io" },
  } },
  { "Шрифты", {
    { "Alegreya SC, PT Sans, Press Start 2P", "The Alegreya Project Authors, ParaType, CodeMan38", "SIL Open Font License 1.1" },
  } },
  { "Движок", {
    { "LÖVE и love.js", "LÖVE Development Team, Davidobot", "zlib, MIT", "love2d.org · github.com/Davidobot/love.js" },
  } },
}
function MU.drawCredits()
  textC("Авторы и лицензии", 0, 16, A.W, A.fonts.px20, { 0.98, 0.84, 0.55 })
  local y = 76
  for _, sec in ipairs(CREDITS) do
    lg.setFont(A.fonts.ui16b); lg.setColor(1, 0.85, 0.55)
    lg.print(sec[1], 36, y)
    y = y + 28
    for _, e in ipairs(sec[2]) do
      lg.setFont(A.fonts.ui14); lg.setColor(A.colors.text)
      lg.printf(e[1], 52, y, A.W - 90)
      local _, w1 = A.fonts.ui14:getWrap(e[1], A.W - 90)
      y = y + #w1 * A.fonts.ui14:getHeight()
      lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
      local meta = e[2] .. " · " .. e[3] .. (e[4] and ("\n" .. e[4]) or "")
      lg.printf(meta, 52, y + 1, A.W - 90)
      local _, w2 = A.fonts.ui12:getWrap(meta, A.W - 90)
      y = y + #w2 * A.fonts.ui12:getHeight() + 12
    end
    y = y + 10
  end
  app.backRect = cta(A.W / 2 - 100, 884, 200, 50, "Назад", { 0.35, 0.3, 0.5 }, A.fonts.px14)
end

---------------------------------------------------------------- таблица лидеров
function MU.openLb(board)
  app.scene = "lb"
  app.lbSel, app.lbItem, app.lbRows = nil, nil, {}
  app.lbBoard = board or app.lbBoard or (app.mode == "endless" and "endless" or "tower")
  local b = LB.boards[app.lbBoard]
  if not b or b.stale or b.err or not b.at or love.timer.getTime() - b.at > 30 then LB.fetch(app.lbBoard) end
end

-- раскладка вкладок лидеров: ряд сезонов (если их больше одного) и ряд уровней выбранного сезона.
-- Ширина вкладки — по тексту, ряд по центру экрана. Возвращает { id, text, x, y, w, font, on }.
function MU.lbTabsLayout(open)
  local seasons = {}
  for _, sid in ipairs(G.Seasons.order) do
    if G.Seasons.isOpen(sid, open or (app and app.openSeasons)) then seasons[#seasons + 1] = sid end
  end
  local board = app and app.lbBoard or "tower"
  local cur = G.Seasons.seasonOf(board)
  local found = false
  for _, sid in ipairs(seasons) do if sid == cur then found = true end end
  if not found then cur = seasons[1] end
  local out = {}
  local function row(items, y)
    local f = A.fonts.ui14
    local pad = 22
    local total = 0
    for _, it in ipairs(items) do total = total + f:getWidth(it.text) + pad end
    if total > A.W - 20 then
      pad = math.max(8, pad - (total - (A.W - 20)) / #items)
      total = 0
      for _, it in ipairs(items) do total = total + f:getWidth(it.text) + pad end
    end
    local x = (A.W - total) / 2
    for _, it in ipairs(items) do
      local w = f:getWidth(it.text) + pad
      out[#out + 1] = { id = it.id, text = it.text, x = x, y = y, w = w, font = f, on = it.on }
      x = x + w
    end
  end
  local y = 58
  if #seasons > 1 then
    local items = {}
    for _, sid in ipairs(seasons) do
      local S = G.Seasons.season(sid)
      -- вкладка сезона ведёт на его первый уровень
      items[#items + 1] = { id = S.levels[1], text = S.short or S.name, on = sid == cur }
    end
    row(items, y)
    y = y + 30
  end
  if cur then
    local items = {}
    for _, lid in ipairs(G.Seasons.season(cur).levels) do
      local L = G.Seasons.level(lid)
      items[#items + 1] = { id = lid, text = L.short or L.name, on = lid == board }
    end
    row(items, y)
  end
  return out
end

function MU.drawLb()
  textC("Лидеры", 0, 16, A.W, A.fonts.px20, { 0.98, 0.84, 0.55 })
  -- вкладки текстом, выбранная подчёркнута: сверху сезоны, под ними уровни выбранного сезона
  app.lbTabs = {}
  for i, t in ipairs(MU.lbTabsLayout()) do
    textC(t.text, t.x, t.y, t.w, t.font, t.on and { 1, 0.85, 0.5 } or { 0.6, 0.56, 0.64 })
    if t.on then
      local uw = math.min(t.w - 8, t.font:getWidth(t.text) + 8)
      lg.setColor(1, 0.85, 0.5); lg.rectangle("fill", t.x + t.w / 2 - uw / 2, t.y + 22, uw, 2)
    end
    app.lbTabs[i] = { t.id, { t.x, t.y - 6, t.w, 30 } }
  end
  local endless = app.lbBoard == "endless"
  local b = LB.boards[app.lbBoard]
  local function msg(t)
    lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
    lg.printf(t, 50, 380, A.W - 100, "center")
  end
  if not LB.web then
    msg(require("edition").leaderboard and "Таблица лидеров работает в версии для Telegram." or "Таблица лидеров появится позже.")
  elseif not b or (b.loading and not b.rows) then
    msg("Загрузка…")
  elseif b.err and not b.rows then
    msg("Не удалось загрузить таблицу. Проверьте интернет и откройте экран ещё раз.")
  elseif #b.rows == 0 then
    msg(endless and "Пока никто не записал рекорд бесконечной башни." or "Пока никто не записал рекорд башни.")
  else
    lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
    lg.print("Игрок", 76, 118)
    lg.printf(endless and "этаж · очки" or "очки", A.W - 260, 118, 230, "right")
    app.lbRows = {}
    local function row(r, y, mine)
      app.lbRows[#app.lbRows + 1] = { { 20, y - 2, A.W - 40, 30 }, r }
      if mine then lg.setColor(0.22, 0.17, 0.08, 0.95); lg.rectangle("fill", 20, y - 2, A.W - 40, 30, 8, 8) end
      lg.setFont(A.fonts.ui16b)
      lg.setColor(r.rank <= 3 and { 1, 0.8, 0.35 } or { 0.7, 0.66, 0.72 })
      lg.printf(tostring(r.rank), 20, y + 3, 44, "right")
      lg.setColor(mine and { 1, 0.9, 0.6 } or A.colors.text)
      local name = r.name
      while A.fonts.ui16b:getWidth(name) > 230 and #name > 1 do name = name:sub(1, -2) end
      lg.print(name, 76, y + 3)
      local hd = G.Heroes.list[r.hero]
      local tx = 76 + math.min(230, A.fonts.ui16b:getWidth(name)) + 8
      lg.setFont(A.fonts.ui12)
      -- сложность башни: Восхождение N (в бесконечной его нет)
      local rd = G.Seasons.diffOfAsc(r.asc)
      if not endless and rd > 1 then
        local tag = rd == 3 and "Лег" or "Гер"
        local tw = A.fonts.ui12:getWidth(tag)
        lg.setColor(0.55, 0.16, 0.14, 0.95); lg.rectangle("fill", tx, y + 6, tw + 10, 18, 4, 4)
        lg.setColor(1, 0.78, 0.7); lg.print(tag, tx + 5, y + 7)
        tx = tx + tw + 16
      end
      if hd then
        lg.setColor(A.colors.dim)
        lg.print(hd.name, tx, y + 7)
      end
      lg.setFont(A.fonts.ui16b); lg.setColor(1, 0.85, 0.5)
      local v = endless and (r.floor .. "  ·  " .. r.score) or tostring(r.score)
      lg.printf(v, A.W - 220, y + 3, (not endless and r.won) and 166 or 190, "right")
      if not endless and r.won then D.icon("px_trophy", A.W - 40, y + 15, 26) end
    end
    local y0, n = 140, math.min(#b.rows, 20)
    local meShown = false
    for i = 1, n do
      local r = b.rows[i]
      local mine = b.me and b.me.rank == r.rank and b.me.name == r.name
      if mine then meShown = true end
      row(r, y0 + (i - 1) * 32, mine)
    end
    if b.me and not meShown then
      lg.setColor(0.5, 0.45, 0.55); lg.printf("· · ·", 0, y0 + n * 32, A.W, "center")
      row(b.me, y0 + n * 32 + 22, true)
    end
    lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
    local note = "Всего игроков: " .. b.total
    if LB.tg == false then note = note .. "  ·  чтобы попасть в таблицу, играйте через Telegram-бота" end
    lg.printf(note, 20, 846, A.W - 40, "center")
  end
  app.backRect = cta(A.W / 2 - 100, 884, 200, 50, "Назад", { 0.35, 0.3, 0.5 }, A.fonts.px14)
  if app.lbSel then MU.drawLbBuild(app.lbSel, endless) end
end

-- сборка игрока: предметы рекордного забега с количеством
function MU.drawLbBuild(r, endless)
  lg.setColor(0, 0, 0, 0.75)
  lg.rectangle("fill", 0, 0, A.W, A.H)
  local per, cell = 7, 66
  local rowsN = math.max(1, math.ceil(#r.items / per))
  local ph = 120 + rowsN * cell + 70 + (r.uid and 40 or 0)
  local py = math.max(60, (A.H - ph) / 2)
  lg.setColor(0.1, 0.08, 0.12, 0.98)
  lg.rectangle("fill", 16, py, A.W - 32, ph, 12, 12)
  app.lbPanel = { 16, py, A.W - 32, ph }
  local hd = G.Heroes.list[r.hero]
  textC(r.rank .. ". " .. r.name, 16, py + 14, A.W - 32, A.fonts.ui22b, { 1, 0.9, 0.6 })
  lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
  lg.printf((hd and hd.name .. "  ·  " or "") .. (endless and ("этаж " .. r.floor .. "  ·  ") or "") .. r.score .. " очков" .. (r.won and "  ·  победа" or ""), 16, py + 48, A.W - 32, "center")
  if not endless then
    local a = r.asc or 0
    lg.setColor(a > 0 and { 1, 0.6, 0.5 } or A.colors.dim)
    lg.printf("Сложность: " .. G.Seasons.DIFFS[G.Seasons.diffOfAsc(a)].name, 16, py + 70, A.W - 32, "center")
  end
  app.lbItemRects = {}
  if #r.items == 0 then
    lg.printf("Предметов нет.", 16, py + 100, A.W - 32, "center")
  end
  local x0 = (A.W - per * cell) / 2
  for i, it in ipairs(r.items) do
    local cx = x0 + ((i - 1) % per) * cell + cell / 2
    local cy = py + 100 + math.floor((i - 1) / per) * cell + cell / 2
    if G.Items.list[it.id] then
      if app.lbItem == it.id then lg.setColor(1, 0.85, 0.5, 0.25); lg.circle("fill", cx, cy, 28) end
      D.itemIcon(it.id, cx, cy, 40)
      if it.n > 1 then
        lg.setColor(0.08, 0.06, 0.1, 0.95); lg.circle("fill", cx + 18, cy + 18, 11)
        lg.setFont(A.fonts.ui12); lg.setColor(1, 0.9, 0.6)
        lg.printf(tostring(it.n), cx + 7, cy + 11, 22, "center")
      end
      app.lbItemRects[#app.lbItemRects + 1] = { { cx - cell / 2, cy - cell / 2, cell, cell }, it.id }
    end
  end
  local def = app.lbItem and G.Items.list[app.lbItem]
  local ty = py + 100 + rowsN * cell + 8
  if def then
    lg.setFont(A.fonts.ui16b); lg.setColor(D.itemColor(app.lbItem))
    lg.printf(def.name, 30, ty, A.W - 60, "center")
    lg.setFont(A.fonts.ui12); lg.setColor(A.colors.text)
    lg.printf(def.desc, 30, ty + 22, A.W - 60, "center")
  end
  app.lbRoomRect = nil
  if r.uid then
    textC("Комната игрока ›", 16, ty + 58, A.W - 32, A.fonts.ui16b, { 0.75, 0.9, 1 })
    app.lbRoomRect = { A.W / 2 - 120, ty + 48, 240, 40 }
  end
end

function MU.pressLb(vx, vy)
  if app.lbSel then
    if inRect(vx, vy, app.lbRoomRect) and MU.NET then
      MU.NET.getRoom({ uid = app.lbSel.uid, name = app.lbSel.name })
      return
    end
    for _, ir in ipairs(app.lbItemRects or {}) do
      if inRect(vx, vy, ir[1]) then app.lbItem = ir[2]; return end
    end
    if not inRect(vx, vy, app.lbPanel) then app.lbSel = nil; app.lbItem = nil end
    return
  end
  for _, rr in ipairs(app.lbRows or {}) do
    if inRect(vx, vy, rr[1]) then app.lbSel = rr[2]; app.lbItem = nil; return end
  end
  for _, t in ipairs(app.lbTabs or {}) do
    if inRect(vx, vy, t[2]) and app.lbBoard ~= t[1] then MU.openLb(t[1]); return end
  end
  MU.pressBack(vx, vy)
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
      lg.setColor(ok and { 0.18, 0.12, 0.08 } or { 0.7, 0.65, 0.7 })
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
  lg.printf((G.endless(s) and ("Этаж " .. s.level.idx) or ("Этаж " .. s.level.idx .. "/" .. G.floors(s))) .. " · Счёт " .. (s.score or 0) .. ((s.diff or 1) > 1 and (" · " .. G.Seasons.DIFFS[s.diff].name) or ""), 24, 180, A.W - 48, "center")
  if rep.newBest then
    local k = 0.75 + 0.25 * math.sin(love.timer.getTime() * 6)
    textC("Новый рекорд!", 24, 206, A.W - 48, A.fonts.px10, { 1, 0.85 * k, 0.3 })
  end
  -- картинка: герой и тот, кто его сразил (или герой-победитель)
  do
    local cx, cy = A.W / 2, 312
    local hid = s.heroId or "wanderer"
    local hasDecor = rep.decor and #rep.decor > 0
    if s.won then
      D.hero({ x = hasDecor and cx - 80 or cx, y = cy, sx = 0.6, sy = 0.6, rot = 0.03 }, G.Heroes.list[hid].name, hid)
    else
      local k = s.lastHit
      D.hero({ x = cx - 48, y = cy + 6, sx = 0.6, sy = 0.6, rot = -0.32 }, G.Heroes.list[hid].name, hid)
      if k then
        -- карта создаётся один раз на экран: фаза анимации спрайта привязана к самой таблице карты
        -- (новая таблица в каждом кадре — новая случайная фаза, анимация мелькала)
        local card = rw.killerCard
        if not card then
          card = { kind = k.kind == "boss" and "enemy" or k.kind, id = k.id, v = k.v, zone = k.zone }
          if k.kind == "boss" or not (G.Enemies.list[k.id]) then card = { kind = "boss", id = k.id, name = k.name, v = k.v } end
          rw.killerCard = card
        end
        if card.kind == "boss" then
          D.card(card, { x = cx + 48, y = cy - 4, sx = 0.6, sy = 0.6, rot = 0.14, narrow = true })
        else
          D.card(card, { x = cx + 48, y = cy - 4, sx = 0.6, sy = 0.6, rot = 0.14 })
        end
      end
    end
  end
  -- вещь для Комнаты: рядом с героем
  if rep.decor and #rep.decor > 0 then
    local R = require("core.data.room")
    for i, d in ipairs(rep.decor) do
      local it = R.byId[d.id]
      local x = s.won and (A.W / 2 + 80) or (A.W / 2 + 150)
      local y = 300 + (i - 1) * 40 - (#rep.decor - 1) * 20
      if #rep.decor == 1 then MU.RM.icon(d.id, x, 300, 84) else MU.RM.icon(d.id, x - 40 + (i - 1) * 40, 300, 50) end
      if i == #rep.decor then
        lg.setFont(A.fonts.ui12)
        lg.setColor(d.dup and A.colors.dim or MU.RM.RCOL[it.rarity])
        lg.printf(d.dup and ("+" .. d.coins .. " монет") or it.name, x - 90, 356, 180, "center")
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
      lg.push(); lg.translate(A.W / 2, ry + 80); lg.scale(sc)
      lg.setColor(0.07, 0.06, 0.08); lg.circle("fill", 0, 0, 40)
      lg.setLineWidth(2); lg.setColor(0.85, 0.62, 0.22); lg.circle("line", 0, 0, 40)
      if icon then D.icon(icon, 0, 0, 56) end
      lg.pop()
      textC(name, 24, ry + 128, A.W - 48, A.fonts.ui16b, { 0.6, 1, 0.6 }, k)
    end
    if #rw.reveals > 1 then
      lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
      lg.printf("×" .. #rw.reveals, 24, ry + 151, A.W - 48, "center")
    end
  elseif rw.done then
    local nl, nr = nextReward(app.profile)
    if nr then
      local name, icon = rewardInfo(nr)
      lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
      lg.printf("Ур. " .. nl, 24, ry + 20, A.W - 48, "center")
      if icon then D.icon(icon, A.W / 2, ry + 80, 56) end
      textC(name, 24, ry + 120, A.W - 48, A.fonts.ui16b, { 0.85, 0.75, 1 })
    end
  end
  if (rep.ash or 0) > 0 or (rep.coins or 0) > 0 then
    -- пепел и монеты для Комнаты: значки с числами
    local f = A.fonts.ui16b
    local at, ct = "+" .. (rep.ash or 0), "+" .. (rep.coins or 0)
    local aw = 20 + f:getWidth(at) + 30 + 22 + f:getWidth(ct)
    local x0 = (A.W - aw) / 2
    lg.setFont(f)
    D.ember(x0 + 6, 711, 8)
    lg.setColor(1, 0.72, 0.42)
    lg.print(at, x0 + 20, 700)
    local cx = x0 + 20 + f:getWidth(at) + 30
    D.icon("coin", cx + 9, 711, 18)
    lg.setColor(1, 0.85, 0.4)
    lg.print(ct, cx + 22, 700)
  end
  if rep.diffUnlocked and rw.done then
    textC("Открыта сложность: " .. G.Seasons.DIFFS[rep.diffUnlocked].name .. "!", 24, 728, A.W - 48, A.fonts.ui16b, { 1, 0.5, 0.4 })
  elseif rw.near and rw.done then
    lg.setFont(A.fonts.ui14)
    lg.setColor(1, 0.75, 0.5)
    lg.printf("Ещё чуть-чуть: «" .. rw.near.a.name .. "» " .. rw.near.v .. "/" .. rw.near.a.goal, 24, 728, A.W - 48, "center")
  end
  -- победа: поделиться (под панелью)
  app.shareRect = nil
  if rw.done and s.won then
    app.shareRect = cta(50, 886, A.W - 100, 58, rw.copied and "Скопировано" or "Поделиться победой", nil, A.fonts.px14, true)
  end
  if rw.done then
    app.againRect = cta(50, 760, (A.W - 120) / 2, 70, "Ещё раз", nil, A.fonts.px14)
    app.menuRect = cta(70 + (A.W - 120) / 2, 760, (A.W - 120) / 2, 70, "Меню", { 0.35, 0.3, 0.5 }, A.fonts.px14)
  else
    app.againRect, app.menuRect = nil, nil
  end
end

function MU.pressRewards(vx, vy)
  local rw = MU.rw
  if not rw then return end
  if not rw.done then rw.fast = true; return end
  if app.shareRect and inRect(vx, vy, app.shareRect) then
    local s = rw.s
    local hd = G.Heroes.list[s.heroId or "wanderer"]
    local items = {}
    for i = 1, math.min(4, #s.items) do
      local d = G.Items.list[s.items[i].id]
      if d and not d.cursed then items[#items + 1] = d.name end
    end
    local txt = "🏆 Башня пройдена! Герой: " .. hd.name .. " · счёт " .. (s.score or 0)
      .. ((s.diff or 1) > 1 and (" · " .. G.Seasons.DIFFS[s.diff].name) or "")
      .. (#items > 0 and ("\nСборка: " .. table.concat(items, ", ")) or "")
      .. "\nПройдёшь выше?"
    if PL.share(txt) then rw.copied = true end
    return
  end
  if inRect(vx, vy, app.againRect) then MU.rw = nil; return "again" end
  if inRect(vx, vy, app.menuRect) then MU.rw = nil; return "menu" end
end

return MU
