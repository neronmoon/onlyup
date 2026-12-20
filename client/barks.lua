-- Выкрики монстров: облачко с репликой над картой. Только визуал, на ход не влияет.
-- Реплики — в данных: core/data/barks.lua (базовые сезоны) и pack.barks / def.barks у сезонных паков.
-- Повод (kind): see — показался на поле, attack — бьёт героя, hurt — получил урон и жив,
-- death — погиб; у боссов ещё intro — первый раз виден, win — герой пал от его удара.
local A = require("client.assets")
local T = require("client.tween")
local G = require("core.game")
local D = require("client.draw")

local B = { list = {}, cd = 0, on = true, t = 0 }

-- Разметка реплик: {стиль}текст{/} — кусок со стилем; без {/} — до конца строки.
-- Стили можно смешивать через запятую: {wave,fire}.
-- Движение:  {wave} волной · {shake} дрожит · {shout} КРИК (красный, крупно, дрожит, облачко с красной рамкой пульсирует)
--            {whisper} шёпот (мелко, бледно) · {big} крупно · {pulse} пульсирует яркостью
-- Цвет:      {red} {green} {blue} {purple} {pink} {orange} {gray} {brown} {#ff8800} — любой цвет кодом
-- Переливы:  {rainbow} радуга · {fire} огонь · {ice} лёд · {toxic} яд · {magic} магия · {blood} кровь · {gold} золото с бликом · {void} тьма
-- Облачко:   {box=rainbow|fire|ice|toxic|magic|blood|gold|dark|void} в любом месте строки — перекрашивает само облачко
--            (dark/void — тёмное облачко со светлым текстом)
-- Шрифт:    {font=hand|pixel|script|poster|old|spooky} (можно вместе со стилями: {wave,font=hand});
--            сам подбирается по форме: крик -> poster, robot -> pixel, scroll -> script, cloud -> hand, ghost -> spooky
-- Форма:    {shape=round|spiky|cloud|ice|fire|drip|ghost|robot|scroll|love} — сама подбирается по стилю
--            (крик -> spiky, шёпот -> cloud, box=ice -> ice, fire -> fire, blood/toxic -> drip, dark/void -> ghost);
--            у монстра в barks можно задать shape = "robot" на все его реплики
-- Пример: "Ты волшебник, {wave,gold}Гарри{/}!", "{box=fire}{shout}ВААААГХ!"
local MOTION = { wave = true, shake = true, shout = true, whisper = true, big = true, pulse = true }
local COLORS = {
  red = { 0.82, 0.1, 0.08 }, green = { 0.1, 0.55, 0.15 }, blue = { 0.1, 0.3, 0.8 }, purple = { 0.5, 0.15, 0.7 },
  pink = { 0.9, 0.3, 0.6 }, orange = { 0.9, 0.45, 0.05 }, gray = { 0.45, 0.43, 0.42 }, brown = { 0.45, 0.25, 0.1 },
}
-- переливы: несколько опорных цветов, по которым бежит волна
local GRAD = {
  fire = { { 0.95, 0.15, 0.05 }, { 1, 0.55, 0.05 }, { 1, 0.85, 0.2 }, { 1, 0.45, 0.05 } },
  ice = { { 0.2, 0.5, 0.95 }, { 0.45, 0.8, 1 }, { 0.75, 0.95, 1 }, { 0.3, 0.6, 0.95 } },
  toxic = { { 0.2, 0.75, 0.1 }, { 0.55, 0.95, 0.1 }, { 0.1, 0.55, 0.2 }, { 0.7, 0.9, 0.2 } },
  magic = { { 0.6, 0.2, 0.95 }, { 0.95, 0.3, 0.75 }, { 0.3, 0.7, 1 }, { 0.75, 0.35, 1 } },
  blood = { { 0.55, 0.02, 0.02 }, { 0.85, 0.08, 0.05 }, { 0.4, 0.0, 0.02 } },
  gold = { { 0.72, 0.5, 0.05 }, { 0.85, 0.65, 0.12 }, { 0.72, 0.5, 0.05 }, { 0.6, 0.4, 0.03 } },
  void = { { 0.35, 0.1, 0.5 }, { 0.1, 0.05, 0.2 }, { 0.5, 0.2, 0.7 } },
}
B.STYLES = { rainbow = true }
for k in pairs(MOTION) do B.STYLES[k] = true end
for k in pairs(COLORS) do B.STYLES[k] = true end
for k in pairs(GRAD) do B.STYLES[k] = true end

local function chars(s)
  local out = {}
  for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do out[#out + 1] = ch end
  return out
end

-- текст -> список кусков { text, style }
function B.parse(text)
  local parts, style, pos, box = {}, nil, 1, nil
  while pos <= #text do
    local a, b, tag = text:find("{([^{}]*)}", pos)
    if not a then parts[#parts + 1] = { text = text:sub(pos), style = style }; break end
    if a > pos then parts[#parts + 1] = { text = text:sub(pos, a - 1), style = style } end
    if tag == "/" or tag == "" then style = nil
    elseif tag:sub(1, 4) == "box=" then box = tag:sub(5)
    elseif tag:sub(1, 6) == "shape=" then B.lastShape = tag:sub(7)
    else
      local st = {}
      for w in tag:gmatch("[^,%s]+") do
        if B.STYLES[w] then st[w] = true
        elseif w:match("^font=%a+$") then st.font = w:sub(6)
        elseif w:match("^#%x%x%x%x%x%x$") then
          st.rgb = { tonumber(w:sub(2, 3), 16) / 255, tonumber(w:sub(4, 5), 16) / 255, tonumber(w:sub(6, 7), 16) / 255 }
        end
      end
      style = next(st) and st or nil
    end
    pos = b + 1
  end
  return parts, box
end

-- свои шрифты реплик (OFL, assets/fonts/barks): имя -> { файл, размер, размер для крика }
local FONTS = {
  hand = { "assets/fonts/barks/hand.ttf", 22, 27 },
  pixel = { "assets/fonts/barks/pixel.ttf", 16, 20 },
  script = { "assets/fonts/barks/script.ttf", 17, 22 },
  poster = { "assets/fonts/barks/poster.ttf", 18, 23 },
  old = { "assets/fonts/barks/old.ttf", 19, 25 },
  spooky = { "assets/fonts/barks/spooky.ttf", 18, 23 },
}
local cache = {}
local function custom(name, big)
  local d = FONTS[name]
  if not d then return nil end
  local key = name .. (big and "!" or "") .. tostring(A.dpi)
  if not cache[key] then
    local ok, f = pcall(love.graphics.newFont, d[1], big and d[3] or d[2], "normal", A.dpi or 1)
    cache[key] = ok and f or false
  end
  return cache[key] or nil
end

local function fontFor(st, auto)
  local name = (st and st.font) or auto
  local big = st and (st.shout or st.big)
  if name then
    local f = custom(name, big)
    if f then return f end
  end
  if big then return A.fonts.ui22b end
  if st and st.whisper then return A.fonts.ui16b or A.fonts.ui14 end
  return A.fonts.ui16b
end
local AUTO_FONT = { spiky = "poster", robot = "pixel", scroll = "script", cloud = "hand", ghost = "spooky" }

-- раскладка по строкам: глифы { ch, style, x, line, w }; перенос по словам
local function layout(text, maxW, defShape)
  local glyphs, words = {}, {}
  local shout = false
  B.lastShape = nil
  local parts, box = B.parse(text)
  local shape = B.lastShape
  local whisper = false
  for _, p in ipairs(parts) do
    if p.style and p.style.shout then shout = true end
    if p.style and p.style.whisper then whisper = true end
  end
  if not shape then
    if shout then shape = "spiky"
    elseif box == "ice" then shape = "ice"
    elseif box == "fire" then shape = "fire"
    elseif box == "blood" or box == "toxic" then shape = "drip"
    elseif box == "dark" or box == "void" then shape = "ghost"
    elseif whisper then shape = "cloud" end
  end
  local autoFont = AUTO_FONT[shape or (defShape or "")]
  for _, p in ipairs(parts) do
    for _, ch in ipairs(chars(p.text)) do
      local f = fontFor(p.style, autoFont)
      glyphs[#glyphs + 1] = { ch = ch, style = p.style, w = f:getWidth(ch), font = f }
    end
  end
  -- многоточие («...», «…») анимируется: точки подпрыгивают по очереди
  local run = 0
  for i, g in ipairs(glyphs) do
    if g.ch == "…" then g.dot = 0; run = 0
    elseif g.ch == "." and ((glyphs[i + 1] and glyphs[i + 1].ch == ".") or run > 0) then g.dot = run; run = run + 1
    else run = 0 end
  end
  -- слова: последовательности без пробелов (пробел прилипает к концу слова)
  local cur = { w = 0 }
  for _, g in ipairs(glyphs) do
    cur[#cur + 1] = g; cur.w = cur.w + g.w
    if g.ch == " " then words[#words + 1] = cur; cur = { w = 0 } end
  end
  if #cur > 0 then words[#words + 1] = cur end
  local lines, line, lw = {}, {}, 0
  for _, wd in ipairs(words) do
    if lw > 0 and lw + wd.w > maxW then lines[#lines + 1] = { g = line, w = lw }; line, lw = {}, 0 end
    for _, g in ipairs(wd) do line[#line + 1] = g; lw = lw + g.w end
  end
  if #line > 0 then lines[#lines + 1] = { g = line, w = lw } end
  local W, H = 0, 0
  for _, l in ipairs(lines) do
    local trail = l.g[#l.g]
    if trail and trail.ch == " " then l.w = l.w - trail.w end
    local h = 0
    for _, g in ipairs(l.g) do h = math.max(h, g.font:getHeight()) end
    if #lines > 1 then h = h + 3 end   -- воздух между строками (пиксельный шрифт иначе слипается)
    l.h = h; H = H + h; W = math.max(W, l.w)
  end
  return { lines = lines, w = W, h = H, shout = shout, n = #glyphs, box = box, shape = shape }
end

-- редко: выкрик должен удивлять, а не висеть над каждым ходом
local CHANCE = { see = 0.08, attack = 0.12, hurt = 0.06, death = 0, intro = 1, win = 1 }
local BOSS_CHANCE = { hurt = 0.15, death = 0, attack = 0.15 }
-- CG_BARKS_ALL=1 — кричат всегда (проверка реплик на скриншотах)
if os and os.getenv and os.getenv("CG_BARKS_ALL") then
  for k in pairs(CHANCE) do CHANCE[k] = 1 end
  for k in pairs(BOSS_CHANCE) do BOSS_CHANCE[k] = 1 end
end

local bossById
local function lines(card, kind)
  if not card or not card.id then return nil end
  local bk = G.Enemies.barks and G.Enemies.barks[card.id]
  if not bk then
    local def = card.kind == "boss" and nil or G.Enemies.list[card.id]
    if card.kind == "boss" then
      if not bossById then bossById = {}; for _, b in ipairs(G.Enemies.bosses) do bossById[b.id] = b end end
      def = bossById[card.id]
    end
    bk = def and def.barks
  end
  local l = bk and bk[kind]
  if type(l) == "string" then l = { l } end
  return l and #l > 0 and l or nil
end
B.lines = lines

-- где облачко: sp — спрайт карты (едет вместе с ней) или {x, y}
-- одиночная точка в конце реплики не нужна: «крушить», а не «крушить.» (многоточие остаётся)
function B.noDot(t)
  local tail = t:match("({/}%s*)$") or t:match("(%s*)$") or ""
  local body = t:sub(1, #t - #tail)
  if body:sub(-1) == "." and body:sub(-2, -2) ~= "." then body = body:sub(1, -2) end
  return body .. tail
end

function B.say(text, sp, boss, shape)
  text = B.noDot(text)
  -- одно облачко на карту: новое заменяет старое
  for i = #B.list, 1, -1 do if B.list[i].sp == sp then table.remove(B.list, i) end end
  while #B.list >= 2 do table.remove(B.list, 1) end
  local b = { text = text, sp = sp, x = sp.x, y = sp.y, s = 0.3, a = 0, boss = boss, age = 0 }
  -- узкое облачко: не шире карты, чтобы было видно, чья реплика
  b.lay = layout(text, boss and 240 or math.floor(D.CW * 1.05), shape)
  b.life = 1.9 + b.lay.n * 0.06
  if shape and not b.lay.shape then b.lay.shape = shape end
  if boss then b.life = b.life + 0.6 end
  T.to(b, 0.2, { s = 1, a = 1 }, "outBack")
  B.list[#B.list + 1] = b
  B.cd = boss and 4 or 7   -- пауза между выкриками, сек
end

-- попробовать крикнуть; force — без случайности и паузы между репликами
local TEST = os and os.getenv and os.getenv("CG_BARK_TEXT")
function B.try(card, kind, sp, force)
  if TEST and sp then B.say(TEST, sp, card.kind == "boss"); return true end
  if not B.on or not sp or not card then return false end
  local boss = card.kind == "boss"
  local l = lines(card, kind)
  if not l then return false end
  if not force then
    if B.cd > 0 and not (boss and (kind == "death" or kind == "intro")) then return false end
    local p = (boss and BOSS_CHANCE[kind]) or CHANCE[kind] or 0.3
    if love.math.random() > p then return false end
  end
  local bk = G.Enemies.barks and G.Enemies.barks[card.id]
  B.say(l[love.math.random(#l)], sp, boss, bk and bk.shape)
  return true
end

-- погибшая карта: облачко остаётся на её месте
-- поле уехало вниз (новый ряд): облачка погибших карт едут вместе с ним
function B.shift(dy, T)
  for _, b in ipairs(B.list) do
    if b.sp and b.sp.static then T.to(b.sp, 0.24, { y = b.sp.y + dy }, "outCubic") end
  end
end

function B.tryAt(card, kind, sp, force)
  if not sp then return false end
  return B.try(card, kind, { x = sp.x, y = sp.y, card = card, static = true }, force)
end

function B.update(dt)
  B.t = B.t + dt
  B.cd = math.max(0, B.cd - dt)
  for i = #B.list, 1, -1 do
    local b = B.list[i]
    b.life = b.life - dt
    b.age = b.age + dt
    if b.sp and not b.sp.dead then b.x, b.y = b.sp.x, b.sp.y end
    -- карта уходит (погибла, уехала с поля, заменена) — облачко гаснет вместе с ней
    if b.sp and not b.sp.static and (b.sp.dying or b.sp.dead) and b.life > 0 then b.life = 0 end
    if b.life <= 0 then
      b.a = b.a - dt * 5
      if b.a <= 0 then table.remove(B.list, i) end
    end
  end
end

function B.active() return #B.list > 0 end
function B.clear() B.list = {} end

local lg
local function hsv(h)
  local i = math.floor(h * 6) % 6
  local f = h * 6 - math.floor(h * 6)
  local q, t = 1 - f, f
  local r = ({ { 1, t, 0 }, { q, 1, 0 }, { 0, 1, t }, { 0, q, 1 }, { t, 0, 1 }, { 1, 0, q } })[i + 1]
  return 0.55 + r[1] * 0.4, 0.45 + r[2] * 0.4, 0.45 + r[3] * 0.4
end

local function grad(list, t)
  t = t % 1 * #list
  local i = math.floor(t)
  local f = t - i
  local a, b = list[i + 1], list[(i + 1) % #list + 1]
  return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
end

-- облачко: фон и рамка по стилю {box=...}
local function lum(r, g, b) return 0.2126 * r + 0.7152 * g + 0.0722 * b end
-- относительная яркость (WCAG): цвет в линейном свете
local function lin(c) return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function relL(r, g, b) return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b) end
B.relL = relL
-- контраст текста с облачком не меньше 4.5:1 (WCAG для мелкого текста): иначе жёлтое на розовом не прочесть.
-- Оттенок сохраняется: на светлом облачке цвет темнеет, на тёмном — светлеет.
local NEED = 5.3
local function contrast(r, g, b, bgL)
  local l = relL(r, g, b)
  if bgL >= 0.18 then
    local want = (bgL + 0.05) / NEED - 0.05
    if l > want then
      -- темнее: подбираем множитель (яркость нелинейна, хватает пары шагов)
      local lo, hi = 0, 1
      for _ = 1, 12 do
        local k = (lo + hi) / 2
        if relL(r * k, g * k, b * k) > want then hi = k else lo = k end
      end
      return r * lo, g * lo, b * lo
    end
  else
    local want = math.min(1, NEED * (bgL + 0.05) - 0.05)
    if l < want then
      local lo, hi = 0, 1
      for _ = 1, 12 do
        local k = (lo + hi) / 2
        if relL(r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k) < want then lo = k else hi = k end
      end
      return r + (1 - r) * hi, g + (1 - g) * hi, b + (1 - b) * hi
    end
  end
  return r, g, b
end

local function boxColors(L, boss, now)
  local box = L.box
  if box == "dark" or box == "void" then
    local r, g, b = 0.1, 0.07, 0.14
    if box == "void" then r, g, b = grad(GRAD.void, now * 0.25); r, g, b = r * 0.45, g * 0.45, b * 0.45 end
    return { r, g, b }, { 0.6, 0.45, 0.85 }, { 0.92, 0.88, 0.98 }
  end
  if box == "rainbow" then
    local r, g, b = hsv(now * 0.3 % 1)
    local r2, g2, b2 = hsv((now * 0.3 + 0.5) % 1)
    return { 0.75 + r * 0.25, 0.75 + g * 0.25, 0.75 + b * 0.25 }, { r2 * 0.8, g2 * 0.8, b2 * 0.8 }
  end
  if GRAD[box] then
    local r, g, b = grad(GRAD[box], now * 0.5)
    return { 0.82 + r * 0.18, 0.82 + g * 0.18, 0.82 + b * 0.18 }, { r * 0.85, g * 0.85, b * 0.85 }
  end
  if L.shout then return { 1, 0.9, 0.86 }, { 0.8, 0.1, 0.08 } end
  if boss then return { 1, 0.93, 0.82 }, { 0.55, 0.12, 0.1 } end
  return { 0.98, 0.96, 0.9 }, { 0.35, 0.25, 0.18 }
end

-- фигура облачка: pass "border" (чуть больше, цветом рамки) и "fill" (фоном)
local function shapeDraw(shape, bw, bh, grow, now, seed, tail)
  local x0, y0, w, h = -bw / 2 - grow, -bh / 2 - grow, bw + grow * 2, bh + grow * 2
  local r = 10 + grow
  if shape == "robot" or shape == "ice" then r = 2 + grow * 0.5 end
  if shape == "cloud" then r = h / 2 end
  lg.rectangle("fill", x0, y0, w, h, r, r, 8)
  local function tri(ax, ay, bx, by, cx, cy) lg.polygon("fill", ax, ay, bx, by, cx, cy) end
  if shape == "spiky" then
    -- зубцы по краю: комиксный «взрыв»
    local n = math.max(6, math.floor((bw + bh) / 16))
    for i = 0, n - 1 do
      -- зубцы бегут по контуру по часовой стрелке
      local t = ((i + 0.5) / n + now * 0.12) % 1
      local px, py, nx, ny
      local per = 2 * (bw + bh)
      local d = t * per
      if d < bw then px, py, nx, ny = -bw / 2 + d, -bh / 2, 0, -1
      elseif d < bw + bh then px, py, nx, ny = bw / 2, -bh / 2 + (d - bw), 1, 0
      elseif d < 2 * bw + bh then px, py, nx, ny = bw / 2 - (d - bw - bh), bh / 2, 0, 1
      else px, py, nx, ny = -bw / 2, bh / 2 - (d - 2 * bw - bh), -1, 0 end
      local len = 9 + 1.5 * math.sin(now * 20 + i * 2.1) + grow * 1.6
      local tx, ty = -ny, nx
      tri(px - tx * (6 + grow), py - ty * (6 + grow), px + tx * (6 + grow), py + ty * (6 + grow), px + nx * len, py + ny * len)
    end
  elseif shape == "cloud" then
    -- клубы по всему контуру, медленно плывут
    local per = 2 * (bw + bh)
    local n = math.max(6, math.floor(per / 24))
    for i = 0, n - 1 do
      local d = (((i + 0.5) / n + now * 0.02) % 1) * per
      local px, py
      if d < bw then px, py = -bw / 2 + d, -bh / 2 + 2
      elseif d < bw + bh then px, py = bw / 2 - 2, -bh / 2 + (d - bw)
      elseif d < 2 * bw + bh then px, py = bw / 2 - (d - bw - bh), bh / 2 - 2
      else px, py = -bw / 2 + 2, bh / 2 - (d - 2 * bw - bh) end
      lg.circle("fill", px, py, h * 0.3 + math.sin(now * 2 + i) * 1.2 + grow)
    end
  elseif shape == "ice" then
    -- сосульки снизу и острые зубцы сверху
    local n = math.max(3, math.floor(bw / 18))
    for i = 0, n - 1 do
      local cx = -bw / 2 + (i + 0.5) * bw / n
      local len = (i % 2 == 0 and 11 or 6) + grow * 1.5
      tri(cx - 5 - grow, bh / 2 - 1, cx + 5 + grow, bh / 2 - 1, cx, bh / 2 + len)
      if i % 2 == 1 then tri(cx - 4 - grow, -bh / 2 + 1, cx + 4 + grow, -bh / 2 + 1, cx + 1, -bh / 2 - 6 - grow) end
    end
  elseif shape == "fire" then
    local n = math.max(4, math.floor(bw / 14))
    for i = 0, n - 1 do
      local cx = -bw / 2 + (i + 0.5) * bw / n
      local len = 8 + 6 * math.abs(math.sin(now * 9 + i * 1.7 + seed)) + grow * 1.5
      tri(cx - 6 - grow, -bh / 2 + 2, cx + 6 + grow, -bh / 2 + 2, cx + math.sin(now * 6 + i) * 3, -bh / 2 - len)
    end
  elseif shape == "drip" then
    local n = math.max(2, math.floor(bw / 30))
    for i = 0, n - 1 do
      local cx = -bw / 2 + (i + 0.7) * bw / n
      local ph = (now * 0.5 + i * 0.37 + seed) % 1
      local len = 4 + ph * 14
      lg.rectangle("fill", cx - 3 - grow, bh / 2 - 2, 6 + grow * 2, len)
      lg.circle("fill", cx, bh / 2 - 2 + len, 4 + grow + ph * 1.5)
    end
  elseif shape == "ghost" then
    -- низ колышется волной, как край балахона
    -- волна бежит по всему контуру (как у крика, только мягкая)
    local per = 2 * (bw + bh)
    local n = math.max(8, math.floor(per / 15))
    for i = 0, n - 1 do
      local d = (((i + 0.5) / n + now * 0.05) % 1) * per
      local px, py
      if d < bw then px, py = -bw / 2 + d, -bh / 2
      elseif d < bw + bh then px, py = bw / 2, -bh / 2 + (d - bw)
      elseif d < 2 * bw + bh then px, py = bw / 2 - (d - bw - bh), bh / 2
      else px, py = -bw / 2, bh / 2 - (d - 2 * bw - bh) end
      lg.circle("fill", px, py, 5.5 + grow)
    end
  elseif shape == "scroll" then
    -- свиток: свёрнутые края слева и справа
    lg.rectangle("fill", -bw / 2 - 8 - grow, -bh / 2 - 4 - grow, 10 + grow * 2, bh + 8 + grow * 2, 5, 5, 6)
    lg.rectangle("fill", bw / 2 - 2 - grow, -bh / 2 - 4 - grow, 10 + grow * 2, bh + 8 + grow * 2, 5, 5, 6)
  elseif shape == "love" then
    for _, cx in ipairs({ -bw / 2 + 4, bw / 2 - 4 }) do
      local s = 1 + 0.15 * math.sin(now * 8) + grow * 0.15
      local y = -bh / 2 - 2
      lg.circle("fill", cx - 3.5 * s, y, 4 * s); lg.circle("fill", cx + 3.5 * s, y, 4 * s)
      tri(cx - 7.6 * s, y + 1, cx + 7.6 * s, y + 1, cx, y + 10 * s)
    end
  end
  -- хвостик
  if shape == "cloud" then
    local tx, ty, dx, dy = tail[1], tail[2], tail[3], tail[4]
    lg.circle("fill", tx + dx * 6, ty + dy * 6, 4 + grow)
    lg.circle("fill", tx + dx * 13, ty + dy * 13, 2.5 + grow)
  elseif tail[5] then
    local ax, ay, bx2, by2, cx2, cy2 = unpack(tail[5])
    local g = grow
    lg.polygon("fill", ax - (tail[3] == 0 and g or 0), ay - (tail[3] ~= 0 and g or 0), bx2 + (tail[3] == 0 and g or 0), by2 + (tail[3] ~= 0 and g or 0), cx2 + tail[3] * g, cy2 + tail[4] * g)
  end
end

function B.draw()
  lg = lg or love.graphics
  local now = B.t
  for _, b in ipairs(B.list) do
    local L = b.lay
    local bw, bh = L.w + 22, L.h + 12
    -- обычный монстр — сбоку от карты (слева у правой колонки, иначе справа); босс (широкая карта) — сверху
    local side = b.side
    if side == nil then
      side = b.boss and 0 or (b.x > A.W / 2 + 20 and -1 or 1)
      b.side = side
    end
    local cx, by
    if side == 0 then
      cx = math.max(bw / 2 + 6, math.min(A.W - bw / 2 - 6, b.x)); by = b.y - 150
    else
      -- облачко заходит на край своей карты
      cx = b.x + side * (D.CW / 2 - 18 + bw / 2)
      cx = math.max(bw / 2 + 4, math.min(A.W - bw / 2 - 4, cx))
      by = b.y - D.CH * 0.22
    end
    local s = b.s
    local jx, jy = 0, 0
    if L.shout then
      -- крик: облачко пульсирует и подрагивает первые полсекунды
      s = s * (1 + 0.05 * math.sin(now * 18))
      if b.age < 0.6 then jx, jy = (love.math.random() - 0.5) * 5, (love.math.random() - 0.5) * 5 end
    end
    lg.push()
    lg.translate(cx + jx, by + jy)
    lg.scale(s)
    -- прозрачность карты: облачко появляется и гаснет вместе с ней
    local spa = (b.sp and not b.sp.static and b.sp.a) or 1
    local a = math.max(0, math.min(1, b.a, spa))
    local tx = math.max(-bw / 2 + 14, math.min(bw / 2 - 14, b.x - cx))
    local tailSide = side ~= 0 and -side or 0   -- хвостик смотрит на карту
    local bg, border, ink = boxColors(L, b.boss, now)
    local shape = L.shape or "round"
    -- хвостик: точка у облачка, направление к карте, треугольник
    local tail
    if tailSide == 0 then
      tail = { tx, bh / 2, 0, 1, { tx - 7, bh / 2 - 1, tx + 7, bh / 2 - 1, tx + 2, bh / 2 + 12 } }
    else
      local ex = tailSide * (bw / 2 - 1)
      tail = { ex, 0, tailSide, 0, { ex, -7, ex, 7, ex + tailSide * 13, 2 } }
    end
    b.seed = b.seed or love.math.random() * 10
    lg.push(); lg.translate(2, 3)
    lg.setColor(0.1, 0.07, 0.05, 0.45 * a); shapeDraw(shape, bw, bh, 0, now, b.seed, tail)
    lg.pop()
    lg.setColor(border[1], border[2], border[3], a); shapeDraw(shape, bw, bh, (L.shout or L.box) and 3 or 2, now, b.seed, tail)
    lg.setColor(bg[1], bg[2], bg[3], a); shapeDraw(shape, bw, bh, 0, now, b.seed, tail)
    if shape == "robot" then
      -- терминал: строки-сканлайны
      lg.setColor(border[1], border[2], border[3], a * 0.12)
      for yy = -bh / 2 + 3, bh / 2 - 3, 4 do lg.rectangle("fill", -bw / 2 + 2, yy, bw - 4, 1) end
    end
    local base = ink or (b.boss and { 0.45, 0.08, 0.06 } or { 0.18, 0.12, 0.1 })
    local bgL = relL(bg[1], bg[2], bg[3])
    local y = -bh / 2 + 6
    local gi = 0
    for _, line in ipairs(L.lines) do
      local x = -line.w / 2
      for _, g in ipairs(line.g) do
        gi = gi + 1
        local st = g.style or {}
        local ox, oy = 0, (line.h - g.font:getHeight()) * 0.7
        local r, gg, bb = base[1], base[2], base[3]
        local ga = a
        -- движение
        if st.wave then oy = oy + math.sin(now * 7 - gi * 0.55) * 3.5 end
        if st.shout or st.shake then
          local k = st.shout and 2.2 or 2
          ox, oy = ox + (love.math.random() - 0.5) * k, oy + (love.math.random() - 0.5) * k
        end
        if st.shout then r, gg, bb = 0.85, 0.08, 0.06 end
        if st.whisper then r, gg, bb = r * 0.4 + 0.6 * 0.3, gg * 0.4 + 0.6 * 0.26, bb * 0.4 + 0.6 * 0.24 end
        -- цвет
        for name, c in pairs(COLORS) do if st[name] then r, gg, bb = c[1], c[2], c[3] end end
        if st.rgb then r, gg, bb = st.rgb[1], st.rgb[2], st.rgb[3] end
        if st.rainbow then r, gg, bb = hsv((now * 0.6 + gi * 0.07) % 1); r, gg, bb = r * 0.75, gg * 0.75, bb * 0.75 end
        for name, list in pairs(GRAD) do
          if st[name] then r, gg, bb = grad(list, now * 0.8 - gi * 0.09) end
        end
        if st.gold then
          -- блик бежит по золоту
          local sweep = (now * 1.2) % 3 * 12 - gi
          local hl = math.max(0, 1 - math.abs(sweep) / 2.5)
          r, gg, bb = r + (1 - r) * hl * 0.9, gg + (1 - gg) * hl * 0.9, bb + (0.7 - bb) * hl * 0.9
        end
        if st.pulse then local p = 0.75 + 0.25 * math.sin(now * 6); r, gg, bb = r * p, gg * p, bb * p end
        -- читаемость: яркий цвет на светлом облачке темнеет, тёмный на тёмном светлеет (оттенок тот же)
        r, gg, bb = contrast(r, gg, bb, bgL)
        if g.dot then
          local ph = math.sin(now * 7 - g.dot * 1.1)
          oy = oy - math.max(0, ph) * 4
          -- прыгают, но не бледнеют: точки и так мелкие
        end
        lg.setFont(g.font)
        lg.setColor(r, gg, bb, ga)
        lg.print(g.ch, x + ox, y + oy)
        x = x + g.w
      end
      y = y + line.h
    end
    lg.pop()
  end
  lg.setColor(1, 1, 1, 1)
end

return B
