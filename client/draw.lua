-- Отрисовка карт: рамка + иконка кэшируются в канвас, число и текст рисуются поверх.
local A = require("client.assets")
local G = require("core.game")

local D = {}
D.skip = {} -- замер: части карты, которые не рисовать (?bench&skip=)
D.PASSES = { "shadow", "face", "ground", "sprite", "over", "text" }
D.CW, D.CH = 136, 190 -- пропорции игральной карты 5:7
D.GAP = 26
local S = require("client.sprites")
D.S = S
local P = 2 -- размер «пикселя» рамки в логических единицах (тонкие линии)
local cache = {}

function D.reset() cache = {} end

local lg = love.graphics

local function rgb(c, m, a) lg.setColor(c[1] * (m or 1), c[2] * (m or 1), c[3] * (m or 1), a or 1) end

local function roundRect(mode, x, y, w, h, r) lg.rectangle(mode, x, y, w, h, r, r, 6) end

-- иконки (в локальных координатах центра 0,0)
local icons = {}
function icons.heart(c, s)
  rgb(c)
  lg.circle("fill", -12 * s, -6 * s, 14 * s)
  lg.circle("fill", 12 * s, -6 * s, 14 * s)
  lg.polygon("fill", -25 * s, 0, 25 * s, 0, 0, 28 * s)
  lg.setColor(1, 1, 1, 0.35)
  lg.circle("fill", -15 * s, -10 * s, 5 * s)
end
function icons.flask(c, s)
  rgb(c, 0.5)
  lg.rectangle("fill", -7 * s, -30 * s, 14 * s, 16 * s)
  rgb({ 0.55, 0.42, 0.28 })
  lg.rectangle("fill", -9 * s, -36 * s, 18 * s, 7 * s)
  rgb(c)
  lg.circle("fill", 0, 6 * s, 22 * s)
  lg.setColor(1, 1, 1, 0.35)
  lg.circle("fill", -8 * s, -2 * s, 6 * s)
  lg.setColor(1, 1, 1, 0.15)
  lg.circle("line", 0, 6 * s, 22 * s)
end
function icons.shield(c, s)
  rgb(c, 0.6)
  lg.polygon("fill", -26 * s, -28 * s, 26 * s, -28 * s, 24 * s, 6 * s, 0, 32 * s, -24 * s, 6 * s)
  rgb(c)
  lg.polygon("fill", -20 * s, -22 * s, 20 * s, -22 * s, 18 * s, 4 * s, 0, 24 * s, -18 * s, 4 * s)
  lg.setColor(1, 1, 1, 0.25)
  lg.polygon("fill", -20 * s, -22 * s, 0, -22 * s, 0, 24 * s, -18 * s, 4 * s)
end
function icons.coin(c, s)
  for i = 2, 0, -1 do
    rgb(c, 0.55)
    lg.ellipse("fill", (i - 1) * 9 * s, 14 * s - i * 9 * s, 22 * s, 9 * s)
    rgb(c)
    lg.ellipse("fill", (i - 1) * 9 * s, 11 * s - i * 9 * s, 22 * s, 9 * s)
  end
  lg.setColor(1, 1, 1, 0.35)
  lg.ellipse("fill", 5 * s, -9 * s, 8 * s, 3 * s)
end
function icons.drop(c, s)
  rgb(c)
  lg.circle("fill", 0, 8 * s, 18 * s)
  lg.polygon("fill", -16 * s, 0, 16 * s, 0, 0, -30 * s)
  lg.setColor(0, 0, 0, 0.5)
  lg.circle("fill", -6 * s, 6 * s, 4 * s)
  lg.circle("fill", 6 * s, 6 * s, 4 * s)
  lg.rectangle("fill", -5 * s, 14 * s, 10 * s, 3 * s)
end
function icons.sword(c, s)
  lg.push(); lg.rotate(-math.pi / 4)
  rgb(c)
  lg.polygon("fill", -5 * s, 18 * s, 5 * s, 18 * s, 5 * s, -26 * s, 0, -34 * s, -5 * s, -26 * s)
  lg.setColor(1, 1, 1, 0.4)
  lg.polygon("fill", -5 * s, 18 * s, 0, 18 * s, 0, -34 * s, -5 * s, -26 * s)
  rgb({ 0.55, 0.42, 0.28 })
  lg.rectangle("fill", -14 * s, 18 * s, 28 * s, 5 * s)
  lg.rectangle("fill", -3 * s, 23 * s, 6 * s, 12 * s)
  lg.pop()
end
function icons.chest(c, s, mark)
  rgb(c, 0.6)
  lg.rectangle("fill", -28 * s, -6 * s, 56 * s, 32 * s, 3 * s)
  rgb(c)
  lg.rectangle("fill", -28 * s, -26 * s, 56 * s, 20 * s, 8 * s)
  rgb({ 0.85, 0.7, 0.3 })
  lg.rectangle("fill", -28 * s, -8 * s, 56 * s, 4 * s)
  lg.rectangle("fill", -5 * s, -12 * s, 10 * s, 12 * s)
  if mark == "eye" then
    lg.setColor(0.9, 0.5, 1, 1)
    lg.ellipse("fill", 0, 12 * s, 10 * s, 5 * s)
    lg.setColor(0.1, 0, 0.1, 1)
    lg.circle("fill", 0, 12 * s, 3 * s)
  elseif mark == "skull" then
    lg.setColor(0.95, 0.92, 0.85)
    lg.circle("fill", 0, 10 * s, 8 * s)
    lg.setColor(0.2, 0.15, 0.1)
    lg.circle("fill", -3 * s, 9 * s, 2 * s); lg.circle("fill", 3 * s, 9 * s, 2 * s)
  end
end
function icons.bag(c, s)
  rgb(c)
  lg.circle("fill", 0, 8 * s, 24 * s)
  lg.polygon("fill", -10 * s, -14 * s, 10 * s, -14 * s, 14 * s, -26 * s, -14 * s, -26 * s)
  rgb({ 0.85, 0.7, 0.3 })
  lg.rectangle("fill", -12 * s, -16 * s, 24 * s, 4 * s)
  lg.setColor(1, 0.92, 0.5)
  lg.setFont(A.fonts.px20)
  lg.printf("$", -20 * s, -2 * s, 40 * s, "center")
end
-- враг: тело + глаза; форма зависит от id
function icons.enemy(c, s, id)
  local body = c
  if id == "slime" or id == "witch" then
    rgb({ 0.35, 0.7, 0.3 })
    lg.ellipse("fill", 0, 12 * s, 30 * s, 20 * s)
    lg.circle("fill", 0, -2 * s, 20 * s)
  elseif id == "bat" or id == "wraith" then
    rgb({ 0.3, 0.25, 0.4 })
    lg.polygon("fill", -40 * s, -10 * s, -10 * s, -4 * s, -18 * s, 14 * s)
    lg.polygon("fill", 40 * s, -10 * s, 10 * s, -4 * s, 18 * s, 14 * s)
    lg.circle("fill", 0, 0, 16 * s)
  elseif id == "golem" then
    rgb({ 0.45, 0.42, 0.4 })
    lg.rectangle("fill", -26 * s, -24 * s, 52 * s, 50 * s, 6 * s)
  elseif id == "totem" then
    rgb({ 0.5, 0.32, 0.2 })
    lg.rectangle("fill", -16 * s, -30 * s, 32 * s, 60 * s, 4 * s)
    rgb({ 0.9, 0.3, 0.2 })
    lg.rectangle("fill", -20 * s, -6 * s, 40 * s, 6 * s)
  elseif id == "spider" then
    rgb({ 0.25, 0.2, 0.25 })
    lg.setLineWidth(3 * s)
    for i = -1, 1, 2 do for k = 0, 2 do lg.line(0, 4 * s, i * 32 * s, (-10 + k * 12) * s) end end
    lg.circle("fill", 0, 4 * s, 16 * s)
  elseif id == "skeleton" then
    rgb({ 0.9, 0.88, 0.8 })
    lg.circle("fill", 0, -4 * s, 20 * s)
    lg.rectangle("fill", -10 * s, 10 * s, 20 * s, 12 * s)
  else
    rgb({ body[1] * 1.4, body[2] * 1.2, body[3] * 1.2 })
    lg.circle("fill", 0, 2 * s, 24 * s)
    lg.polygon("fill", -20 * s, -12 * s, -12 * s, -34 * s, -6 * s, -16 * s)
    lg.polygon("fill", 20 * s, -12 * s, 12 * s, -34 * s, 6 * s, -16 * s)
  end
  -- глаза
  lg.setColor(1, 0.85, 0.2)
  lg.circle("fill", -8 * s, -2 * s, 5 * s)
  lg.circle("fill", 8 * s, -2 * s, 5 * s)
  lg.setColor(0.1, 0, 0)
  lg.circle("fill", -8 * s, -2 * s, 2 * s)
  lg.circle("fill", 8 * s, -2 * s, 2 * s)
