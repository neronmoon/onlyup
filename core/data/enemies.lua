-- zone: front (прямо), fan (прямо + диагонали), lunge (прямо, достаёт через ряд), passive (не бьёт)
-- status: накладывается на v ходов при атаке/убийстве
local E = {}

E.list = {
  rat      = { name = "Упырёк",  zone = "front" },
  skeleton = { name = "Скелет-страж", zone = "front", bonus = 1 },
  slime    = { name = "Гнойный слизень", zone = "front", status = "poison" },
  bat      = { name = "Чумной доктор",  zone = "fan", status = "blind", bonus = -1 },
  goblin   = { name = "Гоблин-налётчик", zone = "front" },
  spider   = { name = "Слизняк",      zone = "front", status = "poison" },
  cultist  = { name = "Культист",       zone = "fan", status = "powerless" },
  spearman = { name = "Орк-копейщик",       zone = "lunge" },
  totem    = { name = "Шаман ярости",   zone = "passive", bonus = -1 },
  golem    = { name = "Орк-громила",          zone = "front", bonus = 2 },
  imp      = { name = "Чёрт",   zone = "fan" },
  witch    = { name = "Трясинник", zone = "fan", status = "poison", bonus = 1 },
  wraith   = { name = "Призрак",        zone = "lunge", status = "blind", bonus = 1 },
}

E.bosses = {
  -- trait: summon (призывает крыс), pierce (половина удара мимо брони), venom (яд при ударе),
  --        grow (+1 каждый ход, пока виден), melt (−1 брони каждый ход, пока виден)
  { id = "rat_king",   name = "Король упырей",      trait = "summon", desc = "Пока виден, призывает упырей." },
  { id = "colossus",   name = "Огр-исполин", trait = "pierce", desc = "Половина удара проходит мимо брони." },
  { id = "brood",      name = "Болотный тролль",      trait = "venom",  desc = "Удар по ней отравляет." },
  { id = "devourer",   name = "Пожиратель",       trait = "grow",   desc = "Пока виден, растёт каждый ход." },
  { id = "forgelord",  name = "Повелитель кузни", trait = "melt",   desc = "Пока виден, плавит броню." },
  { id = "abyss_lord", name = "Владыка Глубин",   trait = "grow",   desc = "Пока виден, растёт каждый ход.", final = true },
}

-- Биомы: по 2 данжа на биом
E.biomes = {
  { name = "Склепы",          pool = { "rat", "skeleton", "slime", "bat", "goblin" } },
  { name = "Грибные пещеры",  pool = { "slime", "spider", "bat", "goblin", "totem", "spearman" } },
  { name = "Кузни",           pool = { "golem", "imp", "cultist", "spearman", "totem", "skeleton" } },
  { name = "Бездна",          pool = { "witch", "wraith", "imp", "cultist", "golem", "totem" } },
}

return E
