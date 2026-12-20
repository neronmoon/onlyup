-- Комната: каталог вещей (изометрия, пак «Semi-realist room generator» + Christmas update, bongseng),
-- отделка и прокачка дома. Только оформление: на забег ничего не влияет.
-- Вещь: sprite = имя в assets/room/atlas.txt без суффикса (_l/_r — две стороны), kind:
--   floor — стоит на полу, занимает w×d клеток; small — мелочь: на пол или на стол/тумбу (surface);
--   carpet — ковёр под мебелью; wall — на стену; garland — под потолком.
-- surface — у вещи есть верх (высота в пикселях пака), на него ставятся другие; on = false — сама только на пол.
-- src — откуда падает: id уровня или "dungeon" (обе башни Подземелья). rarity: common | rare | gold.
local R = {}

R.items = {
  { id = "chair_wood", name = "Деревянный стул", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", back = true, surface = 28 },
  { id = "chair_red", name = "Красный стул", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", back = true, backSwap = true, surface = 28 },
  { id = "chair_blue", name = "Синий стул", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", back = true, backSwap = true, surface = 28 },
  { id = "chair_white", name = "Белый стул", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", back = true, surface = 28 },
  { id = "table_wood", name = "Деревянный стол", kind = "floor", w = 2, d = 2, rarity = "common", src = "dungeon", surface = 43, on = false },
  { id = "table_glass", name = "Стеклянный стол", kind = "floor", w = 2, d = 2, rarity = "rare", src = "dungeon", surface = 43, on = false },
  { id = "coffee_table", name = "Журнальный столик", kind = "floor", w = 2, d = 2, rarity = "common", src = "dungeon", surface = 16, on = false },
  { id = "bed_wood", name = "Деревянная кровать", kind = "floor", w = 3, d = 3, rarity = "rare", src = "dungeon", surface = 30, on = false },
  { id = "bed_space", name = "Кровать «Космос»", kind = "floor", w = 3, d = 3, rarity = "gold", src = "dungeon", surface = 24, on = false },
  { id = "bed_single", name = "Узкая кровать", kind = "floor", w = 2, d = 3, rarity = "common", src = "dungeon", surface = 30, on = false },
  { id = "bedside", name = "Тумбочка", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", surface = 12 },
  { id = "drawer", name = "Синий шкаф", kind = "floor", w = 2, d = 1, rarity = "common", src = "dungeon", surface = 58, on = false },
  { id = "bookshelf", name = "Книжный шкаф", kind = "floor", w = 2, d = 1, rarity = "rare", src = "dungeon", surface = 110, on = false },
  { id = "closet", name = "Платяной шкаф", kind = "floor", w = 2, d = 1, rarity = "rare", src = "dungeon", surface = 93, on = false },
  { id = "lamp_floor", name = "Торшер", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", back = true, on = false },
  { id = "lamp_small", name = "Настольная лампа", kind = "small", w = 1, d = 1, rarity = "common", src = "dungeon", oneSide = true },
  { id = "plant_big", name = "Фикус", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon" },
  { id = "plant_tall", name = "Пальма в горшке", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", on = false },
  { id = "cactus", name = "Кактус", kind = "small", w = 1, d = 1, rarity = "common", src = "dungeon" },
  { id = "tv", name = "Телевизор", kind = "small", w = 1, d = 1, rarity = "rare", src = "dungeon" },
  { id = "tv_stand", name = "Тумба под телевизор", kind = "floor", w = 2, d = 1, rarity = "common", src = "dungeon", surface = 10, on = false },
  { id = "laptop", name = "Ноутбук", kind = "small", w = 1, d = 1, rarity = "rare", src = "dungeon", back = true },
  { id = "books", name = "Стопка книг", kind = "small", w = 1, d = 1, rarity = "common", src = "dungeon", surface = 8 },
  { id = "coffee", name = "Чашка кофе", kind = "small", w = 1, d = 1, rarity = "common", src = "dungeon" },
  { id = "teddy", name = "Плюшевый медведь", kind = "small", w = 1, d = 1, rarity = "rare", src = "dungeon", back = true },
  { id = "cat_sit", name = "Кот", kind = "floor", w = 1, d = 1, rarity = "gold", src = "dungeon" },
  { id = "cat_sleep", name = "Спящий кот", kind = "floor", w = 1, d = 1, rarity = "gold", src = "dungeon" },
  { id = "cat_tower", name = "Когтеточка", kind = "floor", w = 1, d = 1, rarity = "rare", src = "dungeon", back = true, surface = 58, on = false },
  { id = "roomba", name = "Робот-пылесос", kind = "floor", w = 1, d = 1, rarity = "gold", src = "dungeon", surface = 8 },
  { id = "cushion", name = "Подушка для сидения", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", surface = 8 },
  { id = "box", name = "Коробка", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", surface = 17 },
  { id = "carpet_round", name = "Круглый ковёр", kind = "carpet", w = 3, d = 3, rarity = "common", src = "dungeon", oneSide = true },
  { id = "carpet_blue", name = "Синий ковёр", kind = "carpet", w = 3, d = 2, rarity = "rare", src = "dungeon" },
  { id = "coathanger", name = "Вешалка", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", on = false },
  { id = "mirror", name = "Зеркало", kind = "wall", w = 1, d = 1, rarity = "common", src = "dungeon" },
  { id = "paint_scenery", name = "Картина «Пейзаж»", kind = "wall", w = 1, d = 1, rarity = "rare", src = "dungeon" },
  { id = "paint_planet", name = "Картина «Планета»", kind = "wall", w = 1, d = 1, rarity = "rare", src = "dungeon" },
  { id = "paint_people", name = "Картина «Друзья»", kind = "wall", w = 1, d = 1, rarity = "gold", src = "dungeon" },
  { id = "wall_shelf", name = "Полка на стену", kind = "wall", w = 1, d = 1, rarity = "common", src = "dungeon" },
  { id = "window", name = "Окно", kind = "wall", w = 1, d = 1, rarity = "common", src = "dungeon" },
  { id = "ny_tree_small", name = "Маленькая ёлка", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_forest", on = false },
  { id = "ny_tree_tall", name = "Большая ёлка", kind = "floor", w = 2, d = 2, rarity = "gold", src = "ny_forest", on = false },
  { id = "ny_snowglobe", name = "Снежный шар", kind = "small", w = 1, d = 1, rarity = "rare", src = "ny_forest" },
  { id = "ny_wreath", name = "Венок", kind = "wall", w = 1, d = 1, rarity = "common", src = "ny_forest" },
  { id = "ny_blanket_red", name = "Красный плед", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_forest" },
  { id = "ny_carpet_white", name = "Белый ковёр", kind = "carpet", w = 4, d = 3, rarity = "rare", src = "ny_forest" },
  { id = "ny_paint", name = "Зимняя картина", kind = "wall", w = 1, d = 1, rarity = "rare", src = "ny_forest" },
  { id = "ny_window", name = "Окно с рамой", kind = "wall", w = 1, d = 1, rarity = "common", src = "ny_forest" },
  { id = "ny_heater", name = "Вентилятор", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_caves", on = false },
  { id = "ny_heater_box", name = "Обогреватель", kind = "floor", w = 1, d = 1, rarity = "rare", src = "ny_caves", on = false },
  { id = "ny_blanket_blue", name = "Голубой плед", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_caves" },
  { id = "ny_mirror", name = "Праздничное зеркало", kind = "wall", w = 1, d = 1, rarity = "rare", src = "ny_caves" },
  { id = "ny_table_glass", name = "Круглый стеклянный стол", kind = "floor", w = 2, d = 2, rarity = "common", src = "ny_caves", surface = 14, on = false },
  { id = "ny_cushion", name = "Голубая подушка", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_caves", surface = 8 },
  { id = "ny_box_blue", name = "Синий подарок", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_caves", surface = 6 },
  { id = "ny_curtains", name = "Красные шторы", kind = "wall", w = 1, d = 1, rarity = "gold", src = "ny_caves" },
  { id = "ny_santa", name = "Фигурка Деда Мороза", kind = "floor", w = 1, d = 1, rarity = "gold", src = "ny_workshop" },
  { id = "ny_teddy", name = "Новогодний мишка", kind = "small", w = 1, d = 1, rarity = "rare", src = "ny_workshop" },
  { id = "ny_cookies", name = "Банка печенья", kind = "small", w = 1, d = 1, rarity = "common", src = "ny_workshop" },
  { id = "ny_sock", name = "Носок для подарков", kind = "wall", w = 1, d = 1, rarity = "common", src = "ny_workshop" },
  { id = "ny_calendar", name = "Календарь", kind = "wall", w = 1, d = 1, rarity = "common", src = "ny_workshop" },
  { id = "ny_box_red", name = "Красный подарок", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_workshop", surface = 11 },
  { id = "ny_box_small", name = "Маленький подарок", kind = "small", w = 1, d = 1, rarity = "common", src = "ny_workshop", surface = 10 },
  { id = "ny_cupboard", name = "Деревянный буфет", kind = "floor", w = 2, d = 1, rarity = "rare", src = "ny_workshop", surface = 50, on = false },
  { id = "ny_garland", name = "Гирлянда под потолком", kind = "garland", w = 1, d = 1, rarity = "gold", src = "ny_workshop" },
  { id = "ny_blanket_purple", name = "Сиреневый плед", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_forest" },
  { id = "ny_coat", name = "Вешалка с шарфом", kind = "floor", w = 1, d = 1, rarity = "rare", src = "ny_forest", on = false },
  { id = "ny_futon", name = "Футон", kind = "floor", w = 2, d = 3, rarity = "rare", src = "ny_forest", surface = 12, on = false },
  { id = "ny_table_wood", name = "Круглый деревянный стол", kind = "floor", w = 2, d = 2, rarity = "common", src = "ny_forest", surface = 14, on = false },
  { id = "cat_lie", name = "Кот на боку", kind = "floor", w = 1, d = 1, rarity = "gold", src = "ny_forest" },
  { id = "slippers_red", name = "Красные тапочки", kind = "small", w = 1, d = 1, rarity = "common", src = "ny_forest", back = true },
  { id = "ny_blanket_navy", name = "Синий плед", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_caves" },
  { id = "ny_heater_off", name = "Холодный обогреватель", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_caves", retired = true },
  { id = "ny_lamp", name = "Ночник", kind = "small", w = 1, d = 1, rarity = "common", src = "ny_caves" },
  { id = "ny_door", name = "Белая дверь", kind = "wall", w = 1, d = 1, rarity = "common", src = "ny_caves" },
  { id = "bed_grey", name = "Серая кровать", kind = "floor", w = 3, d = 3, rarity = "rare", src = "ny_caves", surface = 24, on = false },
  { id = "mirror_modern", name = "Зеркало в раме", kind = "wall", w = 1, d = 1, rarity = "common", src = "ny_caves" },
  { id = "aircon", name = "Кондиционер", kind = "wall", w = 1, d = 1, rarity = "rare", src = "ny_caves", high = true },
  { id = "slippers_white", name = "Белые тапочки", kind = "small", w = 1, d = 1, rarity = "common", src = "ny_caves", back = true },
  { id = "cat_tv", name = "Кот в колпаке", kind = "floor", w = 1, d = 1, rarity = "gold", src = "ny_caves" },
  { id = "ny_box_blue_small", name = "Маленький синий подарок", kind = "small", w = 1, d = 1, rarity = "common", src = "ny_workshop", surface = 10 },
  { id = "ny_wall_star", name = "Подвесной фонарик", kind = "wall", w = 1, d = 1, rarity = "common", src = "ny_workshop", high = true },
  { id = "amazon_box", name = "Посылка", kind = "floor", w = 1, d = 1, rarity = "common", src = "ny_workshop", surface = 8 },
  { id = "cat_roomba", name = "Кот на пылесосе", kind = "floor", w = 1, d = 1, rarity = "gold", src = "ny_workshop", back = true },
  { id = "bed_red", name = "Красная кровать", kind = "floor", w = 3, d = 3, rarity = "rare", src = "dungeon", surface = 24, on = false },
  { id = "bed_single_red", name = "Узкая красная кровать", kind = "floor", w = 2, d = 3, rarity = "common", src = "dungeon", surface = 30, on = false },
  { id = "closet_blue", name = "Синий шкаф с полками", kind = "floor", w = 2, d = 1, rarity = "rare", src = "dungeon", surface = 110, on = false },
  { id = "shelf_blue", name = "Синяя этажерка", kind = "floor", w = 2, d = 1, rarity = "common", src = "dungeon", surface = 49, on = false },
  { id = "bedside_big", name = "Большая тумба", kind = "floor", w = 1, d = 1, rarity = "common", src = "dungeon", surface = 18 },
  { id = "tv_big", name = "Большой телевизор", kind = "wall", w = 1, d = 1, rarity = "gold", src = "dungeon" },
  { id = "books_shelf", name = "Книги с подставкой", kind = "small", w = 1, d = 1, rarity = "common", src = "dungeon" },
  { id = "slippers_blue", name = "Синие тапочки", kind = "small", w = 1, d = 1, rarity = "common", src = "dungeon", back = true },
  { id = "door_wood", name = "Деревянная дверь", kind = "wall", w = 1, d = 1, rarity = "rare", src = "dungeon" },
}
-- сезонные паки: свои вещи (src — id уровня пака)
for _, pack in ipairs(require("core.data.packs").list) do
  for _, it in ipairs(pack.room or {}) do it.season = pack.id; R.items[#R.items + 1] = it end
end
-- retired: вещь больше не падает (дубль другой вещи или без картинки); у кого уже есть — остаётся
R.byId = {}
for i, it in ipairs(R.items) do it.idx = i; R.byId[it.id] = it end
require("core.data.friends_names").apply("room", R.byId)   -- мемные имена (только для друзей)

-- сколько поворотов у вещи: спиной (back) — 4, двусторонняя — 2, одна сторона — 1
function R.rots(it)
  if it.oneSide or it.kind == "wall" or it.kind == "garland" then return 1 end
  return it.back and 4 or 2
end

-- бывшие отдельные вещи «вид сзади» — теперь та же вещь, повёрнутая спиной
R.ALIAS = { teddy_back = "teddy", chair_red_top = "chair_red", ny_laptop = "laptop" }

-- перенос старых id в профиле: коллекция, добыча, расставленные вещи
function R.migrate(p)
  for old, new in pairs(R.ALIAS) do
    if p.decor and p.decor[old] then
      p.decor[new] = (p.decor[new] or 0) + p.decor[old]; p.decor[old] = nil
    end
    if p.drops and p.drops[old] then
      p.drops[new] = p.drops[new] or {}
      for _, o in ipairs(p.drops[old]) do table.insert(p.drops[new], o) end
      p.drops[old] = nil
    end
    for _, q in ipairs((p.room and p.room.placed) or {}) do
      if q.id == old then q.id = new; q.rot = ((q.rot or 0) % 2) + 2 end
    end
  end
end

-- откуда падают вещи: уровни Подземелья делят общий пул
function R.poolOf(tower)
  local src = (tower == "tower" or tower == "endless" or tower == nil) and "dungeon" or tower
  local out = {}
  for _, it in ipairs(R.items) do if it.src == src and not it.retired then out[#out + 1] = it end end
  return out
end

-- шансы редкости по сложности (Обычная / Героическая / Легендарная)
R.RARITY_W = {
  { common = 70, rare = 25, gold = 5 },
  { common = 40, rare = 45, gold = 15 },
  { common = 15, rare = 50, gold = 35 },
}
R.RARITY_NAME = { common = "Обычная", rare = "Редкая", gold = "Золотая" }
R.DUP_COINS = { common = 15, rare = 30, gold = 60 }

-- вещь за победу над финальным боссом: сначала редкость, потом новая вещь этой редкости
-- (если все такие уже есть — повтор, он превращается в монеты дома)
function R.roll(rng, tower, diff, owned)
  local pool = R.poolOf(tower)
  if #pool == 0 then return nil end
  local w = R.RARITY_W[diff or 1] or R.RARITY_W[1]
  local tot = w.common + w.rare + w.gold
  local x = rng(tot)
  local rar = (x <= w.common and "common") or (x <= w.common + w.rare and "rare") or "gold"
  local fresh, same = {}, {}
  for _, it in ipairs(pool) do
    if it.rarity == rar then
      same[#same + 1] = it
      if not (owned and owned[it.id]) then fresh[#fresh + 1] = it end
    end
  end
  if #fresh == 0 then
    -- новой вещи этой редкости нет: любая новая из пула
    for _, it in ipairs(pool) do if not (owned and owned[it.id]) then fresh[#fresh + 1] = it end end
  end
  if #fresh > 0 then return fresh[rng(#fresh)], false end
  local any = #same > 0 and same or pool
  return any[rng(#any)], true
end

-- отделка: цвета пола и стен (рисуются кодом — это поверхность, а не иконка)
R.FLOORS = {
  { id = "oak", name = "Дуб", c = { 0.55, 0.38, 0.27 }, price = 0 },
  { id = "birch", name = "Берёза", c = { 0.78, 0.64, 0.46 }, price = 60 },
  { id = "walnut", name = "Орех", c = { 0.36, 0.24, 0.18 }, price = 60 },
  { id = "stone", name = "Камень", c = { 0.46, 0.46, 0.5 }, price = 90 },
  { id = "mint", name = "Мята", c = { 0.5, 0.66, 0.6 }, price = 90 },
  { id = "frost", name = "Иней", c = { 0.72, 0.8, 0.88 }, price = 120, season = "newyear" },
}
R.WALLS = {
  { id = "grey", name = "Серые", c = { 0.72, 0.72, 0.76 }, price = 0 },
  { id = "cream", name = "Кремовые", c = { 0.88, 0.82, 0.7 }, price = 60 },
  { id = "sage", name = "Шалфей", c = { 0.58, 0.66, 0.56 }, price = 60 },
  { id = "navy", name = "Синие", c = { 0.3, 0.36, 0.52 }, price = 90 },
  { id = "wine", name = "Вишнёвые", c = { 0.52, 0.24, 0.28 }, price = 90 },
  { id = "pine", name = "Хвойные", c = { 0.2, 0.38, 0.3 }, price = 120, season = "newyear" },
}
-- сезонные паки: свои цвета пола и стен (floors/walls: { id, name, c = {r,g,b}, price })
for _, pack in ipairs(require("core.data.packs").list) do
  for _, f in ipairs(pack.floors or {}) do f.season = pack.id; R.FLOORS[#R.FLOORS + 1] = f end
  for _, f in ipairs(pack.walls or {}) do f.season = pack.id; R.WALLS[#R.WALLS + 1] = f end
end
R.FLOOR_BY, R.WALL_BY = {}, {}
for _, f in ipairs(R.FLOORS) do R.FLOOR_BY[f.id] = f end
for _, f in ipairs(R.WALLS) do R.WALL_BY[f.id] = f end

-- размер комнаты: клеток по стороне; следующий — за монеты и число собранных вещей
R.SIZES = {
  { n = 6, price = 0, need = 0 },
  { n = 8, price = 250, need = 15 },
  { n = 10, price = 700, need = 40 },
}
-- свет: 0 — дневной, дальше тёплые лампы и гирлянда по контуру
R.LIGHTS = {
  { name = "Дневной", price = 0 },
  { name = "Тёплый", price = 120 },
  { name = "Вечерний", price = 300 },
}

function R.newRoom()
  return { size = 1, floor = "oak", wall = "grey", light = 1, own = { oak = true, grey = true }, placed = {}, stack = 1 }
end

-- сколько штук вещи стоит в комнате
function R.placedCount(room, id)
  local n = 0
  for _, p in ipairs(room.placed) do if p.id == id then n = n + 1 end end
  return n
end

-- клетки, занятые вещью на полу (с учётом поворота)
-- rot: 0 — лицом влево, 1 — вправо, 2 — спиной (от «влево»), 3 — спиной (от «вправо»); у вещей без back только 0/1
function R.footprint(it, rot)
  if (rot or 0) % 2 == 1 then return it.d, it.w end
  return it.w, it.d
end

-- Вещи друг на друге. У подставки есть surface — высота верхней грани в пикселях пака.
-- На неё можно поставить любую вещь, кроме ковров, если её клетки целиком лежат на подставке
-- (on = false у вещи — только на пол). Кто на ком стоит, задаёт порядок room.placed:
-- подставка всегда раньше того, что на ней; из нескольких подставок под вещью она стоит на последней.
local function covers(q, qi, x, y, w, d)
  local qw, qd = R.footprint(qi, q.rot)
  return x >= q.x and y >= q.y and x + w <= q.x + qw and y + d <= q.y + qd
end
local function stackable(it) return it and it.kind ~= "wall" and it.kind ~= "garland" and it.kind ~= "carpet" end
R.stackable = stackable

-- может ли вещь it вообще стоять на вещи host
function R.canHold(host, it)
  return host.surface ~= nil and stackable(host) and stackable(it) and it.on ~= false
end

-- подставка под вещью p (или nil — стоит на полу)
function R.hostOf(room, p)
  local it = R.byId[p.id]
  if not stackable(it) then return nil end
  local w, d = R.footprint(it, p.rot)
  local idx
  for i, q in ipairs(room.placed) do if q == p then idx = i; break end end
  if not idx then return nil end
  for i = idx - 1, 1, -1 do
    local q = room.placed[i]
    local qi = R.byId[q.id]
    if qi and R.canHold(qi, it) and covers(q, qi, p.x, p.y, w, d) then return q end
  end
end

-- на какой высоте стоит вещь (сумма верхов подставок под ней)
function R.liftOf(room, p)
  local h, q, n = 0, R.hostOf(room, p), 0
  while q and n < 20 do
    h = h + (R.byId[q.id].surface or 0)
    q, n = R.hostOf(room, q), n + 1
  end
  return h
end

-- то, что стоит прямо на p
function R.riders(room, p)
  local out = {}
  for _, q in ipairs(room.placed) do if q ~= p and R.hostOf(room, q) == p then out[#out + 1] = q end end
  return out
end

-- p и всё, что стоит на нём (на любой высоте), в порядке room.placed
function R.stackOf(room, p)
  local inS, out = { [p] = true }, {}
  for _, q in ipairs(room.placed) do
    if q == p then out[#out + 1] = q
    elseif inS[q] == nil then
      local h = R.hostOf(room, q)
      if h and inS[h] then inS[q] = true; out[#out + 1] = q end
    end
  end
  if #out == 0 then out[1] = p end
  return out
end

-- можно ли поставить вещь it в (x, y) с поворотом rot; skip — сама переносимая вещь (с ней едет всё, что на ней)
-- возвращает ok, host (подставка, на которую она встанет)
function R.canPlace(room, it, x, y, rot, skip)
  local n = R.SIZES[room.size or 1].n
  if it.kind == "wall" or it.kind == "garland" then
    if it.kind == "garland" then
      for _, p in ipairs(room.placed) do if p ~= skip and R.byId[p.id] and R.byId[p.id].kind == "garland" then return false end end
      return true
    end
    if x < 0 or x >= n then return false end
    for _, p in ipairs(room.placed) do
      local pi = R.byId[p.id]
      if p ~= skip and pi and pi.kind == "wall" and p.wall == y and p.x == x then return false end
    end
    return true
  end
  local w, d = R.footprint(it, rot)
  if x < 0 or y < 0 or x + w > n or y + d > n then return false end
  local moving = {}
  if skip then for _, q in ipairs(R.stackOf(room, skip)) do moving[q] = true end end
  -- кого задевает новое место (ковры не мешают мебели; ковёр на ковёр нельзя)
  local hit = {}
  for _, p in ipairs(room.placed) do
    local pi = R.byId[p.id]
    if not moving[p] and pi and pi.kind ~= "wall" and pi.kind ~= "garland" then
      local pw, pd = R.footprint(pi, p.rot)
      if x < p.x + pw and p.x < x + w and y < p.y + pd and p.y < y + d then
        if it.kind == "carpet" then
          if pi.kind == "carpet" then return false end
        elseif pi.kind ~= "carpet" then hit[#hit + 1] = p end
      end
    end
  end
  if #hit == 0 then return true end
  -- задетые вещи должны быть одной стопкой, а верхняя из них — подставкой под всю новую вещь
  local top = hit[#hit]
  if not R.canHold(R.byId[top.id], it) or not covers(top, R.byId[top.id], x, y, w, d) then return false end
  local chain, q, guard = {}, top, 0
  while q and guard < 20 do chain[q] = true; q, guard = R.hostOf(room, q), guard + 1 end
  for _, p in ipairs(hit) do if not chain[p] then return false end end
  return true, top
end

-- поставить вещь p (новую или уже стоящую) в (x, y): всё, что на ней, едет следом;
-- стопка переносится в конец room.placed, чтобы оказаться после новой подставки
function R.moveTo(room, p, x, y)
  local stack = R.stackOf(room, p)
  local inList = false
  for _, q in ipairs(room.placed) do if q == p then inList = true end end
  if not inList then stack = { p } end
  local dx, dy = x - (p.x or x), y - (p.y or y)
  for i = #room.placed, 1, -1 do
    for _, q in ipairs(stack) do if room.placed[i] == q then table.remove(room.placed, i); break end end
  end
  for _, q in ipairs(stack) do
    if q == p then q.x, q.y = x, y else q.x, q.y = q.x + dx, q.y + dy end
    room.placed[#room.placed + 1] = q
  end
end

-- старые сохранения: мелочь ставилась на стол независимо от порядка — переносим её в конец
function R.normalize(room)
  if room.stack then return room end
  local floor, small = {}, {}
  for _, p in ipairs(room.placed) do
    local it = R.byId[p.id]
    if it and it.kind == "small" then small[#small + 1] = p else floor[#floor + 1] = p end
  end
  for _, p in ipairs(small) do floor[#floor + 1] = p end
  room.placed = floor
  room.stack = 1
  return room
end

-- сколько разных вещей собрано
function R.collected(decor)
  local n = 0
  for id, c in pairs(decor or {}) do if R.byId[id] and not R.byId[id].retired and c > 0 then n = n + 1 end end
  return n
end
R.total = 0
for _, it in ipairs(R.items) do if not it.retired then R.total = R.total + 1 end end

-- компактная строка для сервера: "v1|size|floor|wall|light|own1,own2|id:x:y:rot:wall;...|трофеи|s"
-- (s — вещи идут в порядке «подставка раньше того, что на ней»)
-- wall: пусто — пол, 1 — левая стена, 2 — правая
function R.encode(room, trophies)
  local own = {}
  for k in pairs(room.own or {}) do own[#own + 1] = k end
  table.sort(own)
  local pl = {}
  for _, p in ipairs(room.placed) do
    local o = p.o or {}
    pl[#pl + 1] = table.concat({ p.id, p.x, p.y or 0, p.rot or 0, p.wall or "", o.l or "", o.d or "", (o.day or ""):gsub("%-", ""), o.f or "" }, ":")
  end
  local tr = {}
  for k, v in pairs(trophies or {}) do tr[#tr + 1] = k .. ":" .. v end
  table.sort(tr)
  return table.concat({ "v1", room.size or 1, room.floor or "oak", room.wall or "grey", room.light or 1,
    table.concat(own, ","), table.concat(pl, ";"), table.concat(tr, ","), "s" }, "|")
end

function R.decode(s)
  if type(s) ~= "string" then return nil end
  local f = {}
  for part in (s .. "|"):gmatch("(.-)|") do f[#f + 1] = part end
  if f[1] ~= "v1" then return nil end
  local room = { size = math.max(1, math.min(#R.SIZES, tonumber(f[2]) or 1)), floor = R.FLOOR_BY[f[3]] and f[3] or "oak",
    wall = R.WALL_BY[f[4]] and f[4] or "grey", light = math.max(1, math.min(#R.LIGHTS, tonumber(f[5]) or 1)), own = {}, placed = {} }
  for k in (f[6] or ""):gmatch("[%w_]+") do room.own[R.ALIAS[k] or k] = true end
  for e in (f[7] or ""):gmatch("[^;]+") do
    local id, x, y, rot, wall, rest = e:match("^([%w_]+):(%-?%d+):(%-?%d+):(%d):(%d?)(.*)$")
    if id and R.ALIAS[id] then id = R.ALIAS[id]; rot = tostring((tonumber(rot) % 2) + 2) end
    if id and R.byId[id] then
      local p = { id = id, x = tonumber(x), y = tonumber(y), rot = tonumber(rot), wall = tonumber(wall) }
      local l, d, day, fl = (rest or ""):match("^:([%w_]*):(%d*):(%d*):(%d*)$")
      if l and l ~= "" then
        p.o = { l = l, d = tonumber(d) or 1, f = tonumber(fl) }
        if #day == 8 then p.o.day = day:sub(1, 4) .. "-" .. day:sub(5, 6) .. "-" .. day:sub(7, 8) end
      end
      room.placed[#room.placed + 1] = p
    end
  end
  local tr = {}
  for k, v in (f[8] or ""):gmatch("([%w_]+):(%d)") do tr[k] = tonumber(v) end
  -- "s": порядок вещей уже задаёт, что на чём стоит; без него — старая раскладка
  if f[9] == "s" then room.stack = 1 else R.normalize(room) end
  return room, tr
end

-- происхождение вещи для расставленной копии: n-я добыча этой вещи
function R.originFor(room, drops, id, skip)
  local list = drops and drops[id]
  if not list or #list == 0 then return nil end
  local used = {}
  for _, p in ipairs(room.placed) do if p ~= skip and p.id == id and p.o then used[p.o] = true end end
  for _, o in ipairs(list) do if not used[o] then return o end end
  return list[1]
end

local MONTHS = { "января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря" }
-- строки «где выпала»: { "Новогодний · Заснеженный лес", "Король метелей · Героическая", "12 декабря 2026" }
function R.originText(o, Seasons, Enemies)
  if not o or not o.l then return nil end
  local L = Seasons.level(o.l)
  local S = Seasons.season(L.season)
  local out = { S.name .. " · " .. L.name }
  local diff = (Seasons.DIFFS[o.d or 1] or Seasons.DIFFS[1]).name
  if o.f then
    out[#out + 1] = "Этаж " .. o.f .. " · " .. diff
  else
    local bname
    for _, b in ipairs(Enemies.bosses) do if b.id == L.final then bname = b.name end end
    out[#out + 1] = (bname or "Финальный босс") .. " · " .. diff
  end
  if o.day then
    local y, m, d = o.day:match("^(%d+)%-(%d+)%-(%d+)$")
    if y then out[#out + 1] = tonumber(d) .. " " .. MONTHS[tonumber(m)] .. " " .. y end
  end
  return out
end

-- готовая комната для примеров и скриншотов
function R.demoRoom(seed)
  local x = seed or 1
  local function rng(n) x = (x * 48271 + 11) % 2147483647; return x % n + 1 end
  local room = R.newRoom()
  room.size = 2
  room.floor = R.FLOORS[rng(#R.FLOORS)].id
  room.wall = R.WALLS[rng(#R.WALLS)].id
  room.light = rng(3)
  local tries = 0
  while #room.placed < 16 and tries < 400 do
    tries = tries + 1
    local it = R.items[rng(#R.items)]
    while it.retired do it = R.items[rng(#R.items)] end
    local p = { id = it.id, x = rng(8) - 1, y = rng(8) - 1, rot = rng(R.rots(it)) - 1 }
    if it.kind == "wall" then p.wall = rng(2); p.y = p.wall end
    if R.canPlace(room, it, p.x, p.wall or p.y, p.rot) then
      if it.kind == "wall" then p.y = 0 end
      local lv = (it.src == "dungeon" or not it.src) and "tower" or it.src
      p.o = { l = lv, d = rng(3), day = "2026-12-" .. string.format("%02d", rng(12)) }
      room.placed[#room.placed + 1] = p
    end
  end
  return room
end

return R