end
function icons.crown(c, s)
  lg.setColor(1, 0.8, 0.2)
  lg.polygon("fill", -30 * s, 10 * s, -30 * s, -16 * s, -15 * s, -2 * s, 0, -22 * s, 15 * s, -2 * s, 30 * s, -16 * s, 30 * s, 10 * s)
  lg.setColor(0.9, 0.2, 0.3)
  lg.circle("fill", 0, 2 * s, 5 * s)
end
function icons.gem(c, s)
  rgb(c)
  lg.polygon("fill", 0, -26 * s, 22 * s, -6 * s, 0, 26 * s, -22 * s, -6 * s)
  lg.setColor(1, 1, 1, 0.4)
  lg.polygon("fill", 0, -26 * s, 22 * s, -6 * s, 0, -6 * s)
  lg.setColor(0, 0, 0, 0.25)
  lg.polygon("fill", 0, 26 * s, -22 * s, -6 * s, 0, -6 * s)
end
D.icons = icons


function D.itemColor(id)
  local def = G.Items.list[id]
  if def.cursed then return A.colors.cursed end
  return A.colors[def.rarity]
end

-- цвет рамки по типу карты
local frameCol = {
  enemy = { 0.62, 0.2, 0.2 }, boss = { 0.5, 0.22, 0.58 }, potion = { 0.6, 0.3, 0.32 }, mana = { 0.3, 0.4, 0.7 },
  shield = { 0.5, 0.55, 0.62 }, gold = { 0.72, 0.58, 0.24 }, heart = { 0.66, 0.26, 0.38 }, toxin = { 0.34, 0.56, 0.26 },
  blade = { 0.55, 0.57, 0.64 }, chest = { 0.58, 0.4, 0.22 }, trophy_chest = { 0.62, 0.6, 0.52 },
  curse_chest = { 0.45, 0.2, 0.52 }, merchant = { 0.26, 0.5, 0.4 }, hero = { 0.85, 0.66, 0.3 },
  shrine = { 0.8, 0.68, 0.3 }, trace = { 0.48, 0.42, 0.36 }, gift = { 0.72, 0.2, 0.22 },
}

local function cardKey(card)
  if card.loot then return "loot" end
  if card.kind == "choice" then return "c:" .. (card.cat or "find") end
  if card.kind == "item" then return "i:" .. card.id end
  if card.kind == "trace" then return "t:" .. card.id end
  if card.kind == "shrine" then return "shrine:" .. (D.season or "") end
  return card.kind
end

-- Карта как настоящая игральная: бумажная основа со скруглёнными углами,
-- окно с картинкой, индексы и «точки» в углах. Всё гладкое, кэшируется в канвас.
local TOP, BOT = 32, 36 -- поля бумаги сверху (индекс) и снизу (название)
D.TOP, D.BOT = TOP, BOT
local PAPER = { 0.89, 0.84, 0.73 }
local LIGHT_PLATE = { 0.97, 0.94, 0.87 }   -- обводка текста на крупном арте светлых карт
local DARK_OUT = { 0.07, 0.05, 0.09 }      -- и тёмных
local INK = { 0.16, 0.12, 0.1 }
local INK_RED = { 0.64, 0.14, 0.12 }

-- Категории карт: свой цвет бумаги и подпись в углу, чтобы тип читался сразу.
-- dark — тёмная бумага, на ней светлые числа и подписи.
local CATS = {
  monster = { paper = { 0.95, 0.93, 0.89 }, ink = INK },
  supply  = { paper = { 0.72, 0.8, 0.87 }, ink = INK },
  item    = { paper = { 0.95, 0.83, 0.52 }, ink = INK },
  find    = { paper = { 0.45, 0.32, 0.22 }, ink = { 0.97, 0.9, 0.78 }, dark = true },
  hazard  = { paper = { 0.22, 0.29, 0.16 }, ink = { 0.9, 0.96, 0.78 }, dark = true },
  remains = { paper = { 0.66, 0.64, 0.6 }, ink = INK },
  portal  = { paper = { 0.22, 0.15, 0.3 }, ink = { 0.98, 0.9, 0.98 }, dark = true },
}
D.CATS = CATS
local SUPPLY = { potion = true, mana = true, shield = true, gold = true, heart = true, blade = true }
local FIND = { chest = true, trophy_chest = true, curse_chest = true, merchant = true, gift = true }
function D.category(card)
  local k = card.kind
  if card.loot then return "find" end
  if k == "choice" then return card.cat or "find" end
  if k == "enemy" or k == "boss" then return "monster" end
  if SUPPLY[k] then return "supply" end
  if k == "item" then return "item" end
  if FIND[k] then return "find" end
  if k == "toxin" then return "hazard" end
  if k == "shrine" then return "portal" end
  if G.CARD_KINDS[k] then return G.CARD_KINDS[k].cat or "find" end
  if k == "trace" then
    local fx = G.TRACES[card.id].fx
    return (fx and fx ~= "trophy") and "hazard" or "remains"
  end
end
local function catOf(card) return CATS[D.category(card) or "supply"] end

-- MSAA у холста карты: в вебе его нет, а на Linux (Mesa, Asahi на Apple M1) MSAA-холст,
-- перерисованный в атлас, выходит сплошь пурпурным — там тоже без него
local FACE_MSAA = (love.system.getOS() == "Web" or love.system.getOS() == "Linux") and 0 or 4
local function newFaceCanvas(w, h)
  local cv = lg.newCanvas(w, h, { dpiscale = A.dpi or 1, msaa = FACE_MSAA })
  lg.push("all")
  lg.setCanvas(cv)
  lg.setScissor() -- холст создаётся посреди кадра: экранные ножницы сюда не относятся
  lg.origin()
  lg.clear(0, 0, 0, 0)
  return cv
end

-- Атлас запечённого: лица карт, тени, рубашка, свечение героя лежат в одной текстуре, и слой
-- поля (D.card pass) склеивается в один вызов отрисовки. Место выдаётся полками; кончилось —
-- атлас очищается целиком, всё запечённое рисуется заново (слоты прошлого поколения не годны).
local ATL = { size = 1024, gen = 0 }
local function atlasReset()
  if not ATL.cv then
    -- без MSAA: в MSAA-холст, который дорисовывают по частям, прошлые места не сохраняются (десктоп)
    ATL.cv = lg.newCanvas(ATL.size, ATL.size, { dpiscale = A.dpi or 1 })
  end
  lg.push("all")
  lg.setCanvas(ATL.cv)
  lg.setScissor()
  lg.clear(0, 0, 0, 0)
  lg.pop()
  ATL.x, ATL.y, ATL.rowH = 0, 0, 0
  ATL.gen = ATL.gen + 1
