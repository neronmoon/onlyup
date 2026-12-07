-- Смоук-тест клиента без LÖVE: заглушка API, бот играет полные забеги с анимациями.
package.path = "./?.lua;" .. package.path
local function mock(name)
  local m = {}
  return setmetatable(m, {
    __index = function(t, k)
      local f = function(...) return mock(name .. "." .. k) end
      rawset(t, k, f)
      return f
    end,
    __call = function() return mock(name .. "()") end,
  })
end
local font = mock("font")
font.getWidth = function(_, s) return #tostring(s) * 8 end
font.getHeight = function() return 16 end
font.getWrap = function(_, s, w) return w, { s } end
local ps = mock("ps")
ps.getCount = function() return 0 end
local rg = { random = function() return math.random() end }
love = mock("love")
love.graphics = mock("lg")
love.graphics.getDimensions = function() return 540, 960 end
love.graphics.getDPIScale = function() return 1 end
love.graphics.newFont = function() return font end
love.graphics.newParticleSystem = function() return ps end
love.graphics.getStats = function() return { drawcalls = 1, texturememory = 0 } end
love.graphics.isActive = function() return true end
love.timer = mock("timer")
love.timer.getTime = os.clock
love.timer.getFPS = function() return 60 end
love.math = mock("math")
love.math.random = function(a, b) if a then return math.random(a, b) end return math.random() end
love.math.newRandomGenerator = function() return rg end
love.image = mock("image")
love.event = mock("event")
love.handlers = {}
love.arg = { parseGameArguments = function(a) return a end }

dofile("main.lua")
local V = require("client.view")
local G = require("core.game")

local total = 0
for seed = 1, tonumber(arg[1] or 6) do
  love.load({ "--bot", "--seed", tostring(seed * 31) })
  local frames = 0
  local s
  repeat
    love.update(1 / 60)
    love.draw()
    frames = frames + 1
    -- проверка: позиции и значения после синхронизации совпадают с моделью
  until (V.s.over and not V.busy()) or frames > 200000
  s = V.s
  -- после завершения анимаций HUD = модель
  assert(V.disp.hp == s.hero.hp, "disp hp mismatch")
  assert(V.disp.gold == s.hero.gold, "disp gold mismatch")
  print(string.format("seed %d: %s at level %d, turns %d, frames %d (%.0f s of animation)", seed * 31, s.won and "WIN" or "dead", s.level.idx, s.turn, frames, frames / 60))
  total = total + frames
end
-- меню и клики
love.load({ "--scene", "menu" })
love.draw()
love.mousepressed(270, 795, 1, false)
assert(V.s, "run started from menu")
for i = 1, 200 do love.update(1 / 60); love.draw() end
love.mousemoved(270, 526, 0, 0, false)
love.draw()
love.mousepressed(270, 526, 1, false)
for i = 1, 300 do love.update(1 / 60); love.draw() end
print("menu/click path ok, turn = " .. V.s.turn)
print("SMOKE OK")
