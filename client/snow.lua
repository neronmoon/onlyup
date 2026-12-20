-- Снег Новогоднего сезона: хлопья за картами и перед ними, шапки снега на картах, которые долго лежат.
-- Только оформление: на игру не влияет. Шапка растёт, пока карта лежит на месте (по секундам);
-- карта сдвинулась (поле поехало вниз) — снег осыпается хлопьями и копится заново.
local A = require("client.assets")
local lg = love.graphics

local SN = { flakes = {}, on = true, last = 0, born = setmetatable({}, { __mode = "k" }), shown = setmetatable({}, { __mode = "k" }),
  pos = setmetatable({}, { __mode = "k" }), crumbs = {}, slow = 0, low = false }
local GROW_DELAY, GROW_TIME = 2.5, 22   -- через сколько секунд покоя снег начинает копиться и за сколько дорастает до полной шапки
local N_BACK, N_FRONT = 70, 14
-- вид частиц сезона (seasons fx): snow — снег с шапками на картах; sparks — искры магии, всплывают и мерцают;
-- embers — угольки, летят вверх; ash — пепел, медленно падает
SN.style = "snow"
local STYLES = {
  snow   = { dir = 1,  speed = 1,   col = { 0.92, 0.96, 1 },   col2 = { 0.92, 0.96, 1 },   tw = 0,   size = 1 },
  sparks = { dir = -1, speed = 0.45, col = { 1, 0.86, 0.45 },  col2 = { 0.75, 0.6, 1 },    tw = 1,   size = 0.8 },
  embers = { dir = -1, speed = 0.8, col = { 1, 0.55, 0.2 },    col2 = { 1, 0.82, 0.35 },   tw = 0.6, size = 0.75 },
  ash    = { dir = 1,  speed = 0.35, col = { 0.62, 0.6, 0.62 }, col2 = { 0.4, 0.38, 0.42 }, tw = 0,   size = 0.9 },
}
local function st() return STYLES[SN.style] or STYLES.snow end

local function newFlake(front, y)
  return {
    x = love.math.random() * A.W, y = y or (love.math.random() * A.H),
    r = front and (2.2 + love.math.random() * 1.6) or (0.8 + love.math.random() * 1.4),
    v = front and (70 + love.math.random() * 40) or (25 + love.math.random() * 35),
    ph = love.math.random() * 6.28, front = front,
  }
end