end
local function atlasAlloc(w, h)
  local pw, ph = math.ceil(w) + 4, math.ceil(h) + 4
  if ATL.x + pw > ATL.size then ATL.x, ATL.y, ATL.rowH = 0, ATL.y + ATL.rowH, 0 end
  if ATL.y + ph > ATL.size then return nil end
  local x, y = ATL.x + 2, ATL.y + 2
  ATL.x, ATL.rowH = ATL.x + pw, math.max(ATL.rowH, ph)
  return x, y
end
-- место в атласе w×h; дальше рисовать как в newFaceCanvas (0,0 — угол места) и закончить lg.pop()
local function newSlot(w, h)
  if not ATL.cv then atlasReset() end
  local x, y = atlasAlloc(w, h)
  if not x then atlasReset(); x, y = atlasAlloc(w, h) end
  lg.push("all")
  lg.setCanvas(ATL.cv)
  lg.setScissor()
  lg.origin()
  lg.translate(x, y)
  ATL.ox, ATL.oy = x, y
  return { q = lg.newQuad(x, y, w, h, ATL.size, ATL.size), gen = ATL.gen, w = w, h = h }
end
local function live(slot) return slot and slot.gen == ATL.gen end
local function drawSlot(slot, x, y) lg.draw(ATL.cv, slot.q, x, y) end
D.drawSlot = drawSlot

-- лёгкая фактура бумаги: мягкие пятна светлее/темнее и волокна (края не пачкаем — грязь у края значит удар).
-- Одна текстура на размер карты и вариант, обрезана по скруглённому краю.
local texCache = {}
local function paperTexture(w, h, variant)
  local key = w .. "x" .. h .. ":" .. variant
  if texCache[key] then return texCache[key] end
  local S = 2
  local W, H = math.floor(w * S), math.floor(h * S)
  local id = love.image.newImageData(W, H)
  local N = love.math.noise
  local ox, oy = variant * 31.7, variant * 17.3
  local r = 8 * S
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      -- скруглённый угол: за ним прозрачно
      local cx = x < r and r - x or (x > W - 1 - r and x - (W - 1 - r) or 0)
      local cy = y < r and r - y or (y > H - 1 - r and y - (H - 1 - r) or 0)
      local a, c = 0, 1
      if cx * cx + cy * cy <= r * r then
        local n = 0.5 * N(x / (26 * S) + ox, y / (26 * S) + oy) + 0.3 * N(x / (8 * S) - ox, y / (8 * S) + oy)
          + 0.2 * N(x / (1.6 * S) + ox, y / (5 * S) - oy) -- вытянуто по вертикали: волокна
        local d = (n - 0.5) * 2
        if d > 0 then c, a = 1, d * 0.09 else c, a = 0, -d * 0.07 end
      end
      if c == 1 then id:setPixel(x, y, 1, 0.98, 0.92, a) else id:setPixel(x, y, 0.3, 0.22, 0.14, a) end
    end
  end
  local img = lg.newImage(id)
  img:setFilter("linear", "linear")
  texCache[key] = img
  return img
end

local function paper(w, h, seed, pc, dark)
  pc = pc or PAPER
  lg.setColor(0.3 * (dark and 0.5 or 1), 0.24 * (dark and 0.5 or 1), 0.19 * (dark and 0.5 or 1))
  roundRect("fill", 0, 0, w, h, 9)
  lg.setColor(pc)
  roundRect("fill", 1, 1, w - 2, h - 2, 8)
  lg.setColor(1, 1, 1, dark and 0.6 or 1)
  lg.draw(paperTexture(w - 2, h - 2, seed % 3), 1, 1, 0, 0.5, 0.5)
  -- зерно и лёгкая потёртость к краям
  local rng = love.math.newRandomGenerator(seed)
  for _ = 1, math.floor(w * h / 30) do
    local x, y = 3 + rng:random() * (w - 6), 3 + rng:random() * (h - 6)
    if dark then lg.setColor(1, 0.95, 0.85, 0.02 + rng:random() * 0.04) else lg.setColor(0.42, 0.33, 0.22, 0.04 + rng:random() * 0.06) end
    lg.rectangle("fill", x, y, 1, 1)
  end
  lg.setLineWidth(3)
  lg.setColor(0.55, 0.45, 0.32, 0.18)
  roundRect("line", 2.5, 2.5, w - 5, h - 5, 7)
end

local function makeFace(w, h, col, seed, cat)
  local cv = newFaceCanvas(w, h)
  paper(w, h, seed, cat and cat.paper, cat and cat.dark)
  -- тонкая цветная линия по бумаге
  lg.setLineWidth(1)
  lg.setColor(col[1], col[2], col[3], 0.45)
  roundRect("line", 4.5, 4.5, w - 9, h - 9, 6)
  lg.pop()
  return cv
end

-- рубашка: карта ещё в тумане
local function makeBack(w, h)
  local cv = newSlot(w, h)
  paper(w, h, 77)
  local x, y, bw, bh = 8, 8, w - 16, h - 16
  lg.setColor(0.36, 0.13, 0.13)
  roundRect("fill", x, y, bw, bh, 5)
  lg.setScissor(ATL.ox + x, ATL.oy + y, bw, bh)
  lg.setLineWidth(1)
  lg.setColor(0.58, 0.26, 0.2, 0.55)
  for k = -h, w + h, 12 do
    lg.line(k, y, k + bh, y + bh)
    lg.line(k, y + bh, k + bh, y)
  end
  lg.setScissor()
  lg.setColor(0.36, 0.13, 0.13)
  lg.circle("fill", w / 2, h / 2, 17)
  lg.setColor(PAPER[1], PAPER[2], PAPER[3], 0.85)
  lg.setLineWidth(1.5)
  lg.circle("line", w / 2, h / 2, 17)
  lg.polygon("fill", w / 2, h / 2 - 9, w / 2 + 6, h / 2, w / 2, h / 2 + 9, w / 2 - 6, h / 2)
  lg.setColor(0.58, 0.26, 0.2)
  roundRect("line", x, y, bw, bh, 5)
  lg.pop()
  return cv
end

local function typeCol(card)
  if card.loot then return frameCol.chest end
  return frameCol[card.kind] or (card.kind == "item" and D.itemColor(card.id)) or (G.CARD_KINDS[card.kind] and G.CARD_KINDS[card.kind].color) or { 0.4, 0.4, 0.45 }
end

local function getFace(card, w, h)
  local key = cardKey(card) .. ":" .. w .. "x" .. h
  local img = cache[key]
  if img then return img end
  local seed = 0
  for i = 1, #key do seed = (seed * 31 + key:byte(i)) % 100000 end
  img = makeFace(w, h, typeCol(card), seed + 1, card.kind ~= "hero" and catOf(card) or nil)
  cache[key] = img
  return img
end

-- лицо карты целиком для одной карты: бумага + грязь направления удара + название + нижние точки.
-- Всё это не меняется от кадра к кадру, поэтому рисуется в холст один раз.
local fullCache = {}
local function getFullFace(card, w, h, cat, col, label, drawExtras)
  local key = cardKey(card) .. ":" .. (card.id or "") .. ":" .. w .. "x" .. h .. ":" .. (label or "") .. ":" .. (card.kind == "enemy" and card.zone or "")
  local img = fullCache[key]
  if live(img) then return img end
  local base = getFace(card, w, h)
  local cv = newSlot(w, h)
  lg.setColor(1, 1, 1, 1)
  lg.draw(base, 0, 0)
  lg.translate(w / 2, h / 2)
  drawExtras()
  lg.pop()
  fullCache[key] = cv
  return cv
end

-- лицо героя: копия бумаги в атласе, чтобы свечение, тень и лицо шли из одной текстуры
local heroFace
local function getHeroFace(w, h)
  if live(heroFace) and heroFace.w == w then return heroFace end
  local base = getFace({ kind = "hero" }, w, h)
  heroFace = newSlot(w, h)
  lg.setColor(1, 1, 1, 1)
  lg.draw(base, 0, 0)
  lg.pop()
  return heroFace
end

