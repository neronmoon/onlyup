local A = {}

A.W, A.H = 540, 960

A.colors = {
  bg1 = { 0.07, 0.06, 0.10 }, bg2 = { 0.13, 0.10, 0.16 },
  enemy = { 0.55, 0.16, 0.18 }, boss = { 0.32, 0.10, 0.36 },
  potion = { 0.78, 0.22, 0.32 }, mana = { 0.22, 0.42, 0.85 }, shield = { 0.52, 0.58, 0.66 },
  gold = { 0.86, 0.68, 0.18 }, heart = { 0.85, 0.25, 0.40 }, toxin = { 0.36, 0.66, 0.22 },
  blade = { 0.70, 0.72, 0.80 }, item = { 0.30, 0.28, 0.40 }, chest = { 0.55, 0.36, 0.18 },
  merchant = { 0.25, 0.48, 0.38 }, trophy_chest = { 0.62, 0.58, 0.48 }, curse_chest = { 0.36, 0.14, 0.42 },
  path = { 0.16, 0.14, 0.19 }, hero = { 0.92, 0.78, 0.38 },
  common = { 0.3, 0.85, 0.3 }, rare = { 0.3, 0.6, 1.0 }, epic = { 0.72, 0.4, 1.0 }, legendary = { 1.0, 0.55, 0.1 }, cursed = { 0.85, 0.22, 0.25 },
  hp = { 0.86, 0.22, 0.28 }, armor = { 0.62, 0.68, 0.76 }, manaBar = { 0.30, 0.52, 0.98 },
  text = { 0.95, 0.92, 0.86 }, dim = { 0.6, 0.56, 0.62 },
}

A.fonts = {}
local defs = {
  -- бывшие пиксельные размеры: мелкие — PT Sans Bold, крупные — книжная капитель Alegreya SC
  px8 = { "assets/fonts/PTSans-Bold.ttf", 12 },
  px10 = { "assets/fonts/PTSans-Bold.ttf", 14 },
  px14 = { "assets/fonts/AlegreyaSC-Bold.ttf", 21 },
  px20 = { "assets/fonts/AlegreyaSC-Bold.ttf", 28 },
  px28 = { "assets/fonts/AlegreyaSC-Bold.ttf", 38 },
  px40 = { "assets/fonts/AlegreyaSC-Bold.ttf", 58 },
  -- числа урона/лечения
  num14 = { "assets/fonts/PTSans-Bold.ttf", 20 },
  num20 = { "assets/fonts/PTSans-Bold.ttf", 26 },
  num28 = { "assets/fonts/PTSans-Bold.ttf", 34 },
  ui12 = { "assets/fonts/PTSans-Regular.ttf", 13 },
  ui14 = { "assets/fonts/PTSans-Regular.ttf", 15 },
  ui16b = { "assets/fonts/PTSans-Bold.ttf", 17 },
  ui22b = { "assets/fonts/PTSans-Bold.ttf", 23 },
  card22 = { "assets/fonts/PTSans-Bold.ttf", 21 },
  card34 = { "assets/fonts/PTSans-Bold.ttf", 36 },
  hud20 = { "assets/fonts/PTSans-Bold.ttf", 21 },
}

-- шрифты растеризуются под реальный масштаб окна, чтобы текст был чётким
function A.rebuild(scale)
  local dpi = scale * love.graphics.getDPIScale()
  A.dpi = dpi
  for k, d in pairs(defs) do
    A.fonts[k] = love.graphics.newFont(d[1], d[2], "normal", dpi)
  end
  -- белый пиксель для частиц
  if not A.dot then
    local id = love.image.newImageData(4, 4)
    id:mapPixel(function() return 1, 1, 1, 1 end)
    A.dot = love.graphics.newImage(id)
    local cd = love.image.newImageData(8, 8)
    cd:mapPixel(function(x, y)
      local dx, dy = x - 3.5, y - 3.5
      local a = math.max(0, 1 - math.sqrt(dx * dx + dy * dy) / 4)
      return 1, 1, 1, a
    end)
    A.soft = love.graphics.newImage(cd)
  end
end

return A
