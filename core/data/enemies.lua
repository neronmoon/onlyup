-- zone: front (прямо), fan (прямо + диагонали), passive (сам не нападает: бой — только если наступишь)
-- status: накладывается на v ходов при атаке/убийстве
-- leaves: что остаётся на месте врага, который ударил и ушёл (см. G.TRACES)
-- steal: атака монстра забирает золото (вдвое больше силы) вместо урона, если золото есть
-- burn: атака монстра сжигает столько маны; grow: пока виден, каждые 2 хода сила +1 (до +4)
-- reward = "maxhp": победа даёт +1 к макс. здоровью
-- late: появляется только со второго этажа своего типа (механики вводятся по одной)
-- mirror: зеркальный — урон от умений героя получает, но столько же отражает в героя (броня гасит)
local E = {}

E.list = {
  -- Склепы
  rat      = { name = "Упырёк",          zone = "front", leaves = "bones" },
  zombie   = { name = "Мертвяк",         zone = "front", leaves = "bones", bonus = 1 },
  skeleton = { name = "Скелет-страж",    zone = "passive", bonus = 2 },
  bat      = { name = "Чумной доктор",   zone = "fan", status = "blind", bonus = -1, leaves = "fog" },
  thief    = { name = "Гном-карманник", zone = "front", steal = true, late = true, leaves = "trap" },
  -- Грибные пещеры
  slime    = { name = "Гнойный слизень", zone = "front", status = "poison", bonus = -1, leaves = "puddle" },
  spider   = { name = "Слизняк",         zone = "passive", status = "poison", bonus = 1 },
  shroom   = { name = "Тыквоголовый",         zone = "fan", leaves = "spores" },
  goblin   = { name = "Гоблин-налётчик", zone = "front", leaves = "trap" },
  lizard   = { name = "Ящер",            zone = "front", grow = true, late = true, bonus = -1, leaves = "rubble" },
  slugling = { name = "Слизнячок",       zone = "passive", status = "poison", bonus = -1 },
  crystal_slime = { name = "Хрустальный слизень", zone = "front", mirror = true, late = true, bonus = -1, leaves = "rubble" },
  -- Кузни
  spearman = { name = "Орк-копейщик",    zone = "front", bonus = 1, leaves = "rubble" },
  golem    = { name = "Орк-громила",     zone = "passive", bonus = 3 },
  imp      = { name = "Чёрт",            zone = "fan", bonus = -1, leaves = "fire" },
  totem    = { name = "Шаман ярости",    zone = "passive", late = true, bonus = -1 },
  fiend    = { name = "Бесёнок",         zone = "fan", grow = true, late = true, bonus = -1, leaves = "fire" },
  mirror_golem = { name = "Зеркальный голем", zone = "passive", mirror = true, bonus = 2 },
  -- Бездна
  witch    = { name = "Трясинник",       zone = "fan", status = "poison", bonus = 1, leaves = "puddle" },
  wraith   = { name = "Призрак",         zone = "fan", status = "blind", bonus = 1, leaves = "fog" },
  cultist  = { name = "Культист",        zone = "fan", status = "powerless", leaves = "seal" },
  faceless = { name = "Безликий",        zone = "passive", bonus = 3 },
  dark_elf = { name = "Тёмный эльф",     zone = "fan", late = true, burn = 2, leaves = "seal" },
  fallen   = { name = "Падший ангел",    zone = "passive", bonus = 2, reward = "maxhp" },
  mirror_shade = { name = "Зеркальник",    zone = "fan", mirror = true, late = true, leaves = "seal" },

  -- ===== Новогодний сезон (общий пул; season — только в своих башнях) =====
  -- twice: заводная игрушка — бьёт дважды, каждый раз вполсилы (броня гасит оба удара)
  ny_snowkid   = { name = "Снеговик с метлой",  zone = "front", status = "chill", leaves = "frost" },
  ny_snowball  = { name = "Снеговичок",         zone = "passive", bonus = 1 },
  ny_elf       = { name = "Эльф-берсерк",       zone = "front", bonus = 1, leaves = "trap" },
  ny_mimic     = { name = "Подарок-мимик",      zone = "passive", bonus = 2 },
  ny_popsicle  = { name = "Ледяной чародей",    zone = "fan", status = "chill", late = true, leaves = "frost" },
  ny_ginger    = { name = "Пряничный человечек", zone = "front", twice = true },
  ny_slime     = { name = "Слизень в колпаке",  zone = "front", status = "poison", leaves = "puddle" },
  ny_krampling = { name = "Чертёнок Крампуса",  zone = "fan", burn = 2, late = true, leaves = "seal" },
  ny_ice_zombie= { name = "Ледяной мертвяк",    zone = "front", bonus = 1, leaves = "ice" },
  ny_frost_rat = { name = "Снежный упырёк",     zone = "front", leaves = "ice" },
  ny_ice_skel  = { name = "Обледенелый скелет", zone = "passive", bonus = 2 },
  ny_frost_imp = { name = "Снежный бес",        zone = "fan", grow = true, late = true, bonus = -1, leaves = "ice" },
  ny_shaman    = { name = "Шаман метели",       zone = "fan", status = "chill", bonus = 1, leaves = "frost" },
  ny_soldier   = { name = "Заводной солдатик",  zone = "front", twice = true, bonus = 1, leaves = "rubble" },
  ny_bear      = { name = "Заводной медведь",   zone = "frontleft", twice = true, late = true },
  ny_golem     = { name = "Ледяной голем",      zone = "passive", bonus = 3 },
  ny_crystal   = { name = "Хрустальный снеговик", zone = "passive", mirror = true, late = true, bonus = 1 },
}