local backCache = {}
local function getBack(w, h)
  local key = w .. "x" .. h
  if not live(backCache[key]) then backCache[key] = makeBack(w, h) end
  return backCache[key]
end

-- карты лежат чуть неровно: свой наклон и сдвиг у каждой
local jit = setmetatable({}, { __mode = "k" })
local function jitter(card)
  local j = jit[card]
  if not j then
    local r = love.math.random
    j = { (r() - 0.5) * 0.075, (r() - 0.5) * 4, (r() - 0.5) * 4 }
    jit[card] = j
  end
  return j
end

-- мягкая тень под картой: четыре скруглённых слоя, запечены в холст один раз на размер карты
local shadowCache = {}
local function shadow(w, h, a)
  local key = w .. "x" .. h
  local c = shadowCache[key]
  if not live(c) then
    c = newSlot(w + 12, h + 16)
    lg.translate(w / 2 + 3, h / 2 + 3)
    for i = 3, 0, -1 do
      lg.setColor(0, 0, 0, 0.13)
      roundRect("fill", -w / 2 + 3 - i, -h / 2 + 6 - i, w + i * 2, h + i * 2, 9 + i)
    end
    lg.pop()
    shadowCache[key] = c
  end
  -- в слое теней (D.card pass "shadow") режим смешивания ставит поле один раз на все карты
  if not D.shadowPass then lg.setBlendMode("alpha", "premultiplied") end
  lg.setColor(a, a, a, a)
  drawSlot(c, -w / 2 - 3, -h / 2 - 3)
  if not D.shadowPass then lg.setBlendMode("alpha") end
end

-- значок рядом с числом: что именно означает цифра
local SUITS = {
  enemy = { "fang", { 0.64, 0.14, 0.12 } }, boss = { "fang", { 0.64, 0.14, 0.12 } },
  blade = { "sword", { 0.35, 0.37, 0.44 } }, potion = { "heart", { 0.72, 0.16, 0.2 } },
  heart = { "heart", { 0.72, 0.16, 0.36 } }, mana = { "flask", { 0.22, 0.38, 0.8 } },
  shield = { "shield", { 0.38, 0.44, 0.54 } }, gold = { "coin", { 0.78, 0.58, 0.12 } },
  toxin = { "drop", { 0.3, 0.55, 0.18 } },
}
D.SUITS = SUITS
-- урон врага: жирный клинок, читается в мелком размере
function icons.fang(c, s)
  lg.push(); lg.rotate(math.pi / 4)
  rgb(c)
  lg.polygon("fill", -9 * s, 14 * s, 9 * s, 14 * s, 9 * s, -22 * s, 0, -36 * s, -9 * s, -22 * s)
  lg.rectangle("fill", -22 * s, 14 * s, 44 * s, 9 * s)
  lg.rectangle("fill", -6 * s, 23 * s, 12 * s, 14 * s)
  lg.pop()
end
local function suit(kind, x, y, a, size, over)
  local sd = SUITS[kind]
  if not sd then return end
  local sc = (size or 15) / 70
  lg.push()
  lg.translate(x, y)
  local c = over or sd[2]
  -- icons.* красят через rgb без альфы; альфа карты учитывается через цвет
  icons[sd[1]]({ c[1], c[2], c[3] }, sc)
  lg.pop()
end
D.suit = suit

-- «масть» в углу
local function pip(x, y, col, a, r)
  r = r or 4
  lg.setColor(col[1], col[2], col[3], a)
  lg.polygon("fill", x, y - r, x + r * 0.75, y, x, y + r, x - r * 0.75, y)
end

local function inkFor(kind)
  if kind == "enemy" or kind == "boss" or kind == "potion" or kind == "heart" then return INK_RED end
  return INK
end

local function corners(w, h, col, a, skipTL, skipTR, skipBottom)
  local pc = { col[1] * 0.85, col[2] * 0.85, col[3] * 0.85 }
  if not skipTL then pip(-w / 2 + 15, -h / 2 + TOP / 2 + 1, pc, a) end
  if not skipTR then pip(w / 2 - 15, -h / 2 + TOP / 2 + 1, pc, a) end
  if skipBottom then return end
  pip(-w / 2 + 15, h / 2 - BOT / 2 - 1, pc, a, 3.5)
  pip(w / 2 - 15, h / 2 - BOT / 2 - 1, pc, a, 3.5)
end

-- индекс (значение) в левом верхнем углу; возвращает ширину
-- обводка текста на крупном арте (вместо подложек): цвет обводки или nil
local OUT
local OUT_D = { { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 }, { -2, -2 }, { 2, -2 }, { -2, 2 }, { 2, 2 }, { -1, -2 }, { 1, 2 }, { -2, 1 }, { 2, -1 } }
-- все подписи и числа на картах — с обводкой: одинаково на любом фоне. Цвет обводки — OUT,
-- а если не задан — по яркости текста (тёмный текст — светлая обводка, светлый — тёмная)
local function oprint(txt, x, y, r, sx, sy, ink, a)
  local out = OUT or ((0.3 * ink[1] + 0.59 * ink[2] + 0.11 * ink[3]) > 0.5 and DARK_OUT or LIGHT_PLATE)
  lg.setColor(out[1], out[2], out[3], a)
  lg._tfOutline = true   -- для проверки текстов (client/textfit.lua): обводка — не текст
  for _, d in ipairs(OUT_D) do lg.print(txt, x + d[1], y + d[2], r or 0, sx or 1, sy or sx or 1) end
  lg._tfOutline = nil
  lg.setColor(ink[1], ink[2], ink[3], a)
  lg._tfOutlined = out   -- проверке текстов: фон под буквами — цвет обводки
  lg.print(txt, x, y, r or 0, sx or 1, sy or sx or 1)
  lg._tfOutlined = nil
end
local function index(txt, x, y, ink, a, big)
  local f = big and A.fonts.card34 or A.fonts.card22
  lg.setFont(f)
  oprint(txt, x, y - f:getHeight() / 2, 0, 1, 1, ink, a)
  return f:getWidth(txt)
end

-- спрайт не помещается в обычное окно при ×3 — рисуем его на всю карту
function D.isFullArt(name)
  local d = name and S.defs[name]
  return d ~= nil and (d.bw * 3 > D.CW - 26 or d.bh * 3 > D.CH - TOP - BOT - 10)
end

local function cardLabel(label, w, h, a, ink)
  ink = ink or INK
  local lf = A.fonts.ui14
  local avail = w - 48
  if lf:getWidth(label) > avail then lf = A.fonts.ui12 end
  local lw = lf:getWidth(label)
  local k = math.min(1, avail / lw)
  lg.setFont(lf)
  if k >= 0.85 then
    oprint(label, -lw * k / 2, h / 2 - BOT / 2 - lf:getHeight() * k / 2 - 3, 0, k, k, ink, a)
    return
  end
  -- длинное имя — в две строки мелким шрифтом (каждая при нужде чуть сжата по ширине)
  local lines = D.labelLines(label)
  local lh = lf:getHeight() - 2
  local y0 = h / 2 - BOT / 2 - lh * #lines / 2 - 6   -- выше: вторая строка не должна налезать на нижнюю линию
  for i, s in ipairs(lines) do
    local sw = lf:getWidth(s)
    local sk = math.min(1, avail / sw)
    oprint(s, -sw * sk / 2, y0 + (i - 1) * lh, 0, sk, 1, ink, a)
  end
end

-- строки подписи карты: одна, если влезает (сжатие не меньше 85%), иначе две примерно равные
function D.labelLines(label, w)
  local avail = (w or D.CW) - 48
  local lf = A.fonts.ui14
  if lf:getWidth(label) <= avail then return { label }, lf, 1 end
  lf = A.fonts.ui12
  if avail / lf:getWidth(label) >= 0.85 then return { label }, lf, avail / lf:getWidth(label) end
  local lines, k = D.twoLines(label, lf, avail)
  return lines, lf, k
end

