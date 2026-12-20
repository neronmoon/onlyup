-- Комната: изометрическая сцена с вещами, добытыми в башнях. Свою можно обставлять,
-- чужие — смотреть (вкладка «Гости»). Только оформление.
-- Вещи — спрайты из assets/room/atlas.png (пак bongseng), пол и стены — цветные плоскости.
local A = require("client.assets")
local R = require("core.data.room")
local Seasons = require("core.data.seasons")
local Enemies = require("core.data.enemies")
local lg = love.graphics

local RM = { tab = "items", scroll = 0, sel = nil, drag = nil, visit = nil, toastT = 0 }
local app, D, PF, NET

local HW, HH = 27, 13.5          -- полуклетка (родные пиксели пака)
local WALL_H = 166               -- высота стен (двери пака ~156 px)
local SCALES = { 1.5, 1.15, 0.92 }
local ROOM_TOP = 92              -- верх стен
local PANEL_Y = 640              -- вкладки
local atlas, quads

-- атласы: общий (пак bongseng, не в git) и свои у сезонных паков (assets/seasons/<id>/room.png)
local function loadAtlas()
  if atlas then return end
  quads = {}
  local files = { { "assets/room/atlas.png", "assets/room/atlas.txt" } }
  for _, pack in ipairs(require("core.data.packs").list) do
    files[#files + 1] = { "assets/seasons/" .. pack.id .. "/room.png", "assets/seasons/" .. pack.id .. "/room.txt" }
  end
  for _, f in ipairs(files) do
    if love.filesystem.getInfo(f[1]) and love.filesystem.getInfo(f[2]) then
      local img = lg.newImage(f[1])
      img:setFilter("nearest", "nearest")
      atlas = atlas or img
      for line in love.filesystem.lines(f[2]) do
        local n, x, y, w, h = line:match("^(%S+) (%d+) (%d+) (%d+) (%d+)")
        if n then quads[n] = { img = img, q = lg.newQuad(tonumber(x), tonumber(y), tonumber(w), tonumber(h), img:getDimensions()), w = tonumber(w), h = tonumber(h) } end
      end
    end
  end
  atlas = atlas or true
end

local function spriteOf(it, rot, wallSide)
  local side = "_l"
  -- спиной: rot 2 — разворот вида 0, rot 3 — разворот вида 1 (у некоторых вещей пак подписал стороны наоборот)
  if rot == 2 or rot == 3 then
    local b = ((rot == 2) ~= (it.backSwap == true)) and "_br" or "_bl"
    if quads[it.id .. b] then return quads[it.id .. b] end
  end
  -- спрайты пака «left» нарисованы для правой стены, «right» — для левой
  if wallSide then side = (wallSide == 1) and "_r" or "_l"
  elseif rot % 2 == 1 then side = "_r" end
  return quads[it.id .. side] or quads[it.id .. "_l"]
end

-- рисует спрайт: низ по центру в (x, y)
local function drawQ(q, x, y, k, a, tint)
  if not q then return end
  local c = tint or { 1, 1, 1 }
  lg.setColor(c[1], c[2], c[3], a or 1)
  lg.draw(q.img, q.q, math.floor(x - q.w * k / 2 + 0.5), math.floor(y - q.h * k + 0.5), 0, k, k)
end

function RM.init(a, deps)
  app = a
  D, PF, NET = deps.D, deps.PF, deps.NET
end

local function myRoom()
  local p = app.profile
  p.room = R.normalize(p.room or R.newRoom())
  return p.room
end

-- что сейчас на экране: своя комната или чужая
local function cur()
  if RM.visit then return RM.visit.room, RM.visit.trophies end
  return myRoom(), app.profile.trophies or {}
end

-- геометрия комнаты
local G0 = {}
local function geo(room)
  local n = R.SIZES[room.size or 1].n
  local k = SCALES[room.size or 1]
  G0.n, G0.k = n, k
  G0.cx = A.W / 2
  G0.oy = ROOM_TOP + WALL_H * k + (RM.visit and 110 or 0)
  -- комната 10×10 ниже вкладок не влезает: прижимаем
  local bottom = G0.oy + 2 * n * HH * k
  if bottom > PANEL_Y - 26 then G0.oy = G0.oy - (bottom - (PANEL_Y - 26)) end
  return G0
end
local function iso(i, j) return G0.cx + (i - j) * HW * G0.k, G0.oy + (i + j) * HH * G0.k end
local function cellAt(sx, sy)
  local u = (sx - G0.cx) / (HW * G0.k)
  local v = (sy - G0.oy) / (HH * G0.k)
  return (u + v) / 2, (v - u) / 2
end

-- экранная точка угла клетки (i, j) для комнаты room (для тестов ввода)
function RM.screenOf(room, i, j) geo(room); return iso(i, j) end

local function shade(c, m) return { c[1] * m, c[2] * m, c[3] * m } end

local function drawShell(room)
  local n, k = G0.n, G0.k
  local fl = (R.FLOOR_BY[room.floor] or R.FLOORS[1]).c
  local wl = (R.WALL_BY[room.wall] or R.WALLS[1]).c
  local H = WALL_H * k
  local x00, y00 = iso(0, 0)
  local xn0, yn0 = iso(n, 0)
  local x0n, y0n = iso(0, n)
  local xnn, ynn = iso(n, n)
  -- стены: левая темнее
  lg.setColor(shade(wl, 0.8))
  lg.polygon("fill", x00, y00, x0n, y0n, x0n, y0n - H, x00, y00 - H)
  lg.setColor(wl)
  lg.polygon("fill", x00, y00, xn0, yn0, xn0, yn0 - H, x00, y00 - H)
  -- плинтус и верхний край
  lg.setColor(shade(wl, 0.55))
  lg.polygon("fill", x00, y00, x0n, y0n, x0n, y0n - 5 * k, x00, y00 - 5 * k)
  lg.polygon("fill", x00, y00, xn0, yn0, xn0, yn0 - 5 * k, x00, y00 - 5 * k)
  lg.setColor(1, 1, 1, 0.35)
  lg.setLineWidth(2)
  lg.line(x0n, y0n - H, x00, y00 - H, xn0, yn0 - H)
  lg.setColor(0, 0, 0, 0.18)
  lg.line(x00, y00 - H, x00, y00)
  -- торцы стен
  lg.setColor(shade(wl, 0.6))
  lg.polygon("fill", x0n, y0n, x0n - 4 * k, y0n - 2 * k, x0n - 4 * k, y0n - H - 2 * k, x0n, y0n - H)
  lg.polygon("fill", xn0, yn0, xn0 + 4 * k, yn0 - 2 * k, xn0 + 4 * k, yn0 - H - 2 * k, xn0, yn0 - H)
  -- пол с торцом
  local th = 7 * k
  lg.setColor(shade(fl, 0.5))
  lg.polygon("fill", x0n, y0n, xnn, ynn, xnn, ynn + th, x0n, y0n + th)
  lg.setColor(shade(fl, 0.65))
  lg.polygon("fill", xnn, ynn, xn0, yn0, xn0, yn0 + th, xnn, ynn + th)
  lg.setColor(fl)
  lg.polygon("fill", x00, y00, xn0, yn0, xnn, ynn, x0n, y0n)
  -- доски/плитки: шахматка и линии
  for i = 0, n - 1 do
    for j = 0, n - 1 do
      if (i + j) % 2 == 1 then
        local ax, ay = iso(i, j)
        local bx, by = iso(i + 1, j)
        local cx, cy = iso(i + 1, j + 1)
        local dx, dy = iso(i, j + 1)
        lg.setColor(0, 0, 0, 0.05)
        lg.polygon("fill", ax, ay, bx, by, cx, cy, dx, dy)
      end
    end
  end
  lg.setLineWidth(1)
  lg.setColor(0, 0, 0, 0.09)
  for t = 1, n - 1 do
    local ax, ay = iso(t, 0); local bx, by = iso(t, n); lg.line(ax, ay, bx, by)
    ax, ay = iso(0, t); bx, by = iso(n, t); lg.line(ax, ay, bx, by)
  end
  -- тень стен на полу
  lg.setColor(0, 0, 0, 0.12)
  lg.polygon("fill", x00, y00, x0n, y0n, x0n + 10 * k, y0n + 5 * k, x00 + 10 * k, y00 + 5 * k)
end

-- трофеи уровней: боссы на полке у левой стены
local function drawTrophies(tr)
  local list = {}
  for _, sid in ipairs(Seasons.order) do
    local S = Seasons.season(sid)
    for _, lid in ipairs(S.levels or {}) do
      local L = Seasons.level(lid)
      if tr[lid] and L and L.final then list[#list + 1] = { lid = lid, boss = L.final, d = tr[lid] } end
    end
  end
  if #list == 0 then return end
  local n, k = G0.n, G0.k
  for i, t in ipairs(list) do
    if i > n then break end
    local wx, wy = iso(0, i - 0.5)
    wy = wy - WALL_H * k * 0.62
    -- полка из пака (настенная, левая стена)
    local sq = quads and quads.wall_shelf_r
    if sq then drawQ(sq, wx, wy + sq.h * k * 0.5, k, 1) end
    local name = D.S.boss[t.boss]
    if type(name) == "table" then name = name[1] end
    if name and D.S.has(name) then
      local sc = D.S.fit(name, 20 * k, 22 * k, 0.5, 3)
      local glow = ({ { 0.85, 0.85, 0.85 }, { 0.6, 0.8, 1 }, { 1, 0.82, 0.35 } })[t.d] or { 1, 1, 1 }
      lg.setColor(glow[1], glow[2], glow[3], 0.35)
      lg.circle("fill", wx + 1 * k, wy - 5 * k, 10 * k)
      lg.setColor(1, 1, 1)
      D.S.draw(name, wx + 1 * k, wy + 4 * k, { scale = sc })
    end
  end
end

local function footprint(p)
  local it = R.byId[p.id]
  local w, d = R.footprint(it, p.rot)
  return w, d
end

local function wallPos(side, x)
  local wx, wy
  if side == 1 then wx, wy = iso(0, x + 0.5) else wx, wy = iso(x + 0.5, 0) end
  return wx, wy - WALL_H * G0.k * 0.3
end

-- низ настенной вещи: высокие (двери, зеркала в рост) стоят на полу, остальные висят
function RM.wallBottom(side, x, q, high)
  local k = G0.k
  local wx, wy
  if side == 1 then wx, wy = iso(0, x + 0.5) else wx, wy = iso(x + 0.5, 0) end
  if q.h > WALL_H * 0.62 then return wx, wy + 2 * k end
  -- кондиционер, фонарик — под потолком
  if high then return wx, wy - WALL_H * k + q.h * k + 14 * k end
  return wx, wy - WALL_H * k * 0.3 + q.h * k / 2
end

local function drawItem(room, p, a, tint, ox, oy)
  local it = R.byId[p.id]
  if not it then return end
  local k = G0.k
  if it.kind == "wall" then
    local q = spriteOf(it, 0, p.wall or 1)
    if q then
      local bx, by = RM.wallBottom(p.wall or 1, p.x, q, it.high)
      drawQ(q, bx + (ox or 0), by + (oy or 0), k, a, tint)
    end
    return
  end
  if it.kind == "garland" then
    local q = spriteOf(it, 0)
    local x0, y0 = iso(0, 0)
    if q then
      local kk = k * math.min(1, (G0.n * HW * 2) / q.w * 0.9)
      drawQ(q, x0 + (ox or 0), y0 - WALL_H * k + q.h * kk + 6 * k + (oy or 0), kk, a, tint)
    end
    return
  end
  local w, d = footprint(p)
  local lx, _ = iso(p.x, p.y + d)
  local rx, _ = iso(p.x + w, p.y)
  local _, by = iso(p.x + w, p.y + d)
  -- на подставке (стопкой) — выше на высоту всех подставок; у призрака высота задана заранее
  local lift = (p.lift or R.liftOf(room, p)) * k
  local q = spriteOf(it, p.rot)
  drawQ(q, (lx + rx) / 2 + (ox or 0), by - lift - (it.kind == "carpet" and 0 or 2 * k) + (oy or 0), k, a, tint)
end

local function diamond(x, y, w, d, col, mode)
  local ax, ay = iso(x, y)
  local bx, by = iso(x + w, y)
  local cx, cy = iso(x + w, y + d)
  local dx, dy = iso(x, y + d)
  lg.setColor(col)
  lg.polygon(mode or "fill", ax, ay, bx, by, cx, cy, dx, dy)
end

-- нижняя вещь стопки (стоит на полу) и на каком этаже стопки стоит p
local function rootOf(room, p)
  local r, lvl, h = p, 0, R.hostOf(room, p)
  while h and lvl < 20 do r, lvl, h = h, lvl + 1, R.hostOf(room, h) end
  return r, lvl
end

local function depthOf(room, p)
  local it = R.byId[p.id]
  if it.kind == "carpet" then return -1000 + p.x + p.y end
  local root, lvl = rootOf(room, p)
  local w, d = footprint(root)
  local base = (root.x + w) + (root.y + d) + (root.x - root.y) * 0.0001
  if lvl == 0 then return base end
  return base + lvl * 0.01 + (p.x + p.y) * 0.001
end

-- Порядок рисования вещей на полу. Сумма координат угла (depthOf) ошибается для больших вещей:
-- стул перед краем кровати 3×3 получал меньшую глубину, и кровать рисовалась поверх него.
-- Правило изометрии: A позади B, если A целиком дальше по одной из осей (A.x+w <= B.x или A.y+d <= B.y).
-- Стопки сравниваются по нижней вещи; внутри стопки подставка раньше того, что на ней, а соседи
-- на одной подставке — по своим клеткам. Порядок — топологическая сортировка; при равенстве и для ковров — depthOf.
function RM.drawOrder(room, list)
  local n = #list
  local info, dep = {}, {}
  for i, p in ipairs(list) do
    local root, lvl = rootOf(room, p)
    local up = {}
    local h, g = R.hostOf(room, p), 0
    while h and g < 20 do up[h] = true; h, g = R.hostOf(room, h), g + 1 end
    local w, d = footprint(p)
    local rw, rd = footprint(root)
    info[i] = { x = p.x, y = p.y, w = w, d = d, root = root, lvl = lvl, up = up,
      rx = root.x, ry = root.y, rw = rw, rd = rd, carpet = R.byId[p.id].kind == "carpet" }
    dep[i] = depthOf(room, p)
  end
  local function behind(i, j) -- i рисуется раньше j?
    local a, b = info[i], info[j]
    if a.carpet ~= b.carpet then return a.carpet end
    if a.carpet then return false end
    if b.up[list[i]] then return true end   -- i — подставка (на любой высоте) под j
    if a.up[list[j]] then return false end
    if a.root == b.root then
      if a.x + a.w <= b.x or a.y + a.d <= b.y then return true end
      if b.x + b.w <= a.x or b.y + b.d <= a.y then return false end
      return a.lvl < b.lvl
    end
    return a.rx + a.rw <= b.rx or a.ry + a.rd <= b.ry
  end
  local indeg, out = {}, {}
  for i = 1, n do indeg[i], out[i] = 0, {} end
  for i = 1, n do
    for j = 1, n do
      if i ~= j and behind(i, j) and not behind(j, i) then out[i][#out[i] + 1] = j; indeg[j] = indeg[j] + 1 end
    end
  end
  local res, done = {}, {}
  for _ = 1, n do
    local best
    for i = 1, n do
      if not done[i] and indeg[i] == 0 and (not best or dep[i] < dep[best]) then best = i end
    end
    if not best then -- цикл (так стоять не должно): берём самую дальнюю по старой глубине
      for i = 1, n do if not done[i] and (not best or dep[i] < dep[best]) then best = i end end
    end
    done[best] = true
    res[#res + 1] = list[best]
    for _, j in ipairs(out[best]) do indeg[j] = indeg[j] - 1 end
  end
  return res
end

local function drawRoom(room, tr, hideP)
  geo(room)
  drawShell(room)
  if tr then drawTrophies(tr) end
  -- стены и гирлянда
  for _, p in ipairs(room.placed) do
    local it = R.byId[p.id]
    if it and (it.kind == "wall") and p ~= hideP then drawItem(room, p, nil, (RM.sel == p) and { 1, 1, 0.8 } or nil) end
  end
  -- выделение под вещью
  if RM.sel and not RM.visit and RM.sel ~= hideP then
    local it = R.byId[RM.sel.id]
    if it and it.kind ~= "wall" and it.kind ~= "garland" then
      local w, d = footprint(RM.sel)
      diamond(RM.sel.x, RM.sel.y, w, d, { 1, 0.85, 0.4, 0.28 })
      lg.setLineWidth(2)
      diamond(RM.sel.x, RM.sel.y, w, d, { 1, 0.85, 0.4, 0.9 }, "line")
    end
  end
  local list = {}
  for _, p in ipairs(room.placed) do
    local it = R.byId[p.id]
    if it and it.kind ~= "wall" and it.kind ~= "garland" and p ~= hideP then list[#list + 1] = p end
  end
  list = RM.drawOrder(room, list)
  for _, p in ipairs(list) do drawItem(room, p, nil, (RM.sel == p) and { 1, 1, 0.82 } or nil) end
  for _, p in ipairs(room.placed) do
    local it = R.byId[p.id]
    if it and it.kind == "garland" and p ~= hideP then drawItem(room, p) end
  end
  -- свет
  local L = room.light or 1
  if L >= 2 then
    local x00, y00 = iso(0, 0)
    lg.setColor(1, 0.75, 0.4, L == 3 and 0.13 or 0.08)
    lg.rectangle("fill", 0, ROOM_TOP - 20, A.W, PANEL_Y - ROOM_TOP)
    if L == 3 then
      -- огоньки по верху стен
      local n = G0.n
      local t = love.timer.getTime()
      for s = 0, n * 2 do
        local f = s / 2
        local ax, ay = iso(0, f)
        local bx, by = iso(f, 0)
        for side, pt in ipairs({ { ax, ay }, { bx, by } }) do
          local ph = (s * 1.7 + side) % 3
          local cols = { { 1, 0.4, 0.35 }, { 1, 0.85, 0.35 }, { 0.45, 0.85, 1 } }
          local c = cols[math.floor(ph) + 1]
          local y = pt[2] - WALL_H * G0.k + 4 * G0.k + math.sin(f * 2.2) * 2
          lg.setColor(c[1], c[2], c[3], 0.25)
          lg.circle("fill", pt[1], y, 5)
          lg.setColor(c[1], c[2], c[3], 0.9)
          lg.circle("fill", pt[1], y, 2)
        end
      end
    end
  end
end

---------------------------------------------------------------- открытие
function RM.open()
  loadAtlas()
  RM.visit, RM.sel, RM.drag, RM.press = nil, nil, nil, nil
  RM.tab = RM.tab or "items"
  app.scene = "room"
  app.dirty = true
end

function RM.openVisit(name, room, tr)
  loadAtlas()
  RM.visit = { name = name, room = room, trophies = tr or {}, from = app.scene ~= "room" and app.scene or nil }
  RM.sel, RM.drag = nil, nil
  app.scene = "room"
  app.dirty = true
end

local function save()
  local p = app.profile
  p.t = os.time()
  if not PF.readonly then PF.save(p) end
  if NET and NET.pushRoom then NET.pushRoom(p) end
end

local function toast(msg) RM.toast, RM.toastT = msg, 2.2 end

---------------------------------------------------------------- панель
local function freeCount(id)
  local p = app.profile
  return ((p.decor or {})[id] or 0) - R.placedCount(myRoom(), id)
end

-- список вещей для полосы: сначала доступные, потом расставленные
local function stripList()
  local out = {}
  local p = app.profile
  for _, it in ipairs(R.items) do
    if (p.decor or {})[it.id] and p.decor[it.id] > 0 then out[#out + 1] = it end
  end
  return out
end

local CELL_W, CELL_H = 104, 116
-- подпись вещи в сетке: не больше двух строк шириной в ячейку (при нужде строки чуть сжаты по ширине)
function RM.nameLines(name)
  local f = A.fonts.ui12
  local _, nl = f:getWrap(name, CELL_W - 8)
  local w = 0
  for _, s in ipairs(nl) do w = math.max(w, f:getWidth(s)) end
  if #nl <= 2 and w <= CELL_W - 8 then return nl, 1 end
  return D.twoLines(name, f, CELL_W - 8)
end
local ROWS_Y = PANEL_Y + 56

local function textC(s, x, y, w, font, col)
  lg.setFont(font); lg.setColor(col)
  lg.printf(s, x, y, w, "center")
end

local function drawItemsTab()
  local list = stripList()
  local p = app.profile
  if #list == 0 then
    lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
    lg.printf("Пока пусто. Вещи падают с финальных боссов.", 40, ROWS_Y + 30, A.W - 80, "center")
    return
  end
  local cols = math.ceil(#list / 2)
  RM.maxScroll = math.max(0, cols * CELL_W - (A.W - 20))
  RM.scroll = math.max(0, math.min(RM.maxScroll, RM.scroll))
  RM.cells = {}
  local osx, osy, osw, osh = lg.getScissor()
  local x1, y1 = lg.transformPoint(0, ROWS_Y)
  local x2, y2 = lg.transformPoint(A.W, ROWS_Y + 2 * CELL_H + 4)
  lg.intersectScissor(x1, y1, x2 - x1, y2 - y1)
  for i, it in ipairs(list) do
    local c = math.floor((i - 1) / 2)
    local r = (i - 1) % 2
    local x = 10 + c * CELL_W - RM.scroll
    local y = ROWS_Y + r * CELL_H
    if x > -CELL_W and x < A.W then
      local free = freeCount(it.id)
      local rc = ({ common = { 0.75, 0.72, 0.68 }, rare = { 0.5, 0.75, 1 }, gold = { 1, 0.8, 0.35 } })[it.rarity]
      lg.setColor(rc[1], rc[2], rc[3], 0.1)
      lg.rectangle("fill", x + 4, y + 4, CELL_W - 8, CELL_H - 8, 8, 8)
      local q = spriteOf(it, 0)
      if q then
        local kk = math.min(2, (CELL_W - 26) / q.w, (CELL_H - 54) / q.h)
        drawQ(q, x + CELL_W / 2, y + CELL_H - 42, kk, free > 0 and 1 or 0.35)
      end
      -- подпись в две строки внизу ячейки (длинные имена не вылезают за плашку)
      local nf = A.fonts.ui12
      lg.setFont(nf)
      lg.setColor(rc[1], rc[2], rc[3], free > 0 and 1 or 0.5)
      local nl, nk = RM.nameLines(it.name)
      local lh = nf:getHeight() - 2
      local ny = y + CELL_H - 8 - #nl * lh - (#nl == 1 and 6 or 0)
      for li, s in ipairs(nl) do
        local sw = nf:getWidth(s) * nk
        lg.print(s, x + CELL_W / 2 - sw / 2, ny + (li - 1) * lh, 0, nk, 1)
      end
      if free > 1 then
        lg.setColor(1, 0.9, 0.7)
        lg.print("×" .. free, x + CELL_W - 30, y + 8)
      end
      RM.cells[#RM.cells + 1] = { x = x, y = y, it = it, free = free }
    end
  end
  if osx then lg.setScissor(osx, osy, osw, osh) else lg.setScissor() end
end

local function canAfford(price) return (app.profile.coins or 0) >= price end

local function drawFinishTab()
  local room = myRoom()
  RM.fin = {}
  local y = ROWS_Y + 6
  local function row(label, list, curId, kind)
    lg.setFont(A.fonts.ui14b or A.fonts.ui16b); lg.setColor(0.9, 0.82, 0.7)
    lg.print(label, 24, y + 8)
    for i, f in ipairs(list) do
      local x = 110 + (i - 1) * 70
      local own = room.own[f.id]
      lg.setColor(0, 0, 0, 0.35)
      lg.circle("fill", x + 1, y + 20, 17)
      lg.setColor(f.c)
      lg.circle("fill", x, y + 18, 16)
      if curId == f.id then
        lg.setLineWidth(3); lg.setColor(1, 0.85, 0.45); lg.circle("line", x, y + 18, 21)
      end
      lg.setFont(A.fonts.ui12)
      lg.setColor(own and A.colors.dim or (canAfford(f.price) and { 1, 0.85, 0.45 } or { 0.6, 0.5, 0.45 }))
      lg.printf(own and f.name or tostring(f.price), x - 34, y + 40, 68, "center")
      RM.fin[#RM.fin + 1] = { x = x, y = y + 18, kind = kind, f = f }
    end
    y = y + 70
  end
  row("Пол", R.FLOORS, room.floor, "floor")
  row("Стены", R.WALLS, room.wall, "wall")
  -- размер и свет — строками с ценой
  local nextSize = R.SIZES[(room.size or 1) + 1]
  local n = R.SIZES[room.size or 1].n
  lg.setFont(A.fonts.ui14)
  local have = R.collected(app.profile.decor)
  if nextSize then
    local ok = have >= nextSize.need
    lg.setColor(ok and canAfford(nextSize.price) and { 1, 0.85, 0.5 } or A.colors.dim)
    lg.printf("Расширить " .. n .. "×" .. n .. " до " .. nextSize.n .. "×" .. nextSize.n .. ":  " .. nextSize.price .. " монет" .. (ok and "" or ("  ·  нужно вещей " .. have .. "/" .. nextSize.need)), 20, y + 2, A.W - 40, "center")
    RM.sizeRect = { 20, y - 6, A.W - 40, 32 }
  else
    lg.setColor(A.colors.dim)
    lg.printf("Комната " .. n .. "×" .. n .. " — самая большая", 20, y + 2, A.W - 40, "center")
    RM.sizeRect = nil
  end
  y = y + 34
  local nl = R.LIGHTS[(room.light or 1) + 1]
  if nl then
    lg.setColor(canAfford(nl.price) and { 1, 0.85, 0.5 } or A.colors.dim)
    lg.printf("Свет «" .. R.LIGHTS[room.light or 1].name .. "» на «" .. nl.name .. "»:  " .. nl.price .. " монет", 20, y + 2, A.W - 40, "center")
    RM.lightRect = { 20, y - 6, A.W - 40, 32 }
  else
    lg.setColor(A.colors.dim)
    lg.printf("Свет «" .. R.LIGHTS[room.light or 1].name .. "»", 20, y + 2, A.W - 40, "center")
    RM.lightRect = nil
  end
end

local function drawGuestsTab()
  RM.guestRows = {}
  local list = NET and NET.rooms and NET.rooms.list
  local y = ROWS_Y
  lg.setFont(A.fonts.ui16b); lg.setColor(1, 0.85, 0.5)
  lg.printf("Случайная комната", 0, y + 4, A.W, "center")
  RM.randomRect = { A.W / 2 - 120, y - 4, 240, 36 }
  y = y + 40
  if not list then
    lg.setFont(A.fonts.ui14); lg.setColor(A.colors.dim)
    lg.printf((NET and NET.rooms and NET.rooms.err) and "Список комнат недоступен" or "Загрузка…", 0, y + 10, A.W, "center")
    return
  end
  for i, r in ipairs(list) do
    if i > 6 then break end
    local ry = y + (i - 1) * 34
    lg.setFont(A.fonts.ui14); lg.setColor(A.colors.text)
    lg.print(r.name, 40, ry + 6)
    lg.setColor(A.colors.dim)
    lg.printf("вещей " .. (r.n or 0), A.W - 200, ry + 6, 160, "right")
    RM.guestRows[#RM.guestRows + 1] = { 20, ry, A.W - 40, 32, r = r }
  end
end

local TABS = { { "items", "Вещи" }, { "finish", "Отделка" } }
if require("edition").guests then TABS[#TABS + 1] = { "guests", "Гости" } end

function RM.draw()
  loadAtlas()
  local room, tr = cur()
  -- шапка
  lg.setFont(A.fonts.ui16b)
  lg.setColor(0, 0, 0, 0.35)
  lg.rectangle("fill", 10, 10, 122, 34, 17, 17)
  lg.setColor(1, 0.9, 0.7)
  lg.print(RM.visit and (RM.visit.from == "lb" and "‹ Лидеры" or "‹ Моя комната") or "‹ Меню", 24, 16)
  RM.backRect = { 0, 0, 150, 56 }
  textC(RM.visit and RM.visit.name or "Комната", 140, 14, A.W - 280, A.fonts.px20, { 0.98, 0.84, 0.55 })
  if not RM.visit then
    lg.setFont(A.fonts.ui16b); lg.setColor(1, 0.85, 0.4)
    local s = tostring(app.profile.coins or 0)
    local w = A.fonts.ui16b:getWidth(s)
    lg.print(s, A.W - 24 - w, 16)
    D.icon("coin", A.W - 38 - w, 25, 18)
    lg.setFont(A.fonts.ui12); lg.setColor(A.colors.dim)
    lg.printf(R.collected(app.profile.decor) .. " / " .. R.total, 0, 50, A.W, "center")
  end
  local hide = RM.drag and RM.drag.p or nil
  drawRoom(room, tr, hide)
  -- призрак перетаскиваемой вещи
  if RM.drag and RM.drag.active then
    local dg = RM.drag
    local it = dg.it
    if dg.cell then
      if it.kind == "wall" then
        local wx, wy = wallPos(dg.cell.wall, dg.cell.x)
        lg.setColor(dg.ok and { 0.4, 1, 0.5, 0.35 } or { 1, 0.35, 0.3, 0.35 })
        lg.circle("fill", wx, wy, 16)
        drawItem(room, { id = it.id, x = dg.cell.x, y = 0, wall = dg.cell.wall, rot = 0 }, 0.8)
      elseif it.kind == "garland" then
        drawItem(room, { id = it.id, x = 0, y = 0 }, 0.8)
      else
        local w, d = R.footprint(it, dg.rot)
        local lift = dg.host and (R.liftOf(room, dg.host) + (R.byId[dg.host.id].surface or 0)) or 0
        diamond(dg.cell.x, dg.cell.y, w, d, dg.ok and { 0.4, 1, 0.5, 0.35 } or { 1, 0.35, 0.3, 0.35 })
        drawItem(room, { id = it.id, x = dg.cell.x, y = dg.cell.y, rot = dg.rot, lift = lift }, 0.85)
      end
    else
      local q = spriteOf(it, dg.rot)
      if q then drawQ(q, dg.x, dg.y + 20, G0.k, 0.85) end
    end
  end
  -- карточка выбранной вещи: название и где выпала
  if RM.sel and not (RM.drag and RM.drag.active) then RM.drawInfo(RM.sel) end
  -- кнопки выбранной вещи
  RM.rotRect, RM.delRect = nil, nil
  if RM.sel and not RM.visit and not (RM.drag and RM.drag.active) then
    local it = R.byId[RM.sel.id]
    lg.setFont(A.fonts.ui16b)
    local y = PANEL_Y - 34
    if it and not it.oneSide and it.kind ~= "wall" and it.kind ~= "garland" then
      lg.setColor(1, 0.9, 0.7); lg.printf("Повернуть", 40, y, 200, "center")
      RM.rotRect = { 40, y - 8, 200, 36 }
    end
    lg.setColor(1, 0.6, 0.5); lg.printf("Убрать", A.W - 240, y, 200, "center")
    RM.delRect = { A.W - 240, y - 8, 200, 36 }
  end
  if RM.visit then return RM.drawToast() end
  -- вкладки
  local tw = A.W / #TABS
  RM.tabRects = {}
  for i, t in ipairs(TABS) do
    local on = RM.tab == t[1]
    textC(t[2], (i - 1) * tw, PANEL_Y + 12, tw, A.fonts.ui16b, on and { 1, 0.85, 0.5 } or { 0.7, 0.65, 0.7 })
    if on then
      lg.setColor(1, 0.85, 0.5); lg.rectangle("fill", (i - 1) * tw + tw / 2 - 24, PANEL_Y + 38, 48, 3, 1.5, 1.5)
    end
    RM.tabRects[i] = { (i - 1) * tw, PANEL_Y, tw, 46, t[1] }
  end
  if RM.tab == "items" then drawItemsTab()
  elseif RM.tab == "finish" then drawFinishTab()
  else drawGuestsTab() end
  RM.drawToast()
end

local RCOL = { common = { 0.85, 0.82, 0.78 }, rare = { 0.5, 0.75, 1 }, gold = { 1, 0.8, 0.35 } }
function RM.drawInfo(p)
  local it = R.byId[p.id]
  if not it then return end
  local lines = R.originText(p.o, Seasons, Enemies) or { "Происхождение неизвестно" }
  local y = 66
  local h = 30 + #lines * 18
  lg.setColor(0.06, 0.05, 0.06, 0.82)
  lg.rectangle("fill", 60, y, A.W - 120, h, 10, 10)
  lg.setFont(A.fonts.ui16b); lg.setColor(RCOL[it.rarity])
  lg.printf(it.name .. "  ·  " .. R.RARITY_NAME[it.rarity], 60, y + 6, A.W - 120, "center")
  lg.setFont(A.fonts.ui12); lg.setColor(A.colors.text)
  for i, s in ipairs(lines) do lg.printf(s, 60, y + 10 + i * 18, A.W - 120, "center") end
end

-- значок вещи (для экрана наград)
function RM.icon(id, x, y, size, a)
  loadAtlas()
  local it = R.byId[id]
  if not it then return end
  local q = spriteOf(it, 0)
  if not q then return end
  local kk = math.min(2, size / q.w, size / q.h)
  drawQ(q, x, y + q.h * kk / 2, kk, a or 1)
end
RM.RCOL = RCOL

function RM.drawToast()
  if RM.toast and RM.toastT > 0 then
    lg.setFont(A.fonts.ui16b)
    local w = A.fonts.ui16b:getWidth(RM.toast) + 40
    lg.setColor(0.08, 0.065, 0.075, 0.92 * math.min(1, RM.toastT * 3))
    lg.rectangle("fill", (A.W - w) / 2, PANEL_Y - 80, w, 38, 19, 19)
    lg.setColor(1, 0.9, 0.7, math.min(1, RM.toastT * 3))
    lg.printf(RM.toast, 0, PANEL_Y - 71, A.W, "center")
  end
end

local startDrag   -- ниже
function RM.update(dt)
  if RM.toastT > 0 then RM.toastT = RM.toastT - dt; app.dirty = true end
  -- палец задержался на вещи в ленте — берём её, даже если он не двигался
  local pr = RM.press
  if pr and pr.cell and not pr.mode and not RM.drag and love.timer.getTime() - pr.t > 0.35 then
    pr.mode = "drag"
    if pr.cell.free > 0 then startDrag(pr.cell.it, nil, pr.x, pr.y) else toast("Все такие уже стоят"); RM.press = nil end
    app.dirty = true
  end
  if RM.scrollV and not RM.press then
    RM.scroll = RM.scroll + RM.scrollV * dt
    RM.scrollV = RM.scrollV * math.max(0, 1 - dt * 6)
    if math.abs(RM.scrollV) < 5 then RM.scrollV = nil end
    app.dirty = true
  end
end
function RM.animating()
  local room = cur()
  return RM.toastT > 0 or RM.scrollV ~= nil or RM.drag ~= nil or ((room.light or 1) >= 3)
end

---------------------------------------------------------------- ввод
local function inR(x, y, r) return r and x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] end

-- вещь под пальцем (сверху вниз по глубине)
local function pickAt(room, x, y)
  geo(room)
  local best, bd
  -- место вещи на полу в порядке рисования: сверху та, что нарисована позже
  local floor = {}
  for _, p in ipairs(room.placed) do
    local it = R.byId[p.id]
    if it and it.kind ~= "wall" and it.kind ~= "garland" then floor[#floor + 1] = p end
  end
  local rank = {}
  for i, p in ipairs(RM.drawOrder(room, floor)) do rank[p] = i end
  for _, p in ipairs(room.placed) do
    local it = R.byId[p.id]
    if it then
      local q
      local bx, by
      if it.kind == "wall" then
        q = spriteOf(it, 0, p.wall or 1)
        if q then bx, by = RM.wallBottom(p.wall or 1, p.x, q, it.high) end
      elseif it.kind == "garland" then
        q = nil
      else
        local w, d = footprint(p)
        local lx = iso(p.x, p.y + d)
        local rx = iso(p.x + w, p.y)
        local _, yy = iso(p.x + w, p.y + d)
        q = spriteOf(it, p.rot)
        bx, by = (lx + rx) / 2, yy
        by = by - R.liftOf(room, p) * G0.k
      end
      if q then
        local w, h = q.w * G0.k, q.h * G0.k
        if x >= bx - w / 2 and x <= bx + w / 2 and y >= by - h and y <= by then
          local dep = it.kind == "wall" and -500 or (rank[p] or 0)
          if not bd or dep > bd then best, bd = p, dep end
        end
      end
    end
  end
  return best
end

local function cellFor(it, rot, x, y)
  local room = myRoom()
  geo(room)
  if it.kind == "wall" then
    local side = x < G0.cx and 1 or 2
    local i, j = cellAt(x, y + WALL_H * G0.k * 0.5)
    local t = side == 1 and j or i
    local n = G0.n
    t = math.max(0, math.min(n - 1, math.floor(t)))
    return { wall = side, x = t }
  elseif it.kind == "garland" then
    return { x = 0, y = 0 }
  end
  local w, d = R.footprint(it, rot)
  -- над подставкой (столешница, кровать, коробка…): клетку ищем на высоте её верха, иначе по полу
  -- выходит клетка позади неё, и вещь падает на пол за столом
  if R.stackable(it) then
    local best, bs
    local moving = {}
    if RM.drag and RM.drag.p then for _, q in ipairs(R.stackOf(room, RM.drag.p)) do moving[q] = true end end
    for _, q in ipairs(room.placed) do
      local qi = R.byId[q.id]
      local qw, qd = 0, 0
      if qi then qw, qd = R.footprint(qi, q.rot) end
      if not moving[q] and qi and R.canHold(qi, it) and qw >= w and qd >= d then
        local top = R.liftOf(room, q) + qi.surface
        local si, sj = cellAt(x, y + top * G0.k)
        -- промах чуть мимо верха ещё считаем попаданием: на тумбочку 1×1 иначе трудно навестись
        local di = math.max(q.x - si, 0, si - (q.x + qw))
        local dj = math.max(q.y - sj, 0, sj - (q.y + qd))
        if di <= 0.3 and dj <= 0.3 then
          -- точное попадание важнее; из нескольких — та, что выше, потом ближняя к зрителю
          local score = top + (q.x + qw + q.y + qd) * 0.1 - (di + dj) * 1000
          if not bs or score > bs then
            local cx = math.floor(si - w / 2 + 0.5)
            local cy = math.floor(sj - d / 2 + 0.5)
            best = { x = math.max(q.x, math.min(q.x + qw - w, cx)), y = math.max(q.y, math.min(q.y + qd - d, cy)) }
            bs = score
          end
        end
      end
    end
    if best then return best end
  end
  local i, j = cellAt(x, y)
  local cx = math.floor(i - w / 2 + 0.5)
  local cy = math.floor(j - d / 2 + 0.5)
  local n = G0.n
  if i < -1 or j < -1 or i > n + 1 or j > n + 1 then return nil end
  return { x = math.max(0, math.min(n - w, cx)), y = math.max(0, math.min(n - d, cy)) }
end

local function checkCell(dg)
  local room = myRoom()
  dg.host = nil
  if not dg.cell then dg.ok = false; return end
  if dg.it.kind == "wall" then
    dg.ok = R.canPlace(room, dg.it, dg.cell.x, dg.cell.wall, 0, dg.p)
  else
    dg.ok, dg.host = R.canPlace(room, dg.it, dg.cell.x, dg.cell.y or 0, dg.rot, dg.p)
  end
end

function RM.pressed(x, y)
  RM.press = { x0 = x, y0 = y, x = x, y = y, t = love.timer.getTime(), s0 = RM.scroll }
  RM.scrollV = nil
  if inR(x, y, RM.backRect) then
    RM.escape()
    RM.press = nil
    return
  end
  if RM.visit then
    local p = y < PANEL_Y - 40 and pickAt(RM.visit.room, x, y) or nil
    RM.sel = (p and RM.sel ~= p) and p or nil
    RM.press = nil
    app.dirty = true
    return
  end
  if inR(x, y, RM.rotRect) and RM.sel then
    local p = RM.sel
    local it = R.byId[p.id]
    local nr = ((p.rot or 0) + 1) % R.rots(it)
    if R.canPlace(myRoom(), it, p.x, p.y, nr, p) then
      -- что после поворота подставки повисло в воздухе, убираем обратно в вещи
      local room = myRoom()
      local stack = R.stackOf(room, p)
      p.rot = nr
      for _, q in ipairs(stack) do
        if q ~= p and not R.hostOf(room, q) then
          for i, z in ipairs(room.placed) do if z == q then table.remove(room.placed, i); break end end
        end
      end
      save()
    else toast("Не помещается") end
    RM.press = nil
    return
  end
  if inR(x, y, RM.delRect) and RM.sel then
    local room = myRoom()
    -- вместе со всем, что на ней стоит
    local gone = {}
    for _, q in ipairs(R.stackOf(room, RM.sel)) do gone[q] = true end
    for i = #room.placed, 1, -1 do if gone[room.placed[i]] then table.remove(room.placed, i) end end
    RM.sel = nil
    save()
    RM.press = nil
    return
  end
  if RM.tabRects and y >= PANEL_Y and y < PANEL_Y + 46 then
    for _, r in ipairs(RM.tabRects) do
      if inR(x, y, r) then RM.tab = r[5]; RM.sel = nil; if r[5] == "guests" and NET and NET.fetchRooms then NET.fetchRooms() end end
    end
    RM.press = nil
    return
  end
  if y < PANEL_Y - 40 then
    -- комната: взять вещь
    local p = pickAt(myRoom(), x, y)
    if p then
      RM.press.target = p
    else
      RM.sel = nil
    end
    return
  end
  if RM.tab == "items" and RM.cells then
    for _, c in ipairs(RM.cells) do
      if x >= c.x and x < c.x + CELL_W and y >= c.y and y < c.y + CELL_H then RM.press.cell = c end
    end
  elseif RM.tab == "finish" then
    local room = myRoom()
    for _, f in ipairs(RM.fin or {}) do
      if (x - f.x) ^ 2 + (y - f.y) ^ 2 < 26 ^ 2 then
        if f.f.season and not Seasons.isOpen(f.f.season, app.openSeasons) and not room.own[f.f.id] then
          toast("Цвет из сезона «" .. Seasons.season(f.f.season).name .. "»")
        elseif room.own[f.f.id] then
          room[f.kind] = f.f.id; save()
        elseif canAfford(f.f.price) then
          app.profile.coins = app.profile.coins - f.f.price
          room.own[f.f.id] = true
          room[f.kind] = f.f.id
          save()
        else toast("Не хватает монет") end
      end
    end
    if inR(x, y, RM.sizeRect) then
      local ns = R.SIZES[(room.size or 1) + 1]
      if R.collected(app.profile.decor) < ns.need then toast("Нужно собрать вещей: " .. ns.need)
      elseif not canAfford(ns.price) then toast("Не хватает монет")
      else app.profile.coins = app.profile.coins - ns.price; room.size = (room.size or 1) + 1; save() end
    end
    if inR(x, y, RM.lightRect) then
      local nl = R.LIGHTS[(room.light or 1) + 1]
      if not canAfford(nl.price) then toast("Не хватает монет")
      else app.profile.coins = app.profile.coins - nl.price; room.light = (room.light or 1) + 1; save() end
    end
    RM.press = nil
  elseif RM.tab == "guests" then
    if inR(x, y, RM.randomRect) then
      if NET and NET.randomRoom then NET.randomRoom() end
    end
    for _, r in ipairs(RM.guestRows or {}) do
      if inR(x, y, r) and NET and NET.getRoom then NET.getRoom(r.r) end
    end
    RM.press = nil
  end
end

function startDrag(it, p, x, y)
  RM.drag = { it = it, p = p, rot = p and p.rot or 0, active = true, x = x, y = y }
  RM.sel = p
  app.dirty = true
end

function RM.moved(x, y)
  local pr = RM.press
  if not pr then return end
  pr.x, pr.y = x, y
  local dx, dy = x - pr.x0, y - pr.y0
  if RM.drag then
    RM.drag.x, RM.drag.y = x, y
    if y < PANEL_Y - 20 then
      RM.drag.cell = cellFor(RM.drag.it, RM.drag.rot, x, y - 24)
      checkCell(RM.drag)
    else
      RM.drag.cell = nil; RM.drag.ok = false
    end
    app.dirty = true
    return
  end
  if pr.target and (dx * dx + dy * dy) > 64 then
    startDrag(R.byId[pr.target.id], pr.target, x, y)
    return
  end
  if pr.cell then
    if not pr.mode then
      -- вверх (в том числе наискосок — к комнате из правого края ленты) — тащим вещь;
      -- почти горизонтально — листаем; подержал палец на месте — тоже тащим
      local held = love.timer.getTime() - pr.t > 0.35 and dx * dx + dy * dy < 100
      if dy < -10 and -dy * 2 >= math.abs(dx) then pr.mode = "drag"
      elseif math.abs(dx) > 10 and math.abs(dx) > -dy * 2 then pr.mode = "scroll"
      elseif held then pr.mode = "drag" end
    end
    if pr.mode == "scroll" then
      local nv = pr.s0 - dx
      RM.vel = (RM.scroll - nv) / math.max(1 / 60, love.timer.getDelta())
      RM.scroll = nv
      app.dirty = true
    elseif pr.mode == "drag" then
      if pr.cell.free > 0 then startDrag(pr.cell.it, nil, x, y)
      else toast("Все такие уже стоят"); RM.press = nil end
    end
  elseif y >= ROWS_Y and RM.tab == "items" then
    RM.scroll = pr.s0 - dx
    app.dirty = true
  end
end

function RM.released(x, y)
  local pr = RM.press
  RM.press = nil
  if RM.drag then
    local dg = RM.drag
    RM.drag = nil
    local room = myRoom()
    if dg.cell and dg.ok then
      local p = dg.p
      if not p then
        p = { id = dg.it.id, rot = dg.rot }
        p.o = R.originFor(room, app.profile.drops, p.id)
      end
      if dg.it.kind == "wall" then
        p.x, p.y, p.wall = dg.cell.x, 0, dg.cell.wall
        if not dg.p then room.placed[#room.placed + 1] = p end
      elseif dg.it.kind == "garland" then
        p.x, p.y = dg.cell.x, dg.cell.y
        if not dg.p then room.placed[#room.placed + 1] = p end
      else
        -- всё, что стоит на вещи, едет вместе с ней; стопка встаёт после новой подставки
        R.moveTo(room, p, dg.cell.x, dg.cell.y)
      end
      RM.sel = p
      save()
    elseif dg.p and y >= PANEL_Y then
      -- брошена на панель: убрать вместе со всем, что на ней стоит
      local gone = {}
      for _, q in ipairs(R.stackOf(room, dg.p)) do gone[q] = true end
      for i = #room.placed, 1, -1 do if gone[room.placed[i]] then table.remove(room.placed, i) end end
      RM.sel = nil
      save()
    end
    app.dirty = true
    return
  end
  if pr and pr.target then RM.sel = (RM.sel == pr.target) and nil or pr.target end
  if pr and pr.mode == "scroll" then RM.scrollV = (pr.x0 - x) ~= 0 and (RM.vel or 0) or nil end
  app.dirty = true
end

function RM.escape()
  if RM.visit then
    local from = RM.visit.from
    RM.visit, RM.sel = nil, nil
    if from then app.scene = from end
    app.dirty = true
    return true
  end
  if RM.sel then RM.sel = nil; app.dirty = true; return true end
  app.scene = "menu"
  return true
end

return RM
