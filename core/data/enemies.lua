-- zone: front (прямо), fan (прямо + диагонали), passive (сам не нападает: бой — только если наступишь)
-- status: накладывается на v ходов при атаке/убийстве
-- leaves: что остаётся на месте врага, который ударил и ушёл (см. G.TRACES)
-- steal: удар мимо забирает золото (вдвое больше силы) вместо урона, если золото есть
-- burn: удар мимо сжигает столько маны; grow: пока виден, каждые 2 хода сила +1 (до +4)
-- reward = "maxhp": победа даёт +1 к макс. здоровью
local E = {}

E.list = {
  -- Склепы
  rat      = { name = "Упырёк",          zone = "front", leaves = "bones" },
  zombie   = { name = "Мертвяк",         zone = "front", leaves = "bones", bonus = 1 },
  skeleton = { name = "Скелет-страж",    zone = "passive", bonus = 2 },
  bat      = { name = "Чумной доктор",   zone = "fan", status = "blind", bonus = -1, leaves = "fog" },
  thief    = { name = "Гномка-воровка",  zone = "front", steal = true, leaves = "trap" },
  -- Грибные пещеры
  slime    = { name = "Гнойный слизень", zone = "front", status = "poison", leaves = "puddle" },
  spider   = { name = "Слизняк",         zone = "passive", status = "poison", bonus = 1 },
  shroom   = { name = "Тыквоголовый",         zone = "fan", leaves = "spores" },
  goblin   = { name = "Гоблин-налётчик", zone = "front", leaves = "trap" },
  lizard   = { name = "Ящер",            zone = "front", grow = true, bonus = -1, leaves = "rubble" },
  slugling = { name = "Слизнячок",       zone = "passive", status = "poison", bonus = -1 },
  -- Кузни
  spearman = { name = "Орк-копейщик",    zone = "fan", leaves = "rubble" },
  golem    = { name = "Орк-громила",     zone = "passive", bonus = 3 },
  imp      = { name = "Чёрт",            zone = "fan", leaves = "fire" },
  totem    = { name = "Шаман ярости",    zone = "passive", bonus = -1 },
  fiend    = { name = "Бесёнок",         zone = "fan", grow = true, bonus = -1, leaves = "fire" },
  -- Бездна
  witch    = { name = "Трясинник",       zone = "fan", status = "poison", bonus = 1, leaves = "puddle" },
  wraith   = { name = "Призрак",         zone = "fan", status = "blind", bonus = 1, leaves = "fog" },
  cultist  = { name = "Культист",        zone = "fan", status = "powerless", leaves = "seal" },
  faceless = { name = "Безликий",        zone = "passive", bonus = 3 },
  dark_elf = { name = "Тёмный эльф",     zone = "fan", burn = 2, leaves = "seal" },
  fallen   = { name = "Падший ангел",    zone = "passive", bonus = 2, reward = "maxhp" },
}

E.bosses = {
  -- trait: summon (призывает крыс), pierce (половина удара мимо брони), venom (яд при ударе),
  --        grow (+1 каждый ход, пока виден), melt (−1 брони каждый ход, пока виден)
  { id = "rat_king",   name = "Король упырей",      trait = "summon", desc = "Пока виден, призывает упырей" },
  { id = "colossus",   name = "Огр-исполин", trait = "pierce", desc = "Половина удара проходит сквозь броню" },
  { id = "brood",      name = "Болотный тролль",      trait = "venom",  desc = "Встреча с ним отравляет" },
  { id = "devourer",   name = "Пожиратель",       trait = "grow",   desc = "Пока виден, сила растёт каждый ход" },
  { id = "forgelord",  name = "Повелитель кузни", trait = "melt",   desc = "Пока виден, плавит броню героя" },
  { id = "abyss_lord", name = "Владыка Глубин",   trait = "grow",   desc = "Пока виден, сила растёт каждый ход", final = true },
}

-- Типы этажей: своё название, фон (bg — цвета свечения) и свои враги
E.biomes = {
  { name = "Склепы",         pool = { "rat", "zombie", "skeleton", "bat", "thief" }, bosses = { "rat_king", "devourer" },
    bg = { { 0.12, 0.14, 0.19 }, { 0.22, 0.24, 0.3 } } },
  { name = "Грибные пещеры", pool = { "slime", "spider", "shroom", "goblin", "lizard", "slugling" }, bosses = { "brood", "colossus" },
    bg = { { 0.09, 0.17, 0.11 }, { 0.2, 0.32, 0.14 } } },
  { name = "Кузни",          pool = { "spearman", "golem", "imp", "totem", "fiend" }, bosses = { "forgelord", "colossus" },
    bg = { { 0.24, 0.11, 0.06 }, { 0.45, 0.2, 0.07 } } },
  { name = "Бездна",         pool = { "witch", "wraith", "cultist", "faceless", "dark_elf", "fallen" }, bosses = { "devourer", "brood" },
    bg = { { 0.14, 0.07, 0.2 }, { 0.3, 0.13, 0.36 } } },
}
E.shrineBiome = { name = "Святилище", bg = { { 0.22, 0.18, 0.1 }, { 0.42, 0.34, 0.16 } } }

return E
