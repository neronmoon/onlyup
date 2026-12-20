-- --textfit: проверка, что тексты влезают в свои рамки и не налезают друг на друга.
-- love . --textfit  (EDITION=store love . --textfit — версия для магазина)
-- Печатает «TEXTFIT где | текст | что не так» и итог «TEXTFIT N нарушений».
-- Две части: расчёт по данным (имена на картах, сетка Комнаты, вкладки, шапка, выкрики, всплывашки)
-- и настоящая отрисовка экранов с перехватом print/printf (окно описания, выбор в сундуке и т. п.):
-- текст за краем экрана, слово шире своей колонки, два текста друг на друге, нет глифов в шрифте.
local A = require("client.assets")
local G = require("core.game")
local D = require("client.draw")

local TF = { bad = {} }
local lg = love.graphics

local asText
local function fail(where, txt, why)
  TF.bad[#TF.bad + 1] = { where, asText or txt, why }
end

local function plain(t)
  if type(t) == "table" then
    local o = {}
    for _, v in ipairs(t) do if type(v) == "string" then o[#o + 1] = v end end
    return table.concat(o)
  end
  return tostring(t)
end

-- глифы: все ли буквы текста есть в шрифте
local function glyphs(where, f, txt)
  local s = txt:gsub("[%s\n]", "")
  if s ~= "" and not f:hasGlyphs(s) then
    for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
      if not f:hasGlyphs(ch) then fail(where, txt, "в шрифте нет знака «" .. ch .. "»"); return end
    end
  end
end

---------------------------------------------------------------- перехват отрисовки
-- масштаб текущего преобразования по вертикали (для размера шрифта на экране)
function TF.scaleY()
  local _, y0 = lg.transformPoint(0, 0)
  local _, y1 = lg.transformPoint(0, 1)
  return math.abs(y1 - y0)
end

-- читаемость (WCAG): относительная яркость и контраст двух цветов
local function lin(c) return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function relL(r, g, b) return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b) end
local function ratio(a, b) if a < b then a, b = b, a end; return (a + 0.05) / (b + 0.05) end
TF.relL, TF.ratio = relL, ratio
local rec, recWhere
local function box(x, y, w, h)
  local xs, ys = {}, {}
  for _, p in ipairs({ { x, y }, { x + w, y }, { x, y + h }, { x + w, y + h } }) do
    local a, b = lg.transformPoint(p[1], p[2])
    xs[#xs + 1] = a; ys[#ys + 1] = b
  end
  return math.min(unpack(xs)), math.min(unpack(ys)), math.max(unpack(xs)), math.max(unpack(ys))
end

local function hook()
  local P, PF = lg.print, lg.printf
  lg.print = function(t, x, y, r, sx, sy, ...)
    -- обводка текста (client/draw.lua oprint) — часть фона под текстом: рисуется, но текстом не считается
    if lg._tfOutline then return P(t, x, y, r, sx, sy, ...) end
    if rec and lg.getCanvas() == TF.canvas then
      local f = lg.getFont()
      local s = plain(t)
      local w = 0
      local n = 0
      for line in (s .. "\n"):gmatch("(.-)\n") do w = math.max(w, f:getWidth(line)); n = n + 1 end
      local h = n * f:getHeight() * f:getLineHeight()
      sx = sx or 1; sy = sy or sx
      local x1, y1, x2, y2 = box(x or 0, y or 0, w * sx, h * sy)
      rec[#rec + 1] = { s = s, f = f, x1 = x1, y1 = y1, x2 = x2, y2 = y2, c = { lg.getColor() }, sy = math.abs(sy) * TF.scaleY(), ol = lg._tfOutlined }
      glyphs(recWhere, f, s)
      if TF.hide then return end
    end
    return P(t, x, y, r, sx, sy, ...)
  end
  lg.printf = function(t, x, y, limit, align, r, sx, sy, ...)
    if rec and lg.getCanvas() == TF.canvas then
      local f = lg.getFont()
      local s = plain(t)
      local _, wrap = f:getWrap(s, limit)
      local w = 0
      for _, l in ipairs(wrap) do w = math.max(w, f:getWidth((l:gsub("%s+$", "")))) end
      if w > limit + 0.5 then
        fail(recWhere, s, string.format("слово шире колонки: %d > %d", w, limit))
      end
      local h = #wrap * f:getHeight() * f:getLineHeight()
      local left = x
      if align == "center" then left = x + (limit - w) / 2 elseif align == "right" then left = x + limit - w end
      sx = sx or 1; sy = sy or sx
      local x1, y1, x2, y2 = box(left, y, w * sx, h * sy)
      rec[#rec + 1] = { s = s, f = f, x1 = x1, y1 = y1, x2 = x2, y2 = y2, c = { lg.getColor() }, sy = math.abs(sy) * TF.scaleY() }
      glyphs(recWhere, f, s)
      if TF.hide then return end
    end
    return PF(t, x, y, limit, align, r, sx, sy, ...)
  end
end

-- кадр: рисует f() на своём холсте и проверяет записанные тексты
local function frame(where, f, opts)
  opts = opts or {}
  rec, recWhere = {}, where
  asText = opts.as
  TF.hide = true
  lg.setCanvas(TF.canvas)
  lg.clear(0, 0, 0, 1)
  lg.push("all")
  lg.origin()
  local ok, err = pcall(f)
  lg.pop()
  lg.setCanvas()
  local list = rec
  rec = nil
  TF.hide = false
  if not ok then fail(where, "", "ошибка отрисовки: " .. tostring(err)); return end
  -- фон под текстом: кадр нарисован без текстов, считаем яркость пикселей в рамке каждой надписи
  -- тень надписи (тот же текст со сдвигом на пару пикселей, темнее) — не проверяем на контраст
  for i, a in ipairs(list) do
    for j, b in ipairs(list) do
      if i ~= j and a.s == b.s and math.abs(a.x1 - b.x1) <= 3 and math.abs(a.y1 - b.y1) <= 3 and (a.x1 ~= b.x1 or a.y1 ~= b.y1) then
        if relL(a.c[1], a.c[2], a.c[3]) < relL(b.c[1], b.c[2], b.c[3]) then a.shadow = true end
      end
    end
  end
  local img = TF.canvas:newImageData()
  local IW, IH = img:getDimensions()
  for _, a in ipairs(list) do
    local c = a.c
    if not a.shadow and a.s:gsub("%s", "") ~= "" and c[4] > 0.05 then
      local Ls = {}
      local sum = { 0, 0, 0 }
      local step = math.max(1, math.floor(math.min(a.x2 - a.x1, a.y2 - a.y1) / 6))
      for y = math.max(0, math.floor(a.y1)), math.min(IH - 1, math.floor(a.y2) - 1), step do
        for x = math.max(0, math.floor(a.x1)), math.min(IW - 1, math.floor(a.x2) - 1), step do
          local r, g, b = img:getPixel(x, y)
          Ls[#Ls + 1] = relL(r, g, b)
          sum[1], sum[2], sum[3] = sum[1] + r, sum[2] + g, sum[3] + b
        end
      end
      if #Ls > 0 then
        local n = #Ls
        local br, bg, bb = sum[1] / n, sum[2] / n, sum[3] / n
        table.sort(Ls)
        -- цвет текста с учётом прозрачности
        local al = c[4]
        local tr, tg, tb = c[1] * al + br * (1 - al), c[2] * al + bg * (1 - al), c[3] * al + bb * (1 - al)
        local tl = relL(tr, tg, tb)
        local px = a.f:getHeight() * (a.sy or 1)
        local need = px < 22 and 4.5 or 3
        local worst
        local cr = ratio(tl, relL(br, bg, bb))
        -- текст с обводкой: буквы стоят на цвете обводки, пестрота фона за ней не мешает
        -- худший случай по пестроте фона: 10-й и 90-й процентиль яркости
        worst = math.min(ratio(tl, Ls[math.max(1, math.floor(n * 0.1))]), ratio(tl, Ls[math.max(1, math.ceil(n * 0.9))]))
        if a.ol then cr = ratio(tl, relL(a.ol[1], a.ol[2], a.ol[3])); worst = cr end
        if opts.as then
          -- облачко: копим худший знак, сообщаем один раз
          if cr < need and (not TF.minCr or cr < TF.minCr) then TF.minCr, TF.minNeed = cr, need end
          if px < 14 then TF.small = px end
        else
          if cr < need then fail(where, a.s, string.format("мало контраста с фоном: %.1f:1 (нужно %.1f)", cr, need))
          elseif worst < 2 then fail(where, a.s, string.format("пёстрый фон без подложки: местами %.1f:1", worst)) end
          if px < 14 then fail(where, a.s, string.format("мелко: высота строки %d px", px)) end
        end
      end
    end
  end
  for i, a in ipairs(list) do
    if opts.noOverlap then break end
    if a.x1 < -1 or a.x2 > A.W + 1 or a.y1 < -1 or a.y2 > A.H + 1 then
      fail(where, a.s, string.format("за краем экрана: x %d..%d, y %d..%d", a.x1, a.x2, a.y1, a.y2))
    end
    for j = i + 1, #list do
      local b = list[j]
      -- строка шрифта выше самих букв: сверху и снизу по 15% — воздух
      local ia, ib = (a.y2 - a.y1) * 0.15, (b.y2 - b.y1) * 0.15
      local ix = math.min(a.x2, b.x2) - math.max(a.x1, b.x1)
      local iy = math.min(a.y2 - ia, b.y2 - ib) - math.max(a.y1 + ia, b.y1 + ib)
      -- тень того же текста (сдвиг на пару пикселей) — не наложение
      local shadow = a.s == b.s and math.abs(a.x1 - b.x1) <= 3 and math.abs(a.y1 - b.y1) <= 3
      local minH = math.min(a.y2 - a.y1, b.y2 - b.y1)
      if not shadow and a.s ~= "" and b.s ~= "" and ix > 2 and iy > minH * 0.3 then
        fail(where, a.s .. "  ×  " .. b.s, string.format("тексты наложились (%dx%d)", ix, iy))
      end
    end
  end
end

---------------------------------------------------------------- расчёт по данным
local function cardLabels()
  -- как cardLabel в client/draw.lua: ширина поля w - 48, ui14 -> ui12 -> сжатие по ширине
  local avail = D.CW - 48
  local function check(where, name)
    if not name then return end
    glyphs(where, A.fonts.ui14, name)
    local lines, f, k = D.labelLines(name)
    if k < 0.8 then fail(where, name, string.format("имя на карте (%d строки) сжато до %d%%", #lines, k * 100)) end
  end
  for id, e in pairs(G.Enemies.list) do check("карта монстра " .. id, e.name) end
  for _, b in ipairs(G.Enemies.bosses) do check("карта босса " .. b.id, b.name) end
  for id, it in pairs(G.Items.list) do check("карта предмета " .. id, it.name) end
  for k, c in pairs(G.CARD_KINDS) do check("карта " .. k, c.name) end
end

local function seasonLevels()
  local list = {}
  for _, sid in ipairs(G.Seasons.order) do
    if G.Seasons.inEdition[sid] then
      for _, lid in ipairs(G.Seasons.season(sid).levels) do list[#list + 1] = lid end
    end
  end
  return list
end

local function towerTexts()
  local f16 = A.fonts.ui16b
  local mb = V and V.menuBtn or { 10, 10, 92, 34 }
  -- шапка забега: «Биом — этаж 10 / 10» по центру экрана, слева кнопка «‹ Меню»
  local headW = A.W - 2 * (mb[1] + mb[3] + 6)
  local names = {}
  for id, b in pairs(G.Enemies.biomes) do names[#names + 1] = { "биом " .. id, b.name } end
  if G.Enemies.shrineBiome then names[#names + 1] = { "святилище", G.Enemies.shrineBiome.name } end
  for _, sid in ipairs(G.Seasons.order) do
    local S = G.Seasons.season(sid)
    if S.shrine then names[#names + 1] = { "святилище " .. sid, S.shrine.name } end
  end
  for _, n in ipairs(names) do
    local head = n[2] .. " — этаж 10 / 10"
    -- client/view.lua ужимает шапку в место между кнопками; мельче 80% — плохо читается
    if headW / f16:getWidth(head) < 0.8 then fail("шапка забега, " .. n[1], head, string.format("ужата до %d%%", headW / f16:getWidth(head) * 100)) end
    -- заставка этажа: плашка 30..W-30, шрифт card34
    local sub = n[2] .. " — этаж 10"
    local k = (A.W - 60 - 28) / A.fonts.card34:getWidth(sub)
    if k < 0.7 then fail("заставка этажа, " .. n[1], sub, string.format("ужата в плашку до %d%%", k * 100)) end
  end
end

local app
local function lbTabs()
  -- вкладки лидеров (client/meta_ui.lua MU.drawLb)
  local MU = package.loaded["client.meta_ui"]
  if MU and MU.lbTabsLayout then
    local keep = app.lbBoard
    for _, lid in ipairs(seasonLevels()) do
      app.lbBoard = lid
      local tabs = MU.lbTabsLayout(G.Seasons.defaultOpen)
      for i, t in ipairs(tabs) do
        local w = t.font:getWidth(t.text)
        if w > t.w - 4 then fail("вкладка лидеров " .. t.id, t.text, string.format("шире вкладки: %d > %d", w, t.w - 4)) end
        if t.x < 4 or t.x + t.w > A.W - 4 then fail("вкладка лидеров " .. t.id, t.text, "за краем экрана") end
        local n = tabs[i + 1]
        if n and n.y == t.y and n.x < t.x + t.w - 0.5 then fail("вкладка лидеров " .. t.id, t.text .. " × " .. n.text, "наложились") end
      end
    end
    app.lbBoard = keep
  end
end

local function roomNames()
  local R = require("core.data.room")
  local f = A.fonts.ui12
  -- сетка вещей (client/room.lua): ячейка 104x116, подпись шириной 96 — не больше двух строк над низом плашки
  for _, it in ipairs(R.items) do
    local RMod = require("client.room")
    local nl, k = RMod.nameLines(it.name)
    if #nl > 2 or k < 0.8 then fail("Комната, сетка: " .. it.id, it.name, string.format("%d строки, сжато до %d%%", #nl, k * 100)) end
    -- карточка вещи: «имя · редкость» одной строкой
    local s = it.name .. "  ·  " .. R.RARITY_NAME[it.rarity]
    if A.fonts.ui16b:getWidth(s) > A.W - 120 then fail("Комната, карточка: " .. it.id, s, "не в одну строку") end
    -- экран наград: подпись под значком, 180
    -- экран наград: подпись под значком шириной 180, до строк Славы — две строки
    local _, w2 = f:getWrap(it.name, 180)
    if #w2 > 2 then fail("награды, вещь " .. it.id, it.name, "больше двух строк") end
  end
end

local function barks()
  local B = require("client.barks")
  local seen = {}
  local function lines(where, bk, boss)
    if type(bk) ~= "table" then return end
    for kind, l in pairs(bk) do
      if type(l) == "string" then l = { l } end
      if kind ~= "shape" and type(l) == "table" then
        for _, txt in ipairs(l) do
          if not seen[txt] then
            seen[txt] = true
            local sp = { x = boss and A.W / 2 or 90, y = 400 }
            B.say(txt, sp, boss, bk.shape)
            local b = B.list[#B.list]
            local L = b.lay
            local maxW = boss and 240 or math.floor(D.CW * 1.05)
            if L.w > maxW * 1.25 then fail("выкрик " .. where .. "." .. kind, txt, string.format("слово шире облачка: %d > %d", L.w, maxW)) end
            local maxL = boss and 3 or 4
            if #L.lines > maxL then fail("выкрик " .. where .. "." .. kind, txt, string.format("%d строк — облачко закрывает поле", #L.lines)) end
            for _, ln in ipairs(L.lines) do
              for _, g in ipairs(ln.g) do
                if g.ch ~= " " and not g.font:hasGlyphs(g.ch) then fail("выкрик " .. where .. "." .. kind, txt, "в шрифте нет знака «" .. g.ch .. "»"); break end
              end
            end
            B.clear()
          end
        end
      end
    end
  end
  for id, bk in pairs(G.Enemies.barks or {}) do
    local boss = false
    for _, b in ipairs(G.Enemies.bosses) do if b.id == id then boss = true end end
    lines(id, bk, boss)
  end
  for id, e in pairs(G.Enemies.list) do if e.barks then lines(id, e.barks, false) end end
  for _, b in ipairs(G.Enemies.bosses) do if b.barks then lines(b.id, b.barks, true) end end
end

local function floats()
  -- всплывающие надписи над картой крайней колонки (x = 82) и посередине; шрифт растёт до 1.15 (big — 1.4)
  local cases = {}
  for id, it in pairs(G.Items.list) do cases[#cases + 1] = { "предмет " .. id, it.name, A.fonts.ui22b, A.W / 2, 1.4 } end
  for _, p in pairs(G.Heroes and G.Heroes.powers or {}) do if p.name then cases[#cases + 1] = { "умение", p.name .. "!", A.fonts.ui22b, A.W / 2, 1.4 } end end
  for _, c in ipairs(TF.notes or {}) do cases[#cases + 1] = { "надпись", c, A.fonts.ui16b, 82, 1.15 } end
  for _, c in ipairs(cases) do
    -- client/fx.lua: у края сдвигается внутрь экрана, шире экрана — ужимается
    local w = c[3]:getWidth(c[2]) * c[5]
    local k = math.min(1, (A.W - 16) / w)
    if k < 0.7 then fail("всплывашка, " .. c[1], c[2], string.format("ужата до %d%% — мелко", k * 100)) end
  end
end

---------------------------------------------------------------- экраны
local function screens(app)
  local V = require("client.view")
  local s = app.state
  -- окно описания: каждая карта, каждый предмет, герой
  local cards = {}
  for id in pairs(G.TRACES) do cards[#cards + 1] = { kind = "trace", id = id, v = 1 } end
  for id, def in pairs(G.Enemies.list) do cards[#cards + 1] = { kind = "enemy", id = id, v = 3, zone = def.zone or "front", status = def.status } end
  for _, b in ipairs(G.Enemies.bosses) do cards[#cards + 1] = { kind = "boss", id = b.id, name = b.name, v = 10, trait = b.trait } end
  for _, k in ipairs({ "gold", "potion", "shield", "mana", "heart", "gift", "toxin", "blade", "shrine", "merchant", "ritual_gift", "ritual_omen" }) do cards[#cards + 1] = { kind = k, v = 2 } end
  for k in pairs(G.CARD_KINDS) do cards[#cards + 1] = { kind = k, v = 2 } end
  for id in pairs(G.Items.list) do cards[#cards + 1] = { kind = "item", id = id, v = 0 } end
  for _, c in ipairs(cards) do
    V.info = { card = c, r = 1, c = 1 }
    frame("описание " .. c.kind .. (c.id and (" " .. c.id) or ""), V.drawInfo)
  end
  for id in pairs(G.Items.list) do
    V.info = { item = { id = id, n = 1 } }
    frame("описание предмета " .. id, V.drawInfo)
  end
  V.info = { hero = true }
  frame("описание героя", V.drawInfo)
  V.info = nil
  -- выбор: сундук с каждым предметом, торговец с ценами, святилище с благословениями
  local ids = {}
  for id in pairs(G.Items.list) do ids[#ids + 1] = id end
  table.sort(ids)
  local keep = s.pending
  local keepGold = s.hero.gold
  s.hero.gold = 999
  V.modalA = 1
  for i = 1, #ids, 3 do
    local opts = {}
    for j = i, math.min(#ids, i + 2) do opts[#opts + 1] = { t = "item", id = ids[j], price = 1, cur = "gold" } end
    s.pending = { kind = "merchant", options = opts, canSkip = true }
    frame("торговец: " .. table.concat({ ids[i], ids[i + 1] or "", ids[i + 2] or "" }, ", "), V.drawModal)
  end
  -- товар не по карману (приглушён)
  s.hero.gold = 0
  s.pending = { kind = "merchant", options = { { t = "item", id = ids[1], price = 999, cur = "gold" }, { t = "item", id = ids[2], price = 999, cur = "gold" } }, canSkip = true }
  frame("торговец: не по карману", V.drawModal)
  s.hero.gold = 999
  local bl = {}
  for id in pairs(G.BLESS or {}) do bl[#bl + 1] = id end
  table.sort(bl)
  for i = 1, #bl, 3 do
    local opts = {}
    for j = i, math.min(#bl, i + 2) do opts[#opts + 1] = { t = "bless", id = bl[j] } end
    s.pending = { kind = "shrine", options = opts, canSkip = true }
    frame("святилище: " .. bl[i], V.drawModal)
  end
  s.pending = keep
  s.hero.gold = keepGold
  V.modalA = 0
  -- экраны целиком, как их рисует love.draw (без сдвига и масштаба окна)
  local keepT = { app.ox, app.oy, app.scale, app.scene }
  app.ox, app.oy, app.scale = 0, 0, 1
  local SEL = require("client.select")
  local RM = require("client.room")
  local list = {
    { "меню", function() app.scene = "menu" end },
    { "путь славы", function() app.scene = "path" end },
    { "улучшения", function() app.scene = "upg" end },
    { "достижения", function() app.scene = "ach" end },
    { "авторы", function() app.scene = "credits" end },
    { "лидеры", function() app.scene = "lb" end },
    { "выбор героя", function() SEL.open(); SEL.goStep(1) end },
    { "выбор умения", function() SEL.open(); SEL.goStep(2) end },
    { "Комната", function() RM.open() end },
    { "забег", function() app.scene = "run" end },
  }
  for _, sc in ipairs(list) do
    local ok, err = pcall(sc[2])
    if not ok then fail(sc[1], "", "не открылся: " .. tostring(err)) else
      for _ = 1, 30 do pcall(love.update, 0.05) end
      frame("экран: " .. sc[1], love.draw)
      -- TEXTFIT_DUMP=1: кадр с текстом -> textfit_<n>.png в папке сохранений (посмотреть, что проверялось)
      if os.getenv("TEXTFIT_DUMP") then
        lg.setCanvas(TF.canvas); lg.clear(0, 0, 0, 1); lg.push("all"); lg.origin(); pcall(love.draw); lg.pop(); lg.setCanvas()
        TF.canvas:newImageData():encode("png", "textfit_" .. sc[1]:gsub("%s", "_") .. ".png")
      end
    end
  end
  -- выкрики: каждая реплика в облачке над картой поля, в трёх фазах переливов
  app.scene = "run"
  local B = require("client.barks")
  local seen = {}
  local function each(id, bk, boss)
    if type(bk) ~= "table" then return end
    for kind, l in pairs(bk) do
      if type(l) == "string" then l = { l } end
      if kind ~= "shape" and type(l) == "table" then
        for _, txt in ipairs(l) do
          if not seen[txt] then
            seen[txt] = true
            TF.minCr, TF.small = nil, nil
            for _, ph in ipairs({ 0.3, 1.1, 2.3 }) do
              B.clear()
              B.say(txt, { x = boss and A.W / 2 or 90, y = 420 }, boss, bk.shape)
              local b = B.list[#B.list]
              b.s, b.a, b.age = 1, 1, 1
              B.t = ph
              frame("выкрик " .. id .. "." .. kind, function()
                lg.setColor(0.1, 0.08, 0.1); lg.rectangle("fill", 0, 0, A.W, A.H)
                B.draw()
              end, { as = txt, noOverlap = true })
            end
            asText = txt
            if TF.minCr then fail("выкрик " .. id .. "." .. kind, txt, string.format("знаки местами бледные: %.1f:1 (нужно %.1f)", TF.minCr, TF.minNeed)) end
            if TF.small then fail("выкрик " .. id .. "." .. kind, txt, string.format("мелко: высота строки %d px", TF.small)) end
            asText = nil
          end
        end
      end
    end
  end
  local bossIds = {}
  for _, b in ipairs(G.Enemies.bosses) do bossIds[b.id] = true; if b.barks then each(b.id, b.barks, true) end end
  for id, bk in pairs(G.Enemies.barks or {}) do each(id, bk, bossIds[id]) end
  for id, e in pairs(G.Enemies.list) do if e.barks then each(id, e.barks, false) end end
  B.clear()
  app.ox, app.oy, app.scale, app.scene = keepT[1], keepT[2], keepT[3], keepT[4]
end

function TF.run(a)
  app = a
  TF.canvas = lg.newCanvas(A.W, A.H)
  hook()
  cardLabels()
  towerTexts()
  lbTabs()
  roomNames()
  barks()
  floats()
  screens(app)
  -- одно нарушение (текст + что не так) — одна строка, с первыми местами, где встретилось
  local groups, order = {}, {}
  for _, b in ipairs(TF.bad) do
    local k = b[2] .. "|" .. b[3]
    if not groups[k] then groups[k] = { b = b, wh = {}, seenWh = {} }; order[#order + 1] = k end
    local g = groups[k]
    if not g.seenWh[b[1]] then g.seenWh[b[1]] = true; g.wh[#g.wh + 1] = b[1] end
  end
  local n = #order
  for _, k in ipairs(order) do
    local g = groups[k]
    local wh = table.concat(g.wh, "; ", 1, math.min(3, #g.wh)) .. (#g.wh > 3 and (" и ещё " .. (#g.wh - 3)) or "")
    print("TEXTFIT " .. wh .. " | " .. g.b[2]:gsub("\n", " / ") .. " | " .. g.b[3])
  end
  print("TEXTFIT " .. require("edition").id .. ": " .. n .. " нарушений")
  return n
end

return TF
