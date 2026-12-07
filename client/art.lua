-- Рисованный арт из купленных/скачанных паков (Frostwindz — рамка карт, Ravenmore — иконки).
local Art = {}
local lg = love.graphics
local imgs = {}

local function load(path)
  if imgs[path] ~= nil then return imgs[path] or nil end
  if not love.filesystem.getInfo(path) then imgs[path] = false; return nil end
  local img = lg.newImage(path, { mipmaps = true })
  img:setFilter("linear", "linear")
  img:setMipmapFilter("linear")
  imgs[path] = img
  return img
end

function Art.front() return load("assets/art/card_front.png") end
function Art.back() return load("assets/art/card_back.png") end
function Art.icon(name) return name and load("assets/art/icons/" .. name .. ".png") end

-- типы карт → иконки Ravenmore
Art.kind = {
  potion = "PotionRed", mana = "PotionBlue", toxin = "PotionGreen", gold = "Coin",
  heart = "HeartFull", blade = "DaggerT2", shield = "ShieldSmallT2",
}
Art.item = {
  rivets = "ShieldSmallT1", whetstone = "DaggerT1", lucky_coin = "Coin", thick_skin = "ArmorT1",
  herbs = "PotionYellow", venom_tithe = "GemGreen", anvil = "HammerT2", echo = "WandT1",
  chain_lightning = "WandT2", dragon_liver = "GemRed", acid_blood = "GemYellow", sin_price = "SwordT2",
  living_armor = "ArmorT2", endless_circle = "TomeBlue", meteor = "TomeRed", second_wind = "TomeYellow",
  pact = "Letter", rusty_chain = "SwordWood", fog_eye = "Map", whisper = "Scroll", hive = "TomeGreen",
  holey_pocket = "Backpack",
}
-- имена пиксельных иконок HUD → рисованные
Art.alias = { coin = "Coin", ui_heart_full = "HeartFull", px_shield = "ShieldSmallT2", flask_blue = "PotionBlue" }

-- нарисовать картинку, вписав в квадрат size с центром (x, y)
function Art.drawFit(img, x, y, size)
  local s = size / math.max(img:getWidth(), img:getHeight())
  lg.draw(img, x, y, 0, s, s, img:getWidth() / 2, img:getHeight() / 2)
end

-- рамка 3-срезом: края не растягиваются по ширине (для широкой карты босса)
local quads
function Art.drawFrame(img, x, y, w, h)
  local iw, ih = img:getWidth(), img:getHeight()
  local sy = h / ih
  local natW = iw * sy
  if math.abs(w - natW) < 1 then lg.draw(img, x, y, 0, w / iw, sy); return end
  if not quads then
    local e = math.floor(iw * 0.3)
    quads = { e = e,
      l = lg.newQuad(0, 0, e, ih, iw, ih),
      m = lg.newQuad(e, 0, iw - 2 * e, ih, iw, ih),
      r = lg.newQuad(iw - e, 0, e, ih, iw, ih) }
  end
  local ew = quads.e * sy
  lg.draw(img, quads.l, x, y, 0, sy, sy)
  lg.draw(img, quads.m, x + ew, y, 0, (w - 2 * ew) / (iw - 2 * quads.e), sy)
  lg.draw(img, quads.r, x + w - ew, y, 0, sy, sy)
end

return Art