-- текст в две строки: разрез по пробелу (или после дефиса), при котором длинная строка короче всего;
-- k — во сколько раз сжать строки по ширине, чтобы влезли в avail
function D.twoLines(label, lf, avail)
  local best, bw
  for p, c in label:gmatch("()([ -])") do
    local a, b = label:sub(1, c == "-" and p or p - 1), label:sub(p + 1)
    local m = math.max(lf:getWidth(a), lf:getWidth(b))
    if not bw or m < bw then best, bw = { a, b }, m end
  end
  if not best then return { label }, math.min(1, avail / lf:getWidth(label)) end
  return best, math.min(1, avail / bw)
end
D.getFace = getFace

-- какой спрайт рисовать на карте: name, tint
local function spriteFor(card)
  local k = card.kind
  if k == "choice" then return card.sprite, card.tint end
  -- ручной арт (assets/hand*/src/h_<id>) важнее сгенерированного и без подкраски
  if (k == "enemy" or k == "boss") and S.defs["h_" .. card.id] then return "h_" .. card.id end
  if k == "enemy" then local e = S.enemy[card.id]; if type(e) == "table" then return e[1], e[2] end; return e end
  if k == "shrine" and D.season and S.shrineBy[D.season] then return S.shrineBy[D.season] end
  if k == "trace" then return S.trace[card.id] end
  if card.loot then return "chest_full_open" end
  if k == "boss" then local b = S.boss[card.id] or { "big_demon" }; return b[1], b[2] end
  if k == "item" then local n = D.itemSprite(card.id); return n or "px_gem", (not n) and D.itemColor(card.id) or nil end
  return S.kind[k]
end
D.spriteFor = spriteFor

-- значок удара в правом нижнем углу (иконки пака pbarry): копьё — бьёт только прямо,
-- залп стрел — прямо и наискосок, лук — через ряд. У мирных значка нет.
local ZONE_ICON = { front = "sk_4_1", fan = "sk_4_4", lunge = "sk_4_5" }
D.ZONE_ICON = ZONE_ICON
-- направление удара: мягкое красное свечение у нижнего края карты — внизу слева, по центру
-- или справа, туда, куда атакует монстр. Без значков: догадаться можно по свету.
local glowCache = {}
-- маска по ширине: где бьёт монстр (соседние пятна сливаются)
local function zoneMask(u, cells)
  local k = 0
  for c, on in pairs(cells) do
    if on then
      local d = math.min(1, math.abs(u - (c + 1) / 2) / 0.7)
      k = math.min(1, k + (1 - d * d) ^ 2)
    end
  end
  return k
