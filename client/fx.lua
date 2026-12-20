-- Частицы, всплывающие числа, тряска, вспышки, хитстоп.
local A = require("client.assets")
local T = require("client.tween")

local FX = { floaters = {}, shake = 0, flash = 0, flashColor = { 1, 1, 1 }, hitstop = 0, vignette = 0 }

local presets = {
  hit =   { colors = { 1, 1, 1, 1, 1, 0.4, 0.3, 1, 0.6, 0.1, 0.1, 0 }, speed = { 120, 340 }, life = { 0.25, 0.55 }, size = { 3, 1 }, spread = math.pi * 2, grav = 600 },
  gold =  { colors = { 1, 0.9, 0.4, 1, 0.9, 0.6, 0.1, 0 }, speed = { 80, 220 }, life = { 0.4, 0.8 }, size = { 2.5, 1 }, spread = math.pi * 2, grav = 300, soft = false },
  heal =  { colors = { 0.5, 1, 0.6, 1, 0.2, 0.9, 0.4, 0 }, speed = { 30, 90 }, life = { 0.5, 0.9 }, size = { 2, 0.5 }, spread = math.pi * 2, grav = -260, soft = true },
  mana =  { colors = { 0.6, 0.8, 1, 1, 0.2, 0.4, 1, 0 }, speed = { 40, 120 }, life = { 0.5, 0.9 }, size = { 2, 0.5 }, spread = math.pi * 2, grav = -200, soft = true },
  poison= { colors = { 0.6, 1, 0.3, 1, 0.2, 0.6, 0.1, 0 }, speed = { 20, 70 }, life = { 0.6, 1.0 }, size = { 2.5, 1 }, spread = math.pi * 2, grav = -120, soft = true },
  armor = { colors = { 0.9, 0.95, 1, 1, 0.5, 0.6, 0.7, 0 }, speed = { 60, 160 }, life = { 0.3, 0.6 }, size = { 2, 0.8 }, spread = math.pi * 2, grav = 0 },
  magic = { colors = { 1, 0.85, 0.5, 1, 1, 0.4, 0.9, 0.8, 0.4, 0.2, 1, 0 }, speed = { 100, 300 }, life = { 0.4, 0.8 }, size = { 2.5, 0.5 }, spread = math.pi * 2, grav = 0, soft = true },
  dust =  { colors = { 0.6, 0.55, 0.6, 0.8, 0.3, 0.28, 0.32, 0 }, speed = { 20, 80 }, life = { 0.4, 0.8 }, size = { 3, 5 }, spread = math.pi * 2, grav = -20, soft = true },
}

FX.systems = {}

function FX.init()
  for name, p in pairs(presets) do
    local ps = love.graphics.newParticleSystem(p.soft and A.soft or A.dot, 400)
    ps:setParticleLifetime(p.life[1], p.life[2])
    ps:setSpeed(p.speed[1], p.speed[2])
    ps:setSpread(p.spread)
    ps:setLinearAcceleration(0, p.grav, 0, p.grav)
    ps:setColors(unpack(p.colors))
    ps:setSizes(p.size[1], p.size[2])
    ps:setSizeVariation(0.5)
    ps:setSpin(-4, 4)
    ps:setRelativeRotation(false)
    FX.systems[name] = ps
  end
end

-- цвет для осколков карты
function FX.burst(name, x, y, n, area, color)
  local ps = FX.systems[name]
  if not ps then return end
  ps:setPosition(x, y)
  ps:setEmissionArea(area and "uniform" or "none", area or 0, area or 0)
  if color then ps:setColors(color[1], color[2], color[3], 1, color[1] * 0.6, color[2] * 0.6, color[3] * 0.6, 0) end
  ps:emit(n or 20)
  if color then ps:setColors(unpack(presets[name].colors)) end
end

