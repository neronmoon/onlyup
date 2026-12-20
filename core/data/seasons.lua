-- Сезоны → уровни (башни) → сложности. Сезон — тема: свои типы этажей, монстры, предметы.
-- Уровень — одна башня сезона. Сложность включает правила Восхождения разом.
local E = require("edition")
local S = {}

-- сложности: asc — сколько ступеней G.ASCENSION действует
S.DIFFS = {
  { id = 1, name = "Обычная", asc = 0 },
  { id = 2, name = "Героическая", asc = 4 },
  { id = 3, name = "Легендарная", asc = 8 },
}
function S.ascOf(diff) return (S.DIFFS[diff or 1] or S.DIFFS[1]).asc end
-- обратная совместимость: ступень Восхождения -> ближайшая сложность не выше её
function S.diffOfAsc(asc)
  asc = asc or 0
  local d = 1
  for i, x in ipairs(S.DIFFS) do if asc >= x.asc then d = i end end
  return d
end

-- уровни. floors = nil — без конца. biomes — типы этажей по порядку (id из enemies.lua),
-- на каждый тип приходится по 2 глубины; cycle — по кругу (бесконечная).
-- final — финальный босс; ease — обычная сложность мягче (G.EASE); diffs — есть сложности.
S.levels = {
  tower = { season = "dungeon", name = "Башня", short = "Башня", floors = 10, biomes = { "crypt", "caves", "forge", "abyss" }, final = "abyss_lord", ease = true, diffs = true,
    about = "10 этажей, на каждом в конце босс. Этажи 3, 6 и 9 — святилища. На 10-м — Владыка Глубин." },
  endless = { season = "dungeon", name = "Бесконечная башня", short = "Бесконечная", floors = nil, biomes = { "crypt", "caves", "forge", "abyss" }, cycle = true,
    about = "Этажи без конца и всё сильнее. Цель — подняться как можно выше." },
  -- Новогодний сезон: три башни, у каждой свои типы этажей, механика и финальный босс
  ny_forest = { season = "newyear", name = "Заснеженный лес", short = "Лес", floors = 10, biomes = { "ny_edge", "ny_thicket", "ny_drifts", "ny_lake" }, final = "ny_blizzard_king", ease = true, diffs = true,
    about = "Подарки на тропах — внутри добро, а иногда мимик. Иней на следах монстров: под Холодом зелья лечат вдвое слабее." },
  ny_caves = { season = "newyear", name = "Ледяные пещеры", short = "Пещеры", floors = 10, biomes = { "ny_grotto", "ny_icicles", "ny_mine", "ny_heart" }, final = "ny_ice_lord", ease = true, diffs = true,
    about = "Наледь: шаг на неё — и герой скользит ещё на ряд вперёд. Ледяные монстры замораживают." },
  ny_workshop = { season = "newyear", name = "Мастерская игрушек", short = "Мастерская", floors = 10, biomes = { "ny_wrap", "ny_toys", "ny_kitchen", "ny_sleigh" }, final = "ny_krampus", ease = true, diffs = true,
    about = "Заводные игрушки бьют дважды, но слабее: броня гасит каждый удар. В конце ждёт Крампус." },
}

S.list = {
  dungeon = { id = "dungeon", name = "Подземелье", levels = { "tower", "endless" },
    about = "Склепы, грибные пещеры, кузни и Бездна. Постоянный сезон." },
  newyear = { id = "newyear", name = "Новогодний", levels = { "ny_forest", "ny_caves", "ny_workshop" },
    about = "Три зимние башни: лес, пещеры и мастерская игрушек. Свои монстры, предметы набора «Зима» и вещи для Комнаты.",
    -- святилище сезона: ёлка вместо портала
    shrine = { name = "Ёлка", bg = { { 0.08, 0.18, 0.14 }, { 0.2, 0.42, 0.26 } } },
    snow = true, gifts = true, fx = "snow", sprite = "ak_tree", bg = { { 0.1, 0.16, 0.26 }, { 0.3, 0.42, 0.58 } } },
}
-- сезонные паки (core/data/seasons/<id>.lua)
for _, pack in ipairs(require("core.data.packs").list) do
  for id, L in pairs(pack.levels or {}) do
    assert(not S.levels[id], "уровень " .. id .. " уже есть"); L.season = pack.id; S.levels[id] = L
  end
  if pack.season then pack.season.id = pack.id; S.list[pack.id] = pack.season end
end
-- сезоны этой версии игры (edition.lua): остальные определения лежат, но в игре их нет
S.order = {}
S.inEdition = {}
local packIds = {}
for _, id in ipairs(require("core.data.packs").ids) do packIds[id] = true end
for _, id in ipairs(E.seasons) do
  -- сезонный пак может быть не загружен (CG_PACKS или файла ещё нет) — тогда его просто нет в игре
  if not (packIds[id] and not S.list[id]) then
    assert(S.list[id], "edition.lua: нет сезона " .. id)
    S.order[#S.order + 1] = id
    S.inEdition[id] = true
  end
end
-- открыты по умолчанию (сервер может прислать свой список)
S.defaultOpen = {}
for _, id in ipairs(S.order) do S.defaultOpen[id] = true end
-- открыт ли сезон: есть в этой версии и открыт по списку с сервера (open) или по умолчанию
function S.isOpen(id, open) return S.inEdition[id] == true and ((open or S.defaultOpen)[id]) == true end

function S.level(id) return S.levels[id or "tower"] or S.levels.tower end
function S.seasonOf(levelId) return S.level(levelId).season end
function S.season(id) return S.list[id or "dungeon"] or S.list.dungeon end

-- старое поле s.mode ("tower" | "endless") -> id уровня
function S.levelOfMode(mode) return (mode == "endless") and "endless" or "tower" end

return S