E.bosses = {
  -- trait: summon (призывает крыс), pierce (половина урона сквозь броню), venom (яд при атаке героя),
  --        grow (+1 каждый ход, пока виден), melt (−1 брони каждый ход, пока виден)
  { id = "rat_king",   name = "Король упырей",      trait = "summon", desc = "Пока виден, призывает упырей" },
  { id = "colossus",   name = "Огр-исполин", trait = "pierce", desc = "Половина удара проходит сквозь броню" },
  { id = "brood",      name = "Болотный тролль",      trait = "venom",  desc = "Атака по нему отравляет героя" },
  { id = "devourer",   name = "Пожиратель",       trait = "grow",   desc = "Пока виден, сила растёт каждый ход" },
  { id = "forgelord",  name = "Повелитель кузни", trait = "melt",   desc = "Пока виден, плавит броню героя" },
  { id = "lich",       name = "Лич",              trait = "chill",  desc = "Могильный холод: атака по нему даёт Холод" },
  { id = "abyss_lord", name = "Владыка Глубин",   trait = "grow",   desc = "Пока виден, сила растёт каждый ход", final = true },
  -- Новогодний сезон. chill — атака по нему даёт Холод; minion — кого призывает (summon)
  { id = "ny_yeti",       name = "Йети",              trait = "pierce", desc = "Половина удара проходит сквозь броню" },
  { id = "ny_leshy",      name = "Зимний леший",      trait = "summon", minion = "ny_frost_rat", desc = "Пока виден, призывает снежных упырьков" },
  { id = "ny_frost_troll",name = "Морозный тролль",   trait = "chill",  desc = "Атака по нему даёт Холод" },
  { id = "ny_ice_giant",  name = "Ледяной исполин",   trait = "melt",   desc = "Пока виден, отнимает броню героя" },
  { id = "ny_nutcracker", name = "Щелкунчик",         trait = "pierce", desc = "Половина удара проходит сквозь броню" },
  { id = "ny_ginger_giant", name = "Пряничный великан", trait = "summon", minion = "ny_ginger", desc = "Пока виден, призывает пряничных человечков" },
  -- у каждой башни свои 6 нефинальных боссов (боссы не повторяются за забег)
  { id = "ny_wolf",       name = "Вожак волков",      trait = "grow",   desc = "Пока виден, стая собирается: сила растёт каждый ход" },
  { id = "ny_baba_yaga",  name = "Баба-Яга",          trait = "venom",  desc = "Атака по ней отравляет героя" },
  { id = "ny_vodyanoy",   name = "Водяной",           trait = "chill",  desc = "Атака по нему даёт Холод" },
  { id = "ny_kikimora",   name = "Кикимора",          trait = "melt",   desc = "Пока видна, отнимает броню героя" },
  { id = "ny_ice_spider", name = "Ледяной паук",      trait = "venom",  desc = "Атака по нему отравляет героя" },
  { id = "ny_ice_worm",   name = "Ледяной червь",     trait = "pierce", desc = "Половина удара проходит сквозь броню" },
  { id = "ny_snow_queen", name = "Снежная королева",  trait = "grow",   desc = "Пока видна, сила растёт каждый ход" },
  { id = "ny_ice_wyrm",   name = "Ледяной змей",      trait = "chill",  desc = "Атака по нему даёт Холод" },
  { id = "ny_mouse_king", name = "Мышиный король",    trait = "venom",  desc = "Атака по нему отравляет героя" },
  { id = "ny_jack_box",   name = "Чёрт из табакерки", trait = "grow",   desc = "Пока виден, пружина сжимается: сила растёт каждый ход" },
  { id = "ny_yule_cat",   name = "Йольский кот",      trait = "melt",   desc = "Пока виден, когтями рвёт броню героя" },
  { id = "ny_perchta",    name = "Перхта",            trait = "chill",  desc = "Атака по ней даёт Холод" },
  { id = "ny_blizzard_king", name = "Король метели",  trait = "grow",   desc = "Пока виден, сила растёт каждый ход", final = true },
  { id = "ny_ice_lord",   name = "Владыка льда",      trait = "melt",   desc = "Пока виден, отнимает броню героя", final = true, bonus = 2 },
  { id = "ny_krampus",    name = "Крампус",           trait = "grow",   desc = "Пока виден, сила растёт каждый ход", final = true, bonus = 3 },
}