-- layer = "hud" — число у счётчика в нижней строке: рисуется поверх HUD (FX.drawFloaters("hud"));
-- follow — функция, отдающая текущую точку привязки (x, y): число едет вместе с картой героя
function FX.float(text, x, y, color, font, big, layer, follow)
  local f = { text = text, x = x, y = y, dy = 0, a = 1, s = big and 0.4 or 0.6, color = color or { 1, 1, 1 }, font = font or "num14", layer = layer, follow = follow }
  FX.floaters[#FX.floaters + 1] = f
  T.to(f, 0.18, { s = big and 1.4 or 1.15 }, "outBack")
  T.to(f, 0.15, { s = 1 }, "outQuad", 0.18)
  T.to(f, 0.9, { dy = -60 }, "outCubic")
  T.to(f, 0.35, { a = 0 }, "inQuad", 0.6, function(o) o.dead = true end)
  return f
end

function FX.doShake(amount) FX.shake = math.max(FX.shake, amount) end
function FX.doFlash(color, a) FX.flashColor = color; FX.flash = math.max(FX.flash, a or 0.5) end
function FX.doHitstop(t) FX.hitstop = math.max(FX.hitstop, t) end
function FX.hurtVignette(a) FX.vignette = math.max(FX.vignette, a) end

function FX.update(dt)
  for _, ps in pairs(FX.systems) do ps:update(dt) end
  FX.shake = math.max(0, FX.shake - dt * 60)
  FX.flash = math.max(0, FX.flash - dt * 3)
  FX.vignette = math.max(0, FX.vignette - dt * 1.5)
  local i = 1
  while i <= #FX.floaters do
    if FX.floaters[i].dead then table.remove(FX.floaters, i) else i = i + 1 end
  end
end

function FX.busy()
  if FX.shake > 0 or FX.flash > 0 or FX.vignette > 0 or #FX.floaters > 0 then return true end
  for _, ps in pairs(FX.systems) do if ps:getCount() > 0 then return true end end
  return false
end

function FX.offset()
  if FX.shake <= 0 then return 0, 0 end
  return (love.math.random() * 2 - 1) * FX.shake, (love.math.random() * 2 - 1) * FX.shake
end

function FX.drawParticles()
  love.graphics.setBlendMode("add")
  for _, ps in pairs(FX.systems) do love.graphics.draw(ps) end
  love.graphics.setBlendMode("alpha")
end

function FX.drawFloaters(layer)
  for _, f in ipairs(FX.floaters) do
    if f.layer == layer then
      local font = A.fonts[f.font]
      love.graphics.setFont(font)
      -- f.icon(x, y, a): значок слева от числа (f.iconW — его ширина)
      local iw = f.icon and (f.iconW or 22) + 4 or 0
      local tw = font:getWidth(f.text)
      local w = tw + iw
      local fx, fy = f.x, f.y
      if f.follow then fx, fy = f.follow() end
      -- длинная надпись у края экрана не обрезается
      -- шире экрана (с учётом «выпрыгивания») — ужимается целиком
      local k = math.min(1, (A.W - 16) / (w * math.max(1, f.s)))
      local sw = w * f.s * k
      local x = math.max(sw / 2 + 6, math.min(A.W - sw / 2 - 6, fx))
      love.graphics.push()
      love.graphics.translate(x, fy + f.dy)
      love.graphics.scale(f.s * k)
      if f.icon then f.icon(-w / 2 + (iw - 4) / 2, 0, f.a) end
      love.graphics.setFont(font)
      love.graphics.setColor(0, 0, 0, f.a * 0.8)
      love.graphics.print(f.text, -w / 2 + iw + 2, -font:getHeight() / 2 + 2)
      love.graphics.setColor(f.color[1], f.color[2], f.color[3], f.a)
      love.graphics.print(f.text, -w / 2 + iw, -font:getHeight() / 2)
      love.graphics.pop()
    end
  end
end

function FX.drawOverlay(W, H)
  if FX.vignette > 0 then
    local a = FX.vignette
    for i = 0, 5 do
      love.graphics.setColor(0.8, 0.05, 0.05, a * 0.12 * (6 - i) / 6)
      love.graphics.setLineWidth(18)
      love.graphics.rectangle("line", i * 14, i * 14, W - i * 28, H - i * 28)
    end
  end
  if FX.flash > 0 then
    local c = FX.flashColor
    love.graphics.setColor(c[1], c[2], c[3], FX.flash * 0.5)
    love.graphics.rectangle("fill", 0, 0, W, H)
  end
end

return FX