end
-- замызганный край: неровные пятна грязи и крапинки у нижнего края с той стороны, куда бьёт монстр
local function grimeImage(w, gh, zone, cells, seed)
  local key = w .. ":" .. gh .. ":" .. zone .. ":" .. seed
  if glowCache[key] then return glowCache[key] end
  local S = 1
  local W, H = math.floor(w * S), math.floor(gh * S)
  local id = love.image.newImageData(W, H)
  local rng = love.math.newRandomGenerator(seed * 7919 + #zone)
  local ox, oy = seed * 13.7, seed * 5.3
  local N = love.math.noise
  for y = 0, H - 1 do
    local fy = 1 - y / H -- 1 у нижнего края, 0 сверху
    for x = 0, W - 1 do
      local u = x / (W - 1)
      local m = zoneMask(u, cells)
      local a = 0
      if m > 0 then
        -- рваная верхняя граница
        local edge = 0.6 + 0.4 * N(x / (45 * S) + ox, oy)
        local v = fy - (1 - edge)
        if v > 0 then
          local n = 0.55 * N(x / (18 * S) + ox, y / (18 * S) + oy) + 0.3 * N(x / (7 * S) - ox, y / (7 * S) + oy) + 0.15 * N(x / (2.5 * S) + ox, y / (2.5 * S) - oy)
          a = m * math.min(1, v / edge) ^ 1.2 * math.max(0, 1.25 * n - 0.1)
          if rng:random() < 0.012 * m * fy then a = math.min(1, a + 0.5) end
        end
      end
      -- скруглённые нижние углы карты: за ними прозрачно
      local cr = 9 * S
      if y < cr and (x < cr or x > W - 1 - cr) then
        local dx = x < cr and (cr - x) or (x - (W - 1 - cr))
        local dy = cr - y
        if dx * dx + dy * dy > cr * cr then a = 0 end
      end
      local t = 0.9 + 0.2 * N(x / (5 * S) - ox, y / (5 * S))
      id:setPixel(x, H - 1 - y, 0.36 * t, 0.27 * t, 0.19 * t, math.min(1, a))
    end
  end
  local img = lg.newImage(id)
  img:setFilter("linear", "linear")
  glowCache[key] = img
  return img
end
local function zoneGlow(card, w, h, a)
  if card.kind ~= "enemy" or card.zone == "passive" then return end
  local cells = G.ZONES[card.zone]
  if not cells then return end
  local gh = math.floor(h * 0.3)
  local seed = 1
  for i = 1, #card.id do seed = (seed * 31 + card.id:byte(i)) % 4 end
  local img = grimeImage(w, gh, card.zone, cells, seed + 1)
  lg.setColor(1, 1, 1, 0.75 * a)
  lg.draw(img, -w / 2, h / 2 - gh)
  lg.setColor(1, 1, 1, a)
end
D.zoneGlow = zoneGlow
local function zoneMarks(card, w, h, a) zoneGlow(card, w, h, a) end


-- статусы: цвет и маленькая векторная иконка (капля яда, перечёркнутый глаз, луна, молния, щит)
local ST_COL = { poison = { 0.32, 0.62, 0.2 }, blind = { 0.45, 0.33, 0.72 }, stealth = { 0.35, 0.45, 0.65 }, powerless = { 0.85, 0.45, 0.12 }, guard = { 0.45, 0.5, 0.58 }, chill = { 0.3, 0.6, 0.85 },
  mirror = { 0.55, 0.72, 0.88 } }
D.ST_COL = ST_COL
-- свои статусы сезонных паков
local PACK_ST = {}
for k, d in pairs(G.STATUSES) do PACK_ST[#PACK_ST + 1] = k; ST_COL[k] = d.color or { 0.6, 0.5, 0.7 } end
table.sort(PACK_ST)
local function statusIcon(k, x, y, r, a, col)
  col = col or { 1, 1, 1 }
  lg.setColor(col[1], col[2], col[3], a)
  if k == "poison" then
    lg.circle("fill", x, y + r * 0.3, r * 0.62)
    lg.polygon("fill", x - r * 0.55, y + r * 0.1, x, y - r, x + r * 0.55, y + r * 0.1)
  elseif k == "blind" then
    lg.setLineWidth(math.max(1, r * 0.22))
    lg.ellipse("line", x, y, r * 0.95, r * 0.55)
    lg.circle("fill", x, y, r * 0.28)
    lg.line(x - r * 0.9, y + r * 0.8, x + r * 0.9, y - r * 0.8)
  elseif k == "stealth" then
    lg.circle("fill", x, y, r * 0.8)
    local bg = ST_COL.stealth
    lg.setColor(bg[1], bg[2], bg[3], a)
    lg.circle("fill", x + r * 0.4, y - r * 0.25, r * 0.7)
  elseif k == "powerless" then
    lg.polygon("fill", x + r * 0.2, y - r, x - r * 0.6, y + r * 0.15, x - r * 0.05, y + r * 0.15, x - r * 0.25, y + r, x + r * 0.6, y - r * 0.15, x + r * 0.05, y - r * 0.15)
  elseif k == "guard" then
    lg.polygon("fill", x - r * 0.75, y - r * 0.75, x + r * 0.75, y - r * 0.75, x + r * 0.7, y + r * 0.1, x, y + r, x - r * 0.7, y + r * 0.1)
  elseif k == "chill" then
    -- снежинка: три перекрещённые линии
    lg.setLineWidth(math.max(1, r * 0.25))
    for i = 0, 2 do
      local an = i * math.pi / 3
      lg.line(x - math.cos(an) * r, y - math.sin(an) * r, x + math.cos(an) * r, y + math.sin(an) * r)
    end
  elseif k == "mirror" then
    -- зеркало: ромб с бликом
    lg.polygon("fill", x, y - r, x + r * 0.75, y, x, y + r, x - r * 0.75, y)
    local bg = ST_COL.mirror
    lg.setColor(bg[1], bg[2], bg[3], a)
    lg.setLineWidth(math.max(1, r * 0.22))
    lg.line(x - r * 0.3, y + r * 0.1, x + r * 0.15, y - r * 0.45)
  elseif G.STATUSES[k] then
    -- свой статус: звезда/круг по форме из пака (shape = "star" | "ring" | "dot")
    local sh = G.STATUSES[k].shape
    if sh == "star" then
      local pts = {}
      for i = 0, 9 do
        local an = -math.pi / 2 + i * math.pi / 5
        local rr = (i % 2 == 0) and r or r * 0.45
        pts[#pts + 1] = x + math.cos(an) * rr; pts[#pts + 1] = y + math.sin(an) * rr
      end
      lg.polygon("fill", pts)
    elseif sh == "ring" then
      lg.setLineWidth(math.max(1, r * 0.3)); lg.circle("line", x, y, r * 0.7)
    else
      lg.circle("fill", x, y, r * 0.7)
    end
  end
end
D.statusIcon = statusIcon

-- иконки умений: пиксельные из пака (S.power); r — радиус круга, в который вписана иконка
D.POWER_COL = { spark = { 1, 0.85, 0.3 }, whirl = { 1, 0.55, 0.25 }, stance = { 0.45, 0.8, 1 }, miasma = { 0.5, 0.9, 0.35 },
  raise_dead = { 0.95, 0.6, 0.75 }, harvest = { 0.85, 0.5, 1 }, drink_venom = { 0.45, 0.95, 0.5 } }
function D.powerIcon(id, x, y, r, a)
  local name = S.power[id]
  if not name then return end
  local sc = S.fit(name, r * 2.3, r * 2.3, 1, 6)
  local d = S.defs[name]
  lg.setColor(1, 1, 1, a or 1)
  S.draw(name, x, y + d.bh * sc / 2, { scale = sc })
end

-- пепел: тлеющий уголёк
function D.ember(x, y, r, a)
  a = a or 1
  lg.setColor(0.95, 0.42, 0.15, a)
  lg.polygon("fill", x, y - r * 1.2, x + r * 0.8, y + r * 0.1, x + r * 0.45, y + r * 0.85, x - r * 0.45, y + r * 0.85, x - r * 0.8, y + r * 0.1)
  lg.setColor(1, 0.82, 0.35, a)
  lg.polygon("fill", x, y - r * 0.35, x + r * 0.4, y + r * 0.35, x, y + r * 0.8, x - r * 0.4, y + r * 0.35)
end
local ST_ORDER = { "poison", "blind", "powerless", "chill", "stealth", "guard" }
for _, k in ipairs(PACK_ST) do ST_ORDER[#ST_ORDER + 1] = k end

-- припасы показывают то, что реально дадут в этом забеге (бонусы предметов, холод), а не базовое число
local PICK = { potion = true, mana = true, shield = true, gold = true, toxin = true, blade = true, heart = true }
local function valueText(card, shownV)
  local k = card.kind
  if card.loot then return nil end
  if PICK[k] and D.state then
    return tostring(G.pickValue(D.state, { kind = k, v = shownV or card.v }))
  end
  if k == "enemy" or k == "boss" or PICK[k] then
    return tostring(shownV or card.v)
  end
  if k == "trace" and G.TRACES[card.id].fx and G.TRACES[card.id].fx ~= "slide" then return tostring(card.v) end
  if G.CARD_KINDS[k] and card.v then return tostring(shownV or card.v) end
end

local function labelFor(card)
  local k = card.kind
  if k == "choice" then return card.title end
  if k == "enemy" then return G.Enemies.list[card.id].name
  elseif k == "boss" then return card.loot and "Сокровища босса" or card.name
  elseif k == "item" then return G.Items.list[card.id].name
  elseif k == "chest" then return "Сундук"
  elseif k == "merchant" then return "Торговец"
  elseif k == "trophy_chest" then return "Сундук трофеев"
  elseif k == "curse_chest" then return "Проклятый сундук"
  elseif k == "potion" then return "Зелье здоровья"
  elseif k == "mana" then return "Зелье маны"
  elseif k == "toxin" then return "Ядовитая лужа"
  elseif k == "gold" then return "Золото"
  elseif k == "shield" then return "Щит"
  elseif k == "heart" then return "Сердце"
  elseif k == "blade" then return "Клинок"
  elseif k == "shrine" then return (D.season == "newyear") and "Ёлка" or "Портал"
  elseif k == "gift" then return "Подарок"
  elseif k == "trace" then return G.TRACES[card.id].name
  elseif G.CARD_KINDS[k] then return G.CARD_KINDS[k].name end
end

-- пиксельная плашка
local function plate(x, y, w, h, a, br)
  lg.setColor(0.03, 0.02, 0.05, 0.8 * a)
  lg.rectangle("fill", x, y, w, h)
  lg.setColor(br[1], br[2], br[3], 0.6 * a)
  lg.rectangle("fill", x, y, w, 1)
  lg.rectangle("fill", x, y + h - 1, w, 1)
end
D.plate = plate

-- o: {x,y,sx,sy,rot,a,flash,shownV,fog,blind,hl}
-- поверженный умениями босс (сила 0) рисуется сундуком с сокровищами
local lootCards = setmetatable({}, { __mode = "k" })
local function lootFor(card)
  local l = lootCards[card]
  if not l then
    l = { kind = "boss", loot = true, id = card.id, name = card.name, v = 0, uid = card.uid }
    lootCards[card] = l
  end
  return l
end

-- pass: nil — карта целиком; иначе один слой ("shadow", "face", "ground", "sprite", "over").
-- Поле рисуется слоями по всем картам: одинаковые текстуры подряд склеиваются в один вызов
-- отрисовки. В Safari на iPhone кадр дорожает с числом вызовов (91 вызов — 18 к/с).
function D.card(card, o, pass)
  if card.kind == "boss" and (o.shownV or card.v) <= 0 then card = lootFor(card) end
  local w, h = D.CW, D.CH
  local wide = (card.kind == "boss" or card.kind == "shrine") and not o.narrow
  if wide then w = D.CW * 3 + 2 * D.GAP end
  if card.kind == "path" then
    if o.reach and (not pass or pass == "over") then
      -- свободная клетка, куда можно шагнуть: пульсирующая рамка и подпись
      local k = 0.55 + 0.25 * math.sin(love.timer.getTime() * 4)
      lg.setColor(1, 0.85, 0.45, 0.08 * (o.a or 1))
      lg.rectangle("fill", o.x - D.CW / 2 + 6, o.y - D.CH / 2 + 6, D.CW - 12, D.CH - 12)
      lg.setColor(1, 0.85, 0.45, k * (o.a or 1))
      lg.setLineWidth(2)
      for i = 0, 7 do
        local x0 = o.x - D.CW / 2 + 6 + i * (D.CW - 12) / 8
        lg.line(x0, o.y - D.CH / 2 + 6, x0 + (D.CW - 12) / 16, o.y - D.CH / 2 + 6)
        lg.line(x0, o.y + D.CH / 2 - 6, x0 + (D.CW - 12) / 16, o.y + D.CH / 2 - 6)
      end
      for i = 0, 9 do
        local y0 = o.y - D.CH / 2 + 6 + i * (D.CH - 12) / 10
        lg.line(o.x - D.CW / 2 + 6, y0, o.x - D.CW / 2 + 6, y0 + (D.CH - 12) / 20)
        lg.line(o.x + D.CW / 2 - 6, y0, o.x + D.CW / 2 - 6, y0 + (D.CH - 12) / 20)
      end
      lg.setFont(A.fonts.ui14)
      lg.printf("свободно", o.x - D.CW / 2, o.y - 9, D.CW, "center")
      return
    end
    return -- пустота бывает только за боссом и на миг, пока карта замещается
  end
  if card.kind == "none" then return end -- место, которого нет в узком ряду
  local a = o.a or 1
  local t = love.timer.getTime()
  local j = jitter(card)
  local js = wide and 0.2 or 1
  lg.push()
  lg.translate(o.x + j[2] * js, o.y + j[3] * js)
  lg.rotate((o.rot or 0) + j[1] * js)
  lg.scale(o.sx or 1, o.sy or o.sx or 1)
  local fx, fy = -w / 2, -h / 2
  if pass == "shadow" or not pass then
    if not D.skip.shadow then shadow(w, h, a) end
    if pass then lg.pop(); return end
  end
  local hl = function()
    if not o.hl then return end
    lg.setColor(1, 0.86, 0.45, (0.6 + 0.3 * math.sin(t * 6)) * a)
    lg.setLineWidth(2.5)
    roundRect("line", fx - 4, fy - 4, w + 8, h + 8, 12)
  end
  if o.fog then
    if not pass or pass == "face" then
      lg.setColor(1, 1, 1, a)
      drawSlot(getBack(w, h), fx, fy)
    end
    if not pass or pass == "over" then hl() end
    lg.pop()
    return
  end
  local col = typeCol(card)
  local cat = catOf(card)
  local label = labelFor(card)
  local face = (not pass or pass == "face" or pass == "over") and getFullFace(card, w, h, cat, col, label, function()
    zoneGlow(card, w, h, 1)
    if label then cardLabel(label, w, h, 1, cat.ink) end
    local pc0 = cat.dark and cat.ink or col
    local pc = { pc0[1] * 0.85, pc0[2] * 0.85, pc0[3] * 0.85 }
    pip(-w / 2 + 15, h / 2 - BOT / 2 - 1, pc, 1, 3.5)
    pip(w / 2 - 15, h / 2 - BOT / 2 - 1, pc, 1, 3.5)
  end)
  if not pass or pass == "face" then
    lg.setColor(1, 1, 1, a)
    if not D.skip.face then drawSlot(face, fx, fy) end
    if pass then lg.pop(); return end
  end

  -- картинка в окне; крупный ручной арт (assets/hand) — на всю карту, текст на подложках
  local name, tint = spriteFor(card)
  local full = D.isFullArt(name)
  if name and not D.skip.sprite and (not pass or pass == "ground" or pass == "sprite") then
    -- картинка по центру окна (у монстра снизу место под схему удара)
    -- без подписи картинке достаётся и нижнее поле
    local bottom = h / 2 - (label and BOT + 6 or 14)
    local top = fy + TOP + 4
    local maxW = w - 26
    local lo, hi = 3, 5
    if wide then maxW, lo, hi = 200, 3, 4 end
    if card.loot then lo, hi = 5, 6 end
    if card.kind == "enemy" then hi = 6 end
    if name == "portal" then lo, hi = 1, 2 end
    if full then top, bottom, maxW, lo, hi = fy + 5, h / 2 - 5, w - 8, 1, 3 end
    local sc = S.fit(name, maxW, bottom - top, lo, hi)
    local sh = (S.defs[name] and S.defs[name].bh or 10) * sc
    local ground = math.floor(top + (bottom - top + sh) / 2 + 0.5)
    local still = (card.loot or card.kind == "chest" or card.kind == "trophy_chest" or card.kind == "curse_chest" or card.kind == "gold") and 1 or nil
    if not pass or pass == "ground" then
      lg.setColor(0.35, 0.25, 0.15, 0.25 * a)
      local sw = (S.defs[name] and S.defs[name].bw or 10) * sc * 0.45
      lg.ellipse("fill", 0, ground, sw, 4)
    end
    if pass == "ground" then lg.pop(); return end
    if tint then lg.setColor(tint[1], tint[2], tint[3], a) else lg.setColor(1, 1, 1, a) end
    S.draw(name, 0, ground, { scale = sc, t = t, phase = S.phase(card), frame = still, fps = name == "portal" and 14 or nil })
    if card.kind == "trophy_chest" then
      lg.setColor(1, 1, 1, a)
      S.draw("skull", 0, ground - 26, { scale = 3 })
    end
    if (o.flash or 0) > 0 then
      lg.setBlendMode("add")
      lg.setColor(1, 1, 1, o.flash * a)
      S.draw(name, 0, ground, { scale = sc, t = t, phase = S.phase(card), frame = still })
      lg.setBlendMode("alpha")
    end
  end
  if pass == "ground" or pass == "sprite" then lg.pop(); return end
  local onlyText = pass == "text"
  if not onlyText then
  if card.kind == "choice" then
    if card.power then D.powerIcon(card.power, 0, fy + TOP + (h - TOP - BOT) / 2 - 2, 30, a) end
    if card.locked then
      lg.setColor(0.05, 0.04, 0.06, 0.55 * a)
      roundRect("fill", fx, fy, w, h, 8)
      D.icon("px_lock", 0, -6, 34, nil, a)
    end
  end
  hl()
  if (o.flash or 0) > 0 then
    lg.setBlendMode("add")
    lg.setColor(1, 1, 1, o.flash * 0.5 * a)
    drawSlot(face, fx, fy)
    lg.setBlendMode("alpha")
  end
  -- индекс и точки в углах
  end
  if D.skip.text then lg.pop(); return end
  local vt = valueText(card, o.shownV)
  if vt and o.blind and card.kind == "enemy" then vt = "?" end
  local tfx = card.kind == "trace" and G.TRACES[card.id].fx
  local hasStatus = (card.kind == "enemy" and card.status) or ((tfx == "poison" or tfx == "blind" or tfx == "powerless" or tfx == "chill") and tfx) or nil
  if not hasStatus and card.kind == "enemy" and G.Enemies.list[card.id] and G.Enemies.list[card.id].mirror then hasStatus = "mirror" end
  local sk = card.kind
  if card.kind == "trace" then sk = tfx == "dmg" and "enemy" or "trace" end
  if vt then
    local big = card.kind == "boss" and not o.narrow
    local plus = (card.kind == "potion" or card.kind == "mana" or card.kind == "gold" or card.kind == "heart") and vt ~= "?"
    plus = plus or tfx == "trophy"
    local txt = (plus and "+" or "") .. vt
    local tw = (big and A.fonts.card34 or A.fonts.card22):getWidth(txt)
    if not pass or onlyText then
      -- на крупном арте без подложек: текст с обводкой цвета бумаги карты
      if full then OUT = cat.dark and DARK_OUT or LIGHT_PLATE end
      index(txt, fx + 13, fy + TOP / 2 + 2, cat.dark and cat.ink or inkFor(sk), a, big)
      OUT = nil
    end
    local over = cat.dark and cat.ink or nil
    if onlyText then
    elseif big then
      suit(sk, fx + 13 + tw + 18, fy + TOP / 2 + 2, a, 28, over)
    else
      suit(sk, fx + 13 + tw + 11, fy + TOP / 2 + 2, a, 16, over)
    end
  end
  if full and label and (not pass or onlyText) then
    -- подложка под имя: на две строки — выше (та же логика выбора, что в cardLabel)
    local avail, lf = w - 48, A.fonts.ui14
    if lf:getWidth(label) > avail then lf = A.fonts.ui12 end
    local two = avail / lf:getWidth(label) < 0.85
    local ph = two and (2 * (lf:getHeight() - 2) + 8) or (BOT - 10)
    local py = two and (h / 2 - BOT / 2 - (lf:getHeight() - 2) - 10) or (h / 2 - BOT + 4)
    OUT = cat.dark and DARK_OUT or LIGHT_PLATE
    cardLabel(label, w, h, a, cat.ink)
    OUT = nil
  end
  if onlyText then lg.pop(); return end
  corners(w, h, cat.dark and cat.ink or col, a, vt ~= nil, hasStatus, true)
  if hasStatus then
    -- кружок с иконкой: «при ударе накладывает»
    local sc = ST_COL[hasStatus] or { 0.5, 0.5, 0.5 }
    lg.setColor(sc[1], sc[2], sc[3], a)
    lg.circle("fill", w / 2 - 17, fy + TOP / 2 + 2, 10)
    statusIcon(hasStatus, w / 2 - 17, fy + TOP / 2 + 2, 6, a)
  end
  lg.pop()
end

-- карточка героя; o.run — бежит (перетаскивание), o.flash — получил урон
function D.hero(o, heroName, heroId)
  local w, h = D.CW, D.CH
  local face = getHeroFace(w, h)
  local t = love.timer.getTime()
  lg.push()
  lg.translate(o.x, o.y)
  lg.rotate((o.rot or 0) - 0.012)
  lg.scale(o.sx or 1, o.sy or o.sx or 1)
  local fx, fy = -w / 2, -h / 2
  -- золотое свечение вокруг героя: слои запечены в холст, в кадре меняется только яркость
  if not live(D._heroGlow) then
    local c = newSlot(w + 20, h + 20)
    lg.translate(w / 2 + 10, h / 2 + 10)
    lg.setColor(1, 0.8, 0.4, 1)
    for i = 1, 3 do
      lg.setColor(1, 0.8, 0.4, 0.33)
      roundRect("fill", -w / 2 - 3 * i, -h / 2 - 3 * i, w + 6 * i, h + 6 * i, 9 + 3 * i)
    end
    lg.pop()
    D._heroGlow = c
  end
  local ga = 0.3 + 0.15 * math.sin(t * 3)
  lg.setBlendMode("alpha", "premultiplied")
  lg.setColor(ga, ga, ga, ga)
  drawSlot(D._heroGlow, fx - 10, fy - 10)
  D.shadowPass = true
  shadow(w, h, 1)
  D.shadowPass = false
  lg.setBlendMode("alpha")
  lg.setColor(1, 1, 1)
  drawSlot(face, fx, fy)
  local base = S.hero[heroId or "wanderer"] or "knight_m"
  local name = base
  if (o.flash or 0) > 0.15 and S.has(base .. "_hit") then name = base .. "_hit"
  elseif o.run and S.has(base .. "_run") then name = base .. "_run" end
  -- без подписи имени: герой по центру карты под строкой здоровья
  local top, bottom = fy + TOP + 4, h / 2 - (o.cost and 20 or 10)
  local hsc = S.fit(base, w - 30, bottom - top, 3, 5)
  local ground = math.floor(top + (bottom - top + S.defs[base].bh * hsc) / 2 + 0.5)
  lg.setColor(0.35, 0.25, 0.15, 0.25)
  lg.ellipse("fill", 0, ground, 26, 4)
  lg.setColor(1, 1, 1)
  S.draw(name, 0, ground, { scale = hsc, t = t, fps = o.run and 12 or 7 })
  if (o.flash or 0) > 0 then
    lg.setBlendMode("add")
    lg.setColor(1, 0.3, 0.3, o.flash * 0.6)
    drawSlot(face, fx, fy)
    lg.setBlendMode("alpha")
  end
  local col = frameCol.hero
  local pc = { col[1] * 0.85, col[2] * 0.85, col[3] * 0.85 }
  -- здоровье и броня героя — индексы его карты; мана — внизу слева: флакон, число и «/цена умения».
  -- Сначала все значки, потом тексты по шрифтам: так они склеиваются в три вызова отрисовки.
  local ty, my = fy + TOP / 2 + 2, h / 2 - TOP / 2 - 2
  local mana = o.cost and o.cost > 0
  local armor = o.armor and o.armor > 0
  local f22 = A.fonts.card22
  if o.hp then suit("potion", fx + 18, ty, 1, 14) else pip(fx + 15, ty, pc, 1) end
  if armor then suit("shield", w / 2 - 16, ty, 1, 14) else pip(w / 2 - 15, ty, pc, 1) end
  if mana then suit("mana", fx + 18, my, 1, 14) end
  local hpw = o.hp and index(tostring(o.hp), fx + 27, ty, INK_RED, 1)
  if armor then
    local s = tostring(o.armor)
    lg.setFont(f22)
    oprint(s, w / 2 - 25 - f22:getWidth(s), ty - f22:getHeight() / 2, 0, 1, 1, { 0.3, 0.36, 0.44 }, 1)
  end
  local mw
  if mana then
    local mc = (o.mana or 0) >= o.cost and { 0.16, 0.36, 0.86 } or { 0.16, 0.25, 0.52 }
    mw = index(tostring(o.mana or 0), fx + 27, my, mc, 1)
  end
  lg.setFont(A.fonts.ui12)
  lg.setColor(INK[1], INK[2], INK[3], 1)
  if o.hp then oprint("/" .. o.maxHp, fx + 28 + hpw, fy + TOP / 2 - 1, 0, 1, 1, INK, 1) end
  if mana then oprint("/" .. o.cost, fx + 28 + mw, my - 3, 0, 1, 1, INK, 1) end
  -- статусы прямо на карте: оттенок + значки с числом у левого края
  local st = o.st or {}
  if (st.poison or 0) > 0 then
    lg.setColor(0.35, 0.75, 0.15, 0.16)
    roundRect("fill", fx + 2, fy + 2, w - 4, h - 4, 8)
    for i = 1, 4 do -- пузырьки яда
      local p = (t * 0.45 + i * 0.27) % 1
      lg.setColor(0.4, 0.8, 0.25, 0.55 * (1 - p))
      lg.circle("fill", fx + 30 + i * 19 + math.sin(t * 2 + i) * 4, h / 2 - BOT - 6 - p * 70, 2.5 + i % 2)
    end
  end
  if (st.blind or 0) > 0 then
    lg.setColor(0.18, 0.1, 0.32, 0.28)
    roundRect("fill", fx + 2, fy + 2, w - 4, h - 4, 8)
  end
  local cy = fy + TOP + 14
  for _, k in ipairs(ST_ORDER) do
    local v = st[k] or 0
    if v > 0 then
      local sc = ST_COL[k]
      lg.setFont(A.fonts.num14)
      local s = tostring(v)
      local pw = 26 + A.fonts.num14:getWidth(s)
      lg.setColor(sc[1], sc[2], sc[3], 0.95)
      roundRect("fill", fx + 7, cy - 11, pw, 22, 11)
      statusIcon(k, fx + 18, cy, 6.5, 1)
      lg.setColor(1, 1, 1)
      lg.print(s, fx + 28, cy - A.fonts.num14:getHeight() / 2)
      cy = cy + 26
    end
  end
  lg.pop()
end

-- иконка-спрайт в HUD/модалках: центр (x, y), вписать в size
function D.icon(name, x, y, size, tint, a)
  local d = S.defs[name]
  if not d then return end
  local sc = S.fit(name, size, size, 1, 6)
  if tint then lg.setColor(tint[1], tint[2], tint[3], a or 1) else lg.setColor(1, 1, 1, a or 1) end
  S.draw(name, x, y + d.bh * sc / 2, { scale = sc, frame = (name:match("^chest") or name == "coin") and 1 or nil })
end

-- иконка предмета
-- спрайт предмета: явная таблица S.item, иначе поле icon в данных предмета
function D.itemSprite(id)
  local def = G.Items.list[id]
  return (def and def.icon) or S.item[id]
end

function D.itemIcon(id, x, y, size, a)
  local n = D.itemSprite(id)
  D.icon(n or "px_gem", x, y, size, (not n) and D.itemColor(id) or nil, a)
end

return D