-- Типы этажей: своё название, фон (bg — цвета свечения) и свои враги
E.biomes = {
  { id = "crypt", name = "Склепы",         pool = { "rat", "zombie", "skeleton", "bat", "thief" }, bosses = { "rat_king", "lich" },
    bg = { { 0.12, 0.14, 0.19 }, { 0.22, 0.24, 0.3 } } },
  { id = "caves", name = "Грибные пещеры", pool = { "slime", "spider", "shroom", "goblin", "lizard", "slugling", "crystal_slime" }, bosses = { "colossus" },
    bg = { { 0.09, 0.17, 0.11 }, { 0.2, 0.32, 0.14 } } },
  { id = "forge", name = "Кузни",          pool = { "spearman", "golem", "imp", "totem", "fiend", "mirror_golem" }, bosses = { "forgelord" },
    bg = { { 0.24, 0.11, 0.06 }, { 0.45, 0.2, 0.07 } } },
  { id = "abyss", name = "Бездна",         pool = { "witch", "wraith", "cultist", "faceless", "dark_elf", "fallen", "mirror_shade" }, bosses = { "devourer", "brood" },
    bg = { { 0.14, 0.07, 0.2 }, { 0.3, 0.13, 0.36 } } },
}
-- Новогодний сезон: по 4 типа этажа на башню
local NYB = {
  { id = "ny_edge",    name = "Опушка",            pool = { "ny_snowkid", "ny_snowball", "ny_frost_rat", "ny_elf", "ny_popsicle" }, bosses = { "ny_leshy", "ny_wolf" },
    bg = { { 0.12, 0.17, 0.24 }, { 0.32, 0.42, 0.55 } } },
  { id = "ny_thicket", name = "Еловая чаща",       pool = { "ny_elf", "ny_snowkid", "ny_slime", "ny_mimic", "ny_shaman" }, bosses = { "ny_baba_yaga" },
    bg = { { 0.07, 0.15, 0.12 }, { 0.16, 0.34, 0.26 } } },
  { id = "ny_drifts",  name = "Сугробы",           pool = { "ny_snowball", "ny_ice_skel", "ny_popsicle", "ny_elf", "ny_krampling" }, bosses = { "ny_yeti" },
    bg = { { 0.16, 0.19, 0.26 }, { 0.42, 0.48, 0.6 } } },
  { id = "ny_lake",    name = "Ледяное озеро",     pool = { "ny_ice_zombie", "ny_shaman", "ny_frost_imp", "ny_mimic", "ny_snowkid" }, bosses = { "ny_vodyanoy", "ny_kikimora" },
    bg = { { 0.09, 0.15, 0.27 }, { 0.22, 0.4, 0.6 } } },
  { id = "ny_grotto",  name = "Ледяной грот",      pool = { "ny_ice_zombie", "ny_frost_rat", "ny_ice_skel", "ny_slime", "ny_popsicle" }, bosses = { "ny_frost_troll", "ny_ice_spider" },
    bg = { { 0.08, 0.16, 0.24 }, { 0.2, 0.42, 0.55 } } },
  { id = "ny_icicles", name = "Зал сосулек",       pool = { "ny_frost_imp", "ny_ice_zombie", "ny_golem", "ny_shaman", "ny_frost_rat", "ny_crystal" }, bosses = { "ny_ice_giant" },
    bg = { { 0.1, 0.18, 0.3 }, { 0.3, 0.5, 0.7 } } },
  { id = "ny_mine",    name = "Промёрзшая шахта",  pool = { "ny_golem", "ny_ice_skel", "ny_popsicle", "ny_ice_zombie", "ny_elf" }, bosses = { "ny_ice_worm" },
    bg = { { 0.12, 0.13, 0.2 }, { 0.3, 0.34, 0.48 } } },
  { id = "ny_heart",   name = "Сердце льда",       pool = { "ny_popsicle", "ny_frost_imp", "ny_golem", "ny_shaman", "ny_crystal" }, bosses = { "ny_snow_queen", "ny_ice_wyrm" },
    bg = { { 0.06, 0.14, 0.3 }, { 0.16, 0.36, 0.7 } } },
  { id = "ny_wrap",    name = "Упаковочная",       pool = { "ny_mimic", "ny_ginger", "ny_elf", "ny_slime", "ny_soldier" }, bosses = { "ny_mouse_king", "ny_jack_box" },
    bg = { { 0.24, 0.08, 0.1 }, { 0.5, 0.18, 0.18 } } },
  { id = "ny_toys",    name = "Цех игрушек",       pool = { "ny_soldier", "ny_bear", "ny_ginger", "ny_elf", "ny_mimic" }, bosses = { "ny_nutcracker" },
    bg = { { 0.2, 0.14, 0.08 }, { 0.48, 0.32, 0.14 } } },
  { id = "ny_kitchen", name = "Пряничная кухня",   pool = { "ny_ginger", "ny_slime", "ny_bear", "ny_krampling", "ny_snowball" }, bosses = { "ny_ginger_giant" },
    bg = { { 0.22, 0.12, 0.06 }, { 0.5, 0.3, 0.12 } } },
  { id = "ny_sleigh",  name = "Двор саней",        pool = { "ny_krampling", "ny_soldier", "ny_bear", "ny_frost_imp", "ny_elf" }, bosses = { "ny_yule_cat", "ny_perchta" },
    bg = { { 0.14, 0.08, 0.16 }, { 0.36, 0.2, 0.36 } } },
}
for _, b in ipairs(NYB) do b.season = "newyear"; E.biomes[#E.biomes + 1] = b end

-- сезонные паки (core/data/seasons/<id>.lua): монстры, боссы и типы этажей
for _, pack in ipairs(require("core.data.packs").list) do
  for id, e in pairs(pack.enemies or {}) do
    assert(not E.list[id], "монстр " .. id .. " уже есть"); e.season = pack.id; E.list[id] = e
  end
  for _, b in ipairs(pack.bosses or {}) do b.season = pack.id; E.bosses[#E.bosses + 1] = b end
  for _, b in ipairs(pack.biomes or {}) do b.season = pack.id; E.biomes[#E.biomes + 1] = b end
end

-- мемные имена для версии для друзей (core/data/friends_names.lua)
do
  local FN = require("core.data.friends_names")
  FN.apply("enemies", E.list)
  local bb = {}
  for _, b in ipairs(E.bosses) do bb[b.id] = b end
  FN.apply("bosses", bb)
end

-- выкрики (client/barks.lua): базовые — core/data/barks.lua, у паков — pack.barks
E.barks = {}
for id, b in pairs(require("core.data.barks")) do E.barks[id] = b end
for _, pack in ipairs(require("core.data.packs").list) do
  for id, b in pairs(pack.barks or {}) do E.barks[id] = b end
end

E.biomeIdx = {}
for i, b in ipairs(E.biomes) do E.biomeIdx[b.id] = i end
E.shrineBiome = { name = "Святилище", bg = { { 0.22, 0.18, 0.1 }, { 0.42, 0.34, 0.16 } } }

return E