function SN.reset(lowFps)
  SN.flakes = {}
  local k = lowFps and 0.5 or 1
  for i = 1, math.floor(N_BACK * k) do SN.flakes[#SN.flakes + 1] = newFlake(false) end
  for i = 1, math.floor(N_FRONT * k) do SN.flakes[#SN.flakes + 1] = newFlake(true) end
end

function SN.update(dt)
  if not SN.on then return end
  if #SN.flakes == 0 then SN.reset() end
  local t = love.timer.getTime()
  for _, f in ipairs(SN.flakes) do
    local S0 = st()
    f.y = f.y + f.v * dt * S0.dir * S0.speed
    f.x = f.x + math.sin(t * 0.8 + f.ph) * 12 * dt + 6 * dt
    if f.y > A.H + 10 then f.y = -10; f.x = love.math.random() * A.W end
    if f.y < -12 then f.y = A.H + 8; f.x = love.math.random() * A.W end
    if f.x > A.W + 10 then f.x = -10 end
  end
  -- шапки растут, пока карта лежит на месте
  local now = love.timer.getTime()
  for card in pairs(SN.shown) do SN.shown[card] = SN.target(card, now) end
  -- осыпавшийся снег
  for i = #SN.crumbs, 1, -1 do
    local c = SN.crumbs[i]
    c.vy = c.vy + 420 * dt
    c.x, c.y, c.life = c.x + c.vx * dt, c.y + c.vy * dt, c.life - dt
    if c.life <= 0 then table.remove(SN.crumbs, i) end
  end
  -- слабое устройство: если кадр дольше 1/40 с две секунды подряд — снежинок вдвое меньше
  if not SN.low then
    if dt > 1 / 40 then SN.slow = SN.slow + dt else SN.slow = math.max(0, SN.slow - dt) end
    if SN.slow > 2 then SN.low = true; SN.reset(true) end
  end
end

-- перерисовка каждый кадр; на слабом устройстве — не чаще 30 раз в секунду
function SN.wants()
  if not SN.on then return false end
  if not SN.low then return true end
  local now = love.timer.getTime()
  if now - SN.last >= 1 / 30 then SN.last = now; return true end
  return false
end

local function drawFlakes(front, a)
  local S0 = st()
  local t = love.timer.getTime()
  for i, f in ipairs(SN.flakes) do
    if f.front == front then
      local c = (i % 3 == 0) and S0.col2 or S0.col
      local tw = 1 - S0.tw * 0.5 * (1 + math.sin(t * 3 + f.ph * 3))
      lg.setColor(c[1], c[2], c[3], (front and 0.85 or 0.55) * (a or 1) * tw)
      lg.circle("fill", f.x, f.y, f.r * S0.size)
    end
  end
end
function SN.drawBack() if SN.on then drawFlakes(false) end end
function SN.drawFront()
  if not SN.on then return end
  drawFlakes(true, 0.9)
  for _, c in ipairs(SN.crumbs) do
    lg.setColor(0.97, 0.99, 1, math.min(1, c.life * 2.5))
    lg.circle("fill", c.x, c.y, c.r)
  end
end

-- толщина шапки 0..1 по времени покоя карты
SN.turn = 0
function SN.target(card, now)
  local b = SN.born[card]
  if not b then return 0 end
  return math.max(0, math.min(1, ((now or love.timer.getTime()) - b - GROW_DELAY) / GROW_TIME))
end
function SN.see(card)
  if not SN.born[card] then SN.born[card] = love.timer.getTime(); SN.shown[card] = 0 end
end
-- снег осыпается с карты: хлопья разлетаются и падают
local function shake(card, x, top, w, k)
  local n = math.floor(4 + 14 * k)
  for i = 1, n do
    SN.crumbs[#SN.crumbs + 1] = {
      x = x - w / 2 + love.math.random() * w, y = top + love.math.random() * 6,
      vx = (love.math.random() - 0.5) * 90, vy = -40 - love.math.random() * 80,
      r = 1.4 + love.math.random() * 2.2 * (0.5 + k), life = 0.5 + love.math.random() * 0.4,
    }
  end
  if #SN.crumbs > 300 then for _ = 1, #SN.crumbs - 300 do table.remove(SN.crumbs, 1) end end
end

-- шапка снега на верхнем крае карты (o — как у D.card: x, y, sx, rot)
function SN.cap(card, o, w, h)
  if not SN.on or SN.style ~= "snow" then return end
  SN.see(card)
  -- карта едет (поле сдвигается вниз) — снег осыпается, отсчёт покоя заново
  local p = SN.pos[card]
  if p and (math.abs(o.x - p[1]) > 1.5 or math.abs(o.y - p[2]) > 1.5) then
    local k0 = SN.shown[card] or 0
    if k0 > 0.04 then shake(card, o.x, o.y - h / 2 * (o.sx or 1), w * (o.sx or 1), k0) end
    SN.born[card] = love.timer.getTime(); SN.shown[card] = 0
  end
  if p then p[1], p[2] = o.x, o.y else SN.pos[card] = { o.x, o.y } end
  local k = SN.shown[card] or 0
  if k < 0.04 then return end
  lg.push()
  lg.translate(o.x, o.y)
  lg.rotate(o.rot or 0)
  lg.scale(o.sx or 1, o.sy or o.sx or 1)
  local top, a = -h / 2, o.a or 1
  local seed = 0
  local id = tostring(card)
  for i = #id - 5, #id do seed = seed + (id:byte(i) or 0) end
  local th = 3 + 13 * k
  -- тень под снегом
  lg.setColor(0.55, 0.65, 0.8, 0.5 * a)
  lg.rectangle("fill", -w / 2 + 3, top - 1, w - 6, th * 0.55 + 3, 4, 4)
  -- сугроб из бугров
  lg.setColor(0.97, 0.99, 1, a)
  local n = 6
  for i = 0, n do
    local bx = -w / 2 + 4 + (w - 8) * i / n
    local r = th * (0.55 + 0.35 * math.sin(seed + i * 2.1) ^ 2)
    lg.ellipse("fill", bx, top + th * 0.15, r * 1.25, r * 0.8)
  end
  lg.rectangle("fill", -w / 2 + 2, top - th * 0.2, w - 4, th * 0.5, 3, 3)
  -- подтёки по бокам, когда снега много
  if k > 0.55 then
    local d = (k - 0.55) / 0.45
    lg.ellipse("fill", -w / 2 + 3, top + th * 0.5, 4, 6 + 14 * d)
    lg.ellipse("fill", w / 2 - 3, top + th * 0.4, 4, 4 + 10 * d)
  end
  -- блики
  lg.setColor(1, 1, 1, 0.9 * a)
  for i = 1, 3 do
    lg.circle("fill", -w / 2 + 12 + ((seed * 7 + i * 37) % (w - 24)), top - th * 0.25 + 2, 1.2)
  end
  lg.pop()
end

return SN
