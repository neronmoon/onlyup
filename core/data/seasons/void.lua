-- Сезон «Есть только война» (id = "void"): Warhammer 40 000 — корабль-собор Экклезиархии, Марс и улей против Левиафана.
-- Дизайн: docs/seasons/void.md, канон имён и облик: docs/seasons/void-canon.md. Формат пака: docs/seasons/README.md.
-- Общие механики сезона (Порча, Сервочереп, Мицетические споры) — в season.hooks, свои карты — у каждой башни.

local VOID = { 0.7, 0.4, 0.9 }
local GOLD = { 0.86, 0.7, 0.36 }
local ACID = { 0.6, 0.85, 0.25 }
local CANDLE = { 1, 0.85, 0.45 }

local function taint(s) return s.hero.st.vd_taint or 0 end
local function servo(s) return s.hero.st.vd_servo or 0 end

-- снять Порчу/Сервочереп (статусы убывают сами; здесь — досрочно)
local function setStatus(s, G, name, v)
  local was = s.hero.st[name] or 0
  v = math.max(0, v)
  if v == was then return end
  s.hero.st[name] = v
  G.emit(s, { t = "status", status = name, n = v - was, total = v })
end

-- сильнейший видимый монстр (noBoss — без босса)
local function strongest(s, G, noBoss)
  local best
  G.forVisibleEnemies(s, function(card, r, c)
    if not best or card.v > best.v then best = { r = r, c = c, v = card.v } end
  end)
  if not noBoss then
    for r = 1, G.visibleRows(s) do
      local b = s.board[r][1]
      if b.kind == "boss" and b.v > 0 and (not best or b.v > best.v) then best = { r = r, c = 1, v = b.v, boss = true } end
    end
  end
  return best
end

-- свободная клетка в дальнем видимом ряду (для Термаганта и споры)
local BLOCK = { enemy = true, boss = true, none = true, shrine = true, merchant = true, vd_egg = true, item = true, path = true }
local function farCell(s, G)
  local top = G.visibleRows(s)
  if not G.beforeBoss(s, top) then return nil end
  local free = {}
  for c = 1, 3 do
    local cd = s.board[top][c]
    if cd and not BLOCK[cd.kind] then free[#free + 1] = c end
  end
  if #free == 0 then return nil end
  return top, G.RNG.pick(s.rng, free)
end

local function swarmlingV(s, G) return G.RNG.int(s.rng, 1, 3) + math.floor(s.level.depth * 1.5) - 1 end
local function spawnSwarmling(s, G)
  local r, c = farCell(s, G)
  if not r then return end
  G.setCard(s, r, c, { kind = "enemy", id = "vd_swarmling", v = swarmlingV(s, G), zone = "fan" })
  G.note(s, "Из споры вылез Термагант", { row = r, col = c, color = ACID, sound = "deny" })
end

-- Мицетические споры (vd_egg): какие видел ядро на поле; пропавшие не раздавленными — вылупляются впереди (не больше 2 за ход)
local function eggsTurn(s, G)
  s.flags.vdEggs = s.flags.vdEggs or {}
  local alive = {}
  for r = 1, #s.board do for c = 1, 3 do
    local cd = s.board[r][c]
    if cd.kind == "vd_egg" and cd.uid then alive[cd.uid] = true; s.flags.vdEggs[cd.uid] = true end
  end end
  local missed = 0
  for uid in pairs(s.flags.vdEggs) do
    if not alive[uid] then s.flags.vdEggs[uid] = nil; missed = missed + 1 end
  end
  for _ = 1, math.min(missed, 2) do spawnSwarmling(s, G) end
end

local function makeEgg(s)
  s.flags.vdEggN = (s.flags.vdEggN or 0) + 1
  local uid = "e" .. s.flags.vdEggN
  s.flags.vdEggs = s.flags.vdEggs or {}
  s.flags.vdEggs[uid] = true
  return { kind = "vd_egg", uid = uid }
end

local TAINT_HARM = 4   -- с этой Порчи атаки монстров сильнее на 1

local COMMON = {
  -- Порча: умение бьёт сильнейшего монстра ещё на половину Порчи
  onPowerUse = function(s, ctx, n, G)
    local k = math.floor(taint(s) / 2)
    if k > 0 and not s.over then
      local b = strongest(s, G)
      if b then
        G.hitEnemy(s, b.r, b.c, k, "vd_taint")
        G.note(s, "Порча: +" .. k, { row = b.r, col = b.boss and 2 or b.c, color = VOID })
      end
    end
  end,
  -- Порча 4+: удар монстра сильнее на 1 (Розариус отключает)
  beforeEnemyAttack = function(s, ctx, n, G)
    if taint(s) >= TAINT_HARM and G.mod(s, "vd_noTaintHarm") <= 0 and ctx.card and ctx.card.v > 0 then
      ctx.card.v = ctx.card.v + 1
      G.note(s, "Порча: +1", { row = ctx.row, col = ctx.col, color = VOID })
    end
  end,
  onTurnEnd = function(s, ctx, n, G)
    -- Сервочереп: бьёт сильнейшего видимого монстра (не босса)
    if servo(s) > 0 and not s.over then
      local b = strongest(s, G, true)
      if b then G.hitEnemy(s, b.r, b.c, 1 + G.mod(s, "vd_servoDmg"), "vd_servo") end
    end
    if not s.over then eggsTurn(s, G) end
  end,
  onLevelStart = function(s, ctx, n, G)
    s.flags.vdEggs = {}
    for r = 1, #s.board do for c = 1, 3 do
      local cd = s.board[r][c]
      if cd.kind == "vd_egg" and cd.uid then s.flags.vdEggs[cd.uid] = true end
    end end
  end,
}

-- оценка для бота: Порча 4+ опасна, споры впереди — будущие монстры
local function botEval(s, G)
  local v = 0
  if taint(s) >= TAINT_HARM and G.mod(s, "vd_noTaintHarm") <= 0 then v = v - 6 end
  return v
end

return {
  id = "void",
  season = {
    name = "Есть только война",
    about = "Во мраке далёкого будущего есть только война. Абаддон в соборе, Газгкулл на Марсе, Левиафан у стен улья. Император защищает!",
    levels = { "vd_cathedral", "vd_forge", "vd_spire" },
    shrine = { name = "Алтарь Бога-Императора", bg = { { 0.16, 0.1, 0.06 }, { 0.46, 0.3, 0.12 } } },
    sprite = "vd_card",
    bg = { { 0.07, 0.06, 0.1 }, { 0.3, 0.2, 0.14 } },
    fx = "ash",
    gifts = false,
    hooks = COMMON,
    botEval = botEval,
  },

  levels = {
    vd_cathedral = { name = "Корабль-собор Экклезиархии", short = "Собор", floors = 10, ease = true, diffs = true,
      biomes = { "vd_nave", "vd_ossuary", "vd_bilge", "vd_breach" }, final = "vd_fallen_master",
      about = "Абаддон идёт тринадцатым Чёрным крестовым. Разрывы варпа дают Порчу: умения бьют сильнее, но с 4 Порчи и монстры тоже. Святая вода очищает и даёт броню.",
      cards = { vd_candle = 3 } },
    vd_forge = { name = "Кузня-мир Марс", short = "Марс", floors = 10, ease = true, diffs = true,
      biomes = { "vd_foundry", "vd_scrapyard", "vd_archive", "vd_reactor" }, final = "vd_forge_lord",
      about = "На Марс пришёл ВААГХ! Подбери Сервочереп — несколько ходов он бьёт сильнейшего монстра. Электрожрецы его сбивают, металлолом скитариев чинит броню.",
      mods = { enemyPlus = 1 },
      cards = { vd_drone = 2 } },
    vd_spire = { name = "Улей против Левиафана", short = "Улей", floors = 10, ease = true, diffs = true,
      biomes = { "vd_underhive", "vd_chapel", "vd_nest", "vd_rooftop" }, final = "vd_swarm_mind",
      about = "Флот-улей «Левиафан» у стен. Мицетические споры: раздави — трофеи, обойдёшь — впереди вылезет Термагант. Биокислота разъедает броню.",
      cards = { vd_egg = 5 } },
  },

  biomes = {
    { id = "vd_nave", name = "Неф Экклезиархии", pool = { "vd_cultist", "vd_husk", "vd_skull_drone", "vd_martyr", "vd_bilegrub", "vd_plaguebearer", "vd_sorcerer" },
      bosses = { "vd_confessor", "vd_ahriman" }, bg = { { 0.12, 0.08, 0.06 }, { 0.4, 0.26, 0.12 } } },
    { id = "vd_ossuary", name = "Склеп святых", pool = { "vd_cultist", "vd_husk", "vd_martyr", "vd_void_imp", "vd_possessed", "vd_daemonette", "vd_sorcerer" },
      bosses = { "vd_kharn" }, bg = { { 0.1, 0.09, 0.08 }, { 0.32, 0.28, 0.22 } } },
    { id = "vd_bilge", name = "Трюм, полный чумы Нургла", pool = { "vd_bilegrub", "vd_husk", "vd_cultist", "vd_void_imp", "vd_plaguebearer" },
      bosses = { "vd_hold_horror" }, bg = { { 0.06, 0.1, 0.09 }, { 0.16, 0.3, 0.24 } } },
    { id = "vd_breach", name = "Прорыв варпа", pool = { "vd_void_imp", "vd_possessed", "vd_cultist", "vd_skull_drone", "vd_martyr", "vd_bilegrub", "vd_daemonette" },
      bosses = { "vd_bloodthirster", "vd_lord_of_change" }, bg = { { 0.1, 0.05, 0.16 }, { 0.36, 0.14, 0.48 } } },
    { id = "vd_foundry", name = "Мануфакторум", pool = { "vd_cog_guard", "vd_acolyte", "vd_husk", "vd_flashgit", "vd_grot", "vd_burna", "vd_infiltrator" },
      bosses = { "vd_big_mek", "vd_deff_dread" }, bg = { { 0.22, 0.09, 0.04 }, { 0.56, 0.26, 0.08 } } },
    { id = "vd_scrapyard", name = "Мастерская мекбоев", pool = { "vd_scrapper", "vd_grot", "vd_scrap_golem", "vd_cog_guard", "vd_jammer", "vd_burna", "vd_flashgit" },
      bosses = { "vd_warboss" }, bg = { { 0.14, 0.12, 0.06 }, { 0.4, 0.32, 0.14 } } },
    { id = "vd_archive", name = "Хранилище СШК", pool = { "vd_acolyte", "vd_jammer", "vd_cog_guard", "vd_husk", "vd_scrap_golem", "vd_infiltrator", "vd_flashgit" },
      bosses = { "vd_vashtorr" }, bg = { { 0.06, 0.12, 0.08 }, { 0.16, 0.36, 0.2 } } },
    { id = "vd_reactor", name = "Храм Бога-Машины", pool = { "vd_cog_guard", "vd_jammer", "vd_scrapper", "vd_acolyte", "vd_scrap_golem", "vd_grot", "vd_burna" },
      bosses = { "vd_walker", "vd_morkanaut" }, bg = { { 0.08, 0.12, 0.2 }, { 0.24, 0.44, 0.62 } } },
    { id = "vd_underhive", name = "Подулей", pool = { "vd_swarmling", "vd_martyr", "vd_brood_carrier", "vd_spore_mine", "vd_hormagaunt", "vd_biovore" },
      bosses = { "vd_lictor", "vd_mawloc" }, bg = { { 0.1, 0.08, 0.06 }, { 0.3, 0.24, 0.16 } } },
    { id = "vd_chapel", name = "Часовня Имперского культа", pool = { "vd_swarmling", "vd_martyr", "vd_chitin_wall", "vd_spore_mine", "vd_ripper", "vd_zoanthrope", "vd_hormagaunt" },
      bosses = { "vd_acid_titan" }, bg = { { 0.16, 0.08, 0.06 }, { 0.46, 0.22, 0.12 } } },
    { id = "vd_nest", name = "Гнездо генокрадов", pool = { "vd_swarmling", "vd_brood_carrier", "vd_chitin_wall", "vd_ripper", "vd_bilegrub", "vd_biovore", "vd_zoanthrope" },
      bosses = { "vd_patriarch" }, bg = { { 0.1, 0.05, 0.1 }, { 0.34, 0.14, 0.3 } } },
    { id = "vd_rooftop", name = "Шпиль под дождём спор", pool = { "vd_ripper", "vd_biovore", "vd_spore_mine", "vd_brood_carrier", "vd_chitin_wall", "vd_swarmling", "vd_hormagaunt" },
      bosses = { "vd_reaper", "vd_harpy" }, bg = { { 0.06, 0.1, 0.06 }, { 0.24, 0.38, 0.14 } } },
  },

  enemies = {
    vd_cultist = { name = "Культист Хаоса", zone = "fan", bonus = 0, leaves = "vd_rift" },
    vd_void_imp = { name = "Кровопускатель Кхорна", zone = "fan", bonus = 2, leaves = "vd_rift", grow = true, late = true },
    vd_bilegrub = { name = "Нурглинг", zone = "front", bonus = -1, leaves = "puddle", status = "poison" },
    vd_skull_drone = { name = "Розовый ужас Тзинча", zone = "fan", bonus = -1, leaves = "fog", status = "blind" },
    vd_cog_guard = { name = "Скитарий", zone = "front", bonus = 3, leaves = "vd_scrap" },
    vd_jammer = { name = "Электрожрец", zone = "fan", bonus = 0, leaves = "seal", status = "powerless",
      desc = "Удар молнией сбивает 3 хода Сервочерепа",
      onAttack = function(s, card, r, c, G)
        local v = servo(s)
        if v > 0 then setStatus(s, G, "vd_servo", v - 3); G.note(s, "Сервочереп сбит", { color = GOLD, sound = "deny" }) end
      end },
    vd_scrapper = { name = "Орк-бой", zone = "front", bonus = 2, leaves = "trap",
      desc = "Бой дороже на 1 за каждого\nдругого орка на поле (до +2)",
      onStep = function(s, card, col, G)
        local k = 0
        G.forVisibleEnemies(s, function(cd) if cd ~= card and cd.id == "vd_scrapper" then k = k + 1 end end)
        k = math.min(k, 2)
        if k > 0 then G.note(s, "ВААГХ! +" .. k, { row = 1, col = col, color = { 0.55, 0.8, 0.35 } }) end
        return card.v + k
      end },
    vd_swarmling = { name = "Термагант", zone = "fan", bonus = 0, leaves = "vd_acid" },
    vd_ripper = { name = "Генокрад", zone = "fan", bonus = 1, leaves = "vd_acid", grow = true, late = true },
    vd_husk = { name = "Сервитор", zone = "passive", bonus = 3 },
    vd_martyr = { name = "Флагеллант", zone = "passive", bonus = 2,
      desc = "Боль очищает: побеждённый\nснимает 2 Порчи и даёт +1 маны",
      onKilled = function(s, card, info, G)
        if taint(s) > 0 then setStatus(s, G, "vd_taint", taint(s) - 2) end
        G.addMana(s, 1, "vd_martyr")
      end },
    vd_possessed = { name = "Одержимый космодесантник", zone = "passive", bonus = 5, late = true,
      desc = "При Порче 4+ бой с ним дешевле на 2",
      onStep = function(s, card, col, G)
        if taint(s) >= 4 then
          G.note(s, "Порча: −2", { row = 1, col = col, color = VOID })
          return math.max(0, card.v - 2)
        end
        return card.v
      end },
    vd_acolyte = { name = "Техножрец", zone = "passive", bonus = 1,
      desc = "Побеждённый даёт Сервочереп +2,\nа без Сервочерепа — +1 маны",
      onKilled = function(s, card, info, G)
        if servo(s) > 0 then G.addStatus(s, "vd_servo", 2) else G.addMana(s, 1, "vd_acolyte") end
      end },
    vd_scrap_golem = { name = "Робот «Кастелян»", zone = "passive", bonus = 4, mirror = true, late = true,
      desc = "Защитный щит: урон от умений\nотражает в героя" },
    vd_grot = { name = "Гретчин", zone = "passive", bonus = 0,
      desc = "Побеждённый роняет 3 золота",
      onKilled = function(s, card, info, G) G.addGold(s, 3 * (1 + G.mod(s, "vd_grotDouble")), "vd_grot") end },
    vd_brood_carrier = { name = "Тервигон", zone = "passive", bonus = 2,
      desc = "Побеждённый выпускает\nМицетическую спору в дальнем ряду",
      onKilled = function(s, card, info, G)
        local r, c = farCell(s, G)
        if r then G.setCard(s, r, c, makeEgg(s)); G.note(s, "Спора!", { row = r, col = c, color = ACID }) end
      end },
    vd_spore_mine = { name = "Споровая мина", zone = "passive", bonus = 0,
      desc = "Если наступить — бой дороже на 2\nПавший от клинка или умения\nбьёт соседей на 2",
      onStep = function(s, card, col, G) return card.v + 2 end,
      onKilled = function(s, card, info, G)
        if info.by == "effect" then G.damageAdjacent(s, info.col, 2, "vd_spore", info.row) end
      end },
    vd_chitin_wall = { name = "Страж тирана", zone = "passive", bonus = 4 },
    -- Собор: демоны Хаоса и колдуны
    vd_daemonette = { name = "Демонетка Слаанеш", zone = "fan", bonus = 0, twice = true, leaves = "vd_rift", late = true,
      desc = "Бьёт клешнями дважды, каждый раз\nвполсилы (броня гасит оба удара)" },
    vd_plaguebearer = { name = "Чумоносец Нургла", zone = "passive", bonus = 2, status = "poison" },
    vd_sorcerer = { name = "Колдун Тысячи Сынов", zone = "front", bonus = 0, burn = 2 },
    -- Марс: орки и элита Механикус
    vd_burna = { name = "Бурна-бой", zone = "front", bonus = -1, leaves = "fire" },
    vd_flashgit = { name = "Флэш Гит", zone = "front", bonus = 1, steal = true, leaves = "trap" },
    vd_infiltrator = { name = "Сикарианский инфильтратор", zone = "fan", bonus = -1, status = "blind", late = true },
    -- Улей: тираниды
    vd_hormagaunt = { name = "Хормагаунт", zone = "front", bonus = 1, twice = true, leaves = "vd_acid",
      desc = "Бьёт когтями дважды, каждый раз\nвполсилы (броня гасит оба удара)" },
    vd_zoanthrope = { name = "Зоантроп", zone = "fan", bonus = 0, status = "powerless", leaves = "seal", late = true },
    vd_biovore = { name = "Биовор", zone = "passive", bonus = 2,
      desc = "Пока виден, раз в 3 хода\nстреляет Споровой миной\nв дальний ряд (до 2 раз)",
      onTurn = function(s, card, r, c, G)
        card.vdT = (card.vdT or 0) + 1
        if card.vdT % 3 ~= 0 or (card.vdShots or 0) >= 2 then return end
        local rr, cc = farCell(s, G)
        if not rr or rr == r then return end
        card.vdShots = (card.vdShots or 0) + 1
        G.setCard(s, rr, cc, { kind = "enemy", id = "vd_spore_mine", v = 1 + math.floor(s.level.depth / 2), zone = "passive" })
        G.note(s, "Биовор: споровая мина!", { row = rr, col = cc, color = ACID, sound = "deny" })
      end },
  },

  bosses = {
    { id = "vd_confessor", name = "Эреб, тёмный апостол", trait = "vd_heresy", desc = "Пока виден, каждый ход Порча +2" },
    { id = "vd_hold_horror", name = "Великий Нечистый", trait = "summon", minion = "vd_bilegrub", desc = "Пока виден, призывает нурглингов" },
    { id = "vd_walker", name = "Титан-отступник «Гончая»", trait = "pierce", desc = "Половина удара проходит сквозь броню" },
    { id = "vd_warboss", name = "Газгкулл Трака", trait = "summon", minion = "vd_scrapper", desc = "Пока виден, зовёт орков-боев на ВААГХ" },
    { id = "vd_acid_titan", name = "Тиран Улья", trait = "melt", desc = "Пока виден, кислота разъедает броню героя" },
    { id = "vd_reaper", name = "Старый Одноглазый", trait = "grow", desc = "Пока виден, раны зарастают: сила растёт каждый ход" },
    -- у каждой башни свои 6 нефинальных боссов (боссы не повторяются за забег)
    { id = "vd_ahriman", name = "Азек Ариман", trait = "melt", desc = "Пока виден, колдовской огонь\nотнимает броню героя" },
    { id = "vd_kharn", name = "Кхарн Предатель", trait = "venom", desc = "Атака по нему отравляет героя" },
    { id = "vd_bloodthirster", name = "Кровожад", trait = "pierce", desc = "Половина удара проходит сквозь броню" },
    { id = "vd_lord_of_change", name = "Владыка Перемен", trait = "vd_heresy", desc = "Пока виден, каждый ход Порча +2" },
    { id = "vd_big_mek", name = "Большой Мек", trait = "melt", desc = "Пока виден, разбирает броню героя\nна запчасти" },
    { id = "vd_deff_dread", name = "Дэфф-дред", trait = "grow", desc = "Пока виден, сила растёт каждый ход" },
    { id = "vd_vashtorr", name = "Вашторр Арканифекс", trait = "vd_heresy", desc = "Пока виден, каждый ход Порча +2" },
    { id = "vd_morkanaut", name = "Морканавт", trait = "pierce", desc = "Половина удара проходит сквозь броню" },
    { id = "vd_lictor", name = "Ликтор", trait = "pierce", bonus = -2, desc = "Половина удара проходит сквозь броню" },
    { id = "vd_mawloc", name = "Мавлок", trait = "venom", bonus = -2, desc = "Атака по нему отравляет героя" },
    { id = "vd_patriarch", name = "Патриарх генокрадов", trait = "summon", bonus = -2, minion = "vd_ripper", desc = "Пока виден, зовёт генокрадов" },
    { id = "vd_harpy", name = "Гарпия", trait = "venom", bonus = -2, desc = "Атака по ней отравляет героя" },
    { id = "vd_fallen_master", name = "Абаддон Разоритель", trait = "vd_temptation", final = true, bonus = 7,
      desc = "Пока виден, каждый ход Порча +1;\nпри Порче 4+ его сила растёт" },
    { id = "vd_forge_lord", name = "Архимагос Белисарий Коул", trait = "vd_drain", final = true, bonus = 4,
      desc = "Пока виден, каждый ход изымает 1 ману\nна опыты; без маны — сила +2" },
    { id = "vd_swarm_mind", name = "Норн-Королева", trait = "vd_brood", final = true, bonus = 4,
      desc = "Пока виден, сила растёт каждый ход;\nпревращает золото или ману на поле\nв Мицетическую спору" },
  },

  traits = {
    vd_heresy = { turn = function(s, boss, r, G) G.addStatus(s, "vd_taint", 2) end },
    vd_temptation = { turn = function(s, boss, r, G)
      G.addStatus(s, "vd_taint", 1)
      boss.base = boss.base or boss.v
      if taint(s) >= TAINT_HARM and boss.v < boss.base + 8 then
        boss.v = boss.v + 1
        G.emit(s, { t = "ebuff", row = r, col = 2, n = 1, boss = true })
        G.note(s, "Абаддон пьёт Порчу: +1", { row = r, col = 2, color = VOID })
      end
    end },
    vd_drain = { turn = function(s, boss, r, G)
      boss.base = boss.base or boss.v
      if s.hero.mana > 0 then
        G.loseMana(s, 1, "vd_drain")
      elseif boss.v < boss.base + 8 then
        boss.v = boss.v + 2
        G.emit(s, { t = "ebuff", row = r, col = 2, n = 2, boss = true })
      end
    end },
    vd_brood = { turn = function(s, boss, r, G)
      boss.base = boss.base or boss.v
      if boss.v < boss.base + 8 then
        boss.v = boss.v + 1
        G.emit(s, { t = "ebuff", row = r, col = 2, n = 1, boss = true })
      end
      local cells = {}
      for rr = 1, r - 1 do for c = 1, 3 do
        local k = s.board[rr][c].kind
        if k == "gold" or k == "mana" then cells[#cells + 1] = { rr, c } end
      end end
      if #cells > 0 then
        local x = G.RNG.pick(s.rng, cells)
        G.setCard(s, x[1], x[2], makeEgg(s))
        G.note(s, "Спора!", { row = x[1], col = x[2], color = ACID })
      end
    end },
  },

  traces = {
    vd_rift = { name = "Разрыв варпа", fx = "vd_taint", v = 4, desc = "Порча +4", harmful = true },
    vd_scrap = { name = "Металлолом", v = 1, harmful = false, desc = "+1 к броне\nС Сервочерепом —\nещё +1 ход его работы",
      apply = function(s, card, G)
        G.addArmor(s, 1 + G.mod(s, "vd_scrapArmor"), "vd_scrap")
        if servo(s) > 0 then G.addStatus(s, "vd_servo", 1) end
        local g = G.mod(s, "vd_scrapGold")
        if g > 0 then G.addGold(s, g, "vd_scrap") end
      end },
    vd_acid = { name = "Биокислота", v = 2, harmful = true, desc = "−2 к броне",
      apply = function(s, card, G)
        if G.mod(s, "vd_acidProof") > 0 then G.addTrophies(s, 1, "vd_acid"); return end
        local a = G.loseArmor(s, 2, "vd_acid")
        if a > 0 then G.note(s, "Биокислота: −" .. a .. " брони", { color = ACID }) end
      end },
  },

  cards = {
    vd_candle = { name = "Святая вода", cat = "find",
      desc = function(card) return "Снимает всю Порчу:\n+1 к броне за каждые 2 (до 4)\nБез Порчи — +1 маны" end,
      make = function(s, G) return { kind = "vd_candle" } end,
      apply = function(s, card, col, G)
        local t = taint(s)
        local bonus = G.mod(s, "vd_relicArmor")
        if t > 0 then
          setStatus(s, G, "vd_taint", 0)
          G.addArmor(s, math.min(4, math.ceil(t / 2)) + bonus, "vd_candle")
          G.note(s, "Ересь смыта", { color = CANDLE, sound = "chime" })
        else
          G.addMana(s, 1, "vd_candle")
          if bonus > 0 then G.addArmor(s, bonus, "vd_candle") end
        end
        local h = G.mod(s, "vd_candleHeal")
        if h > 0 then G.heal(s, h, "vd_candle") end
      end },
    vd_drone = { name = "Сервочереп", cat = "find",
      desc = function(card) return "Сервочереп +" .. (card.v or 4) .. "\nВ конце хода бьёт сильнейшего\nвидимого монстра на 1" end,
      make = function(s, G) return { kind = "vd_drone", v = 3 + math.floor(s.level.depth / 4) } end,
      apply = function(s, card, col, G)
        G.addStatus(s, "vd_servo", (card.v or 4) + G.mod(s, "vd_servoPlus"))
        G.note(s, "Сервочереп в строю", { color = GOLD, sound = "proc" })
      end },
    vd_egg = { name = "Мицетическая спора", cat = "hazard",
      desc = function(card) return "Раздави: +2 трофея\nОбойдёшь — впереди\nвылезет Термагант" end,
      make = function(s, G) return makeEgg(s) end,
      apply = function(s, card, col, G)
        if s.flags.vdEggs and card.uid then s.flags.vdEggs[card.uid] = nil end
        G.addTrophies(s, 2, "vd_egg")
        local f = G.mod(s, "vd_eggBurn")
        if f > 0 then G.damageVisibleEnemies(s, 2 * f, "vd_flamer") end
        G.note(s, "Ксенос не пройдёт", { color = ACID })
      end },
  },

  statuses = {
    vd_taint = { name = "Порча", good = false, color = { 0.62, 0.32, 0.78 }, bot = -0.5, shape = "star",
      desc = "Порча: умения бьют сильнейшего монстра\nещё на половину Порчи. С 4 Порчи\nатаки монстров сильнее на 1. Слабеет на 1 за шаг" },
    vd_servo = { name = "Сервочереп", good = true, color = { 0.86, 0.7, 0.36 }, bot = 1.5, shape = "ring",
      desc = "Сервочереп: в конце хода бьёт сильнейшего\nвидимого монстра на 1 (не босса).\nСлабеет на 1 за шаг" },
  },

  items = {
    -- набор «Император защищает»
    vd_vow_ribbon = { name = "Печать чистоты", rarity = "common", set = "vd_oath", icon = "vd_i_ribbon",
      desc = "+1 к броне в начале этажа\nСвятая вода даёт ещё +1 к броне",
      mods = { vd_relicArmor = 1 },
      hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, n, "vd_vow_ribbon") end } },
    vd_censer = { name = "Кадило Министорума", rarity = "common", set = "vd_oath", icon = "vd_i_censer",
      desc = "Порча слабеет на 1 быстрее\nПри получении Порчи +1 маны",
      hooks = {
        onStatusGained = function(s, ctx, n, G) if ctx.status == "vd_taint" then G.addMana(s, n, "vd_censer") end end,
        onTurnEnd = function(s, ctx, n, G) if taint(s) > 0 then s.hero.st.vd_taint = math.max(0, taint(s) - n) end end } },
    vd_saw_blade = { name = "Цепной меч", rarity = "common", set = "vd_oath", icon = "vd_i_sawblade",
      desc = "+2 к урону клинков\nКаждый клинок даёт 1 трофей",
      mods = { bladeBonus = 2 },
      hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "blade" then G.addTrophies(s, n, "vd_saw_blade") end end } },
    vd_servo_arm = { name = "Серворука", rarity = "rare", set = "vd_oath", icon = "vd_i_arm",
      desc = "Сервочереп бьёт на 1 сильнее\nСервочереп +2 в начале этажа",
      mods = { vd_servoDmg = 1 },
      hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "vd_servo", 2 * n) end } },
    vd_forbidden_scroll = { name = "Книга Магнуса", rarity = "rare", set = "vd_oath", icon = "vd_i_scroll",
      desc = "Порча +3 в начале этажа\nПосле умения под Порчей +1 маны",
      hooks = {
        onLevelStart = function(s, ctx, n, G) G.addStatus(s, "vd_taint", 3 * n) end,
        onPowerUse = function(s, ctx, n, G) if taint(s) > 0 then G.addMana(s, n, "vd_forbidden_scroll") end end } },
    vd_pauldron = { name = "Силовая броня", rarity = "rare", set = "vd_oath", icon = "vd_i_pauldron",
      desc = "+2 к макс. здоровью\nАтаки монстров силой 5+ слабее на 1",
      hooks = {
        onPickup = function(s, ctx, n, G) G.addMaxHp(s, 2) end,
        beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" and ctx.amount >= 5 then ctx.amount = ctx.amount - n end end } },
    vd_halo = { name = "Железный нимб", rarity = "epic", set = "vd_oath", icon = "vd_i_halo", unique = true,
      desc = "Раз за забег смертельный удар\nоставляет 1 здоровья и даёт 5 брони",
      hooks = { onDamageTaken = function(s, ctx, n, G)
        if s.hero.hp <= 0 and not s.flags.vdHalo then
          s.flags.vdHalo = true
          s.hero.hp = 1
          G.emit(s, { t = "heal", n = 0, src = "vd_halo" })
          G.addArmor(s, 5, "vd_halo")
          G.note(s, "Император защищает!", { color = CANDLE, sound = "chime" })
        end
      end } },
    vd_last_banner = { name = "Знамя Кадии", rarity = "legendary", set = "vd_oath", icon = "vd_i_banner", unique = true,
      desc = "Пока здоровья меньше половины:\nатаки монстров слабее на 2,\nкаждая победа восстанавливает\n2 здоровья",
      hooks = {
        beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" and s.hero.hp * 2 < s.hero.maxHp then ctx.amount = ctx.amount - 2 end end,
        onKill = function(s, ctx, n, G) if s.hero.hp * 2 < s.hero.maxHp then G.heal(s, 2, "vd_last_banner") end end } },
    -- предметы башен (только в своей башне; тоже набор «Император защищает» — тест ядра требует набор у каждого предмета)
    vd_black_psalm = { name = "Розариус", rarity = "rare", set = "vd_oath", unique = true, level = "vd_cathedral", icon = "vd_i_psalm",
      desc = "Порча не делает монстров сильнее", mods = { vd_noTaintHarm = 1 } },
    vd_vow_candle = { name = "Кропило", rarity = "common", set = "vd_oath", level = "vd_cathedral", icon = "vd_i_candle",
      desc = "Святая вода восстанавливает 3 здоровья", mods = { vd_candleHeal = 3 } },
    vd_cogitator = { name = "Когитатор", rarity = "rare", set = "vd_oath", unique = true, level = "vd_forge", icon = "vd_i_cogitator",
      desc = "Сервочерепа работают на 2 хода дольше\nМеталлолом даёт ещё 1 броню", mods = { vd_servoPlus = 2, vd_scrapArmor = 1 } },
    vd_scrap_magnet = { name = "Ухват надсмотрщика", rarity = "common", set = "vd_oath", level = "vd_forge", icon = "vd_i_magnet",
      desc = "Металлолом даёт +3 золота\nГретчин роняет вдвое больше", mods = { vd_scrapGold = 3, vd_grotDouble = 1 } },
    vd_flamer = { name = "Огнемёт", rarity = "rare", set = "vd_oath", level = "vd_spire", icon = "vd_i_flamer",
      desc = "Раздавленная спора\nнаносит 2 урона всем видимым монстрам", mods = { vd_eggBurn = 1 } },
    vd_acid_guard = { name = "Панцирный жилет гвардейца", rarity = "common", set = "vd_oath", level = "vd_spire", icon = "vd_i_acidguard",
      desc = "Биокислота не разъедает броню,\nа даёт 1 трофей\n+1 к броне в начале этажа", mods = { vd_acidProof = 1 },
      hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, n, "vd_acid_guard") end } },
  },

  sets = {
    vd_oath = { name = "Император защищает", bonuses = {
      { need = 2, desc = "+1 к броне от щитов\n+1 маны в начале этажа", mods = { shieldBonus = 1 },
        hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, 1, "set_vd_oath") end } },
      { need = 4, desc = "Победа над монстром силой 5+:\n+1 к броне и Сервочереп +1",
        hooks = { onKill = function(s, ctx, n, G)
          if ctx.card and (ctx.card.v or 0) >= 5 then G.addArmor(s, 1, "set_vd_oath"); G.addStatus(s, "vd_servo", 1) end
        end } },
    } },
  },

  -- выкрики (client/barks.lua): кличи и цитаты из канона; {shout} — крик, {wave} — волной, {whisper} — шёпот
  barks = {
    vd_cultist = {
      see = { "{rainbow}Хаос{/} неделим!", "{whisper}Тёмные боги видят тебя" },
      attack = { "{shout}СМЕРТЬ ЛОЖНОМУ ИМПЕРАТОРУ!", "Во славу {void}Тёмных богов!" },
      hurt = { "Мне обещали силу!", "{whisper}Боги, где вы?" } },
    vd_void_imp = {
      see = { "{box=blood}{shout}КРОВЬ КРОВАВОМУ БОГУ!", "{blood}Черепа Трону черепов!" },
      attack = { "{box=blood}{shout}КРОВЬ!", "{shake,blood}Черепа!" },
      hurt = { "{shout}ЕЩЁ!", "{shake,blood}Кровь! Кровь! Кровь!" } },
    vd_bilegrub = {
      see = { "{wave,toxic,font=hand}Хи-хи-хи!", "{wave,font=hand}Дедушка Нургл любит тебя" },
      attack = { "Подарочек {toxic}от дедушки!", "{wave}Хи-хи!" },
      hurt = { "{shake}Ай!", "{font=hand}Дедушке пожалуюсь!" } },
    vd_skull_drone = {
      see = { "{rainbow}Хи-ха-ха!", "{shape=scroll}{wave,magic}Всё идёт по плану" },
      attack = { "{shape=fire}{magic}Огонь варпа!", "{wave,rainbow}Ха-ха-ха-ха!" },
      hurt = { "{rainbow}Хи-хи!" } },
    vd_cog_guard = {
      shape = "robot", -- скитарий
      see = { "Цель обнаружена", "{whisper,green}0110 1001 0010" },
      attack = { "Омниссия направляет", "{shake,toxic}Радиевый залп!" },
      hurt = { "{red}Плоть слаба" } },
    vd_jammer = {
      shape = "robot",
      see = { "{shake,blue}Бззззт!", "Мотивная сила течёт" },
      attack = { "{shake,ice}Молния Омниссии!" },
      hurt = { "{shake}Ззт!" } },
    vd_scrapper = {
      see = { "{box=fire}{shout}ВААААГХ!", "{shout}ДАКА! ДАКА! ДАКА!" },
      attack = { "{shout}ВААГХ!", "{font=poster}Чоппой по башке!" },
      hurt = { "{font=poster}Ха! Щикотна!", "{shout}ЕЩЁ ДАВАЙ!" } },
    vd_swarmling = {
      see = { "{shake}Скрииии!", "{whisper}Сссс..." },
      attack = { "{shake}Скрр!" },
      hurt = { "{shake}Скрии!" } },
    vd_ripper = {
      see = { "{box=dark}{whisper}Шшшш...", "{box=dark}{shake}Щёлк-щёлк" },
      attack = { "{shake}Ххх!" },
      hurt = { "{shake}Шшшш!" } },
    vd_husk = {
      shape = "robot", -- сервитор
      see = { "Задача принята", "{whisper}Ожидаю команду" },
      attack = { "Протокол: удар", "Работа. Работа" },
      hurt = { "{whisper}Ошибка", "{shake}Ош-ш-шибка" } },
    vd_martyr = {
      see = { "{shout}БОЛЬ ОЧИЩАЕТ!", "{box=gold}{gold,font=old}Император защищает!" },
      attack = { "{shout}ПОКАЙСЯ!", "{shake}Покайся! Покайся!" },
      hurt = { "{shout}ЕЩЁ!", "{gold}Боль — моя молитва" } },
    vd_possessed = {
      see = { "{box=void}{whisper}Впусти нас...", "{shape=ghost}{shake}Нас много" },
      attack = { "{shout}ГРРАААХ!" },
      hurt = { "{whisper,void}Плоть — лишь сосуд", "{shake}Ха-ха-ха-ха!" } },
    vd_acolyte = {
      shape = "robot", -- техножрец
      see = { "Хвала Омниссии!", "Знание — сила. Храни его" },
      attack = { "{red}Плоть слаба!", "{whisper,green}01101111 01101101" },
      hurt = { "Дух машины гневается!" } },
    vd_scrap_golem = {
      shape = "robot",
      see = { "Протокол «Битва»", "{shake}БЗЗ. ЦЕЛЬ" },
      attack = { "{shake}Огонь", "{shout}ОГОНЬ. ОГОНЬ" },
      hurt = { "{shake}БЗЗ" } },
    vd_grot = {
      see = { "{wave,font=hand}Ничё не брал, босс!{/}", "{whisper}Тихо... тихо..." },
      attack = { "{wave}На, получай!", "{shake}И-и-и! Получай!" },
      hurt = { "{shake}Не бей, босс!", "{shout}БОСС! БОСС!" } },
    vd_brood_carrier = {
      see = { "{whisper}Хххх..." },
      attack = { "{shake}Скрааа!" },
      hurt = { "{shake}Скрии!" } },
    vd_spore_mine = {
      see = { "{whisper}Ссс...", "{shape=cloud}{toxic}Плыву..." },
      attack = { "{box=toxic}{shout}БУМ!" },
      hurt = { "{shape=cloud}Пшшш..." } },
    vd_chitin_wall = {
      see = { "{whisper}Хрррр..." },
      attack = { "{shake}ГРРХ!", "{shout}ГРРАХ!" },
      hurt = { "{shake}Ххрр!" } },
    vd_daemonette = {
      see = { "{wave,magic}Иди ко мне...", "{whisper}Слаанеш видит твою жажду" },
      attack = { "{wave}Щёлк-щёлк", "{magic}Боль — тоже наслаждение" },
      hurt = { "{wave,magic}Ещё!", "{whisper}Как сладко..." } },
    vd_plaguebearer = {
      see = { "{whisper,toxic}Семь тысяч семьсот семьдесят семь", "{font=old}Считаю... считаю..." },
      attack = { "{toxic}Ещё одна хворь в счёт", "{box=toxic}Прими дар Отца Нургла" },
      hurt = { "{whisper}Сбился со счёта", "{wave,toxic}Гниль вечна" } },
    vd_sorcerer = {
      see = { "{shape=scroll}{magic}Всё есть прах", "{font=old}Твоя судьба уже прочитана" },
      attack = { "{shape=fire}{ice}Огонь Тзинча!", "{magic}Всё идёт по плану" },
      hurt = { "{whisper}Прах...", "{font=old}Так было предсказано" } },
    vd_burna = {
      see = { "{box=fire}{shout}ЖГИ ИХ!", "{font=poster}Ща пагреем!" },
      attack = { "{shape=fire}{fire}ФЫЫЫРХ!", "{shout}ГАРИ!" },
      hurt = { "{font=poster}Бак не трожь!", "{shout}ХАРОШ!" } },
    vd_flashgit = {
      see = { "{font=poster}Глянь, какая {gold}пушка!", "{gold}Зубы есть?" },
      attack = { "{shout}ДАКА-ДАКА!", "{font=poster}Гони {gold}зубы{/}!" },
      hurt = { "{shout}ПУШКУ НЕ ЦАРАПАЙ!", "{font=poster}Ой! Краска!" } },
    vd_infiltrator = {
      shape = "robot",
      see = { "{whisper,green}Цель помечена", "{shake,blue}Шшш-ккк" },
      attack = { "{shake,ice}Статика!", "{whisper,green}1101 0010" },
      hurt = { "{shake}Помехи", "Сбой. Перезапуск" } },
    vd_hormagaunt = {
      see = { "{shake}Скрааа!", "{whisper}Ккк-ккк..." },
      attack = { "{shout}СКРИИИ!", "{shake}Хрясь!" },
      hurt = { "{shake}Кхх!" } },
    vd_zoanthrope = {
      see = { "{box=void}{whisper}Тень в варпе", "{shape=ghost}{whisper}Тишина..." },
      attack = { "{box=void}{whisper}Разум Улья видит тебя", "{shake,toxic}Ззззз!" },
      hurt = { "{whisper}Ххх..." } },
    vd_biovore = {
      see = { "{whisper}Буль...", "{shape=cloud}{toxic}Хлюп-хлюп" },
      attack = { "{box=toxic}{shout}ПФУМ!" },
      hurt = { "{shake}Хлюп!" } },
    -- боссы
    vd_ahriman = {
      intro = { "{shape=scroll}{magic}Я — Ариман. Я ищу знание", "{font=old}Твоя судьба записана" },
      attack = { "{shape=fire}{magic}Огонь Тзинча!", "{magic}Прах к праху" },
      hurt = { "{font=old}Неожиданно", "{whisper}Так не было предсказано" },
      win = { "{magic}Всё идёт по плану" } },
    vd_kharn = {
      intro = { "{box=blood}{shout}КРОВЬ КРОВАВОМУ БОГУ!", "{shout}ЧЕРЕПА ТРОНУ ЧЕРЕПОВ!" },
      attack = { "{box=blood}{shout}УБИВАТЬ!", "{shake,blood}Кровь!" },
      hurt = { "{shout}ЕЩЁ!", "{blood}Кхорну всё равно, чья кровь" },
      win = { "{box=blood}{shout}ЧЕРЕП ДЛЯ ТРОНА!" } },
    vd_bloodthirster = {
      intro = { "{box=blood}{shout}РРРАААХ!", "{blood,font=old}Кхорн жаждет" },
      attack = { "{shout}ТОПОРОМ!", "{box=blood}{shout}КРОВЬ!" },
      hurt = { "{shake,blood}ГРРАХ!", "{shout}СЛАБО!" },
      win = { "{box=blood}{shout}ЕЩЁ ЧЕРЕП!" } },
    vd_lord_of_change = {
      intro = { "{shape=scroll}{rainbow}Всё меняется", "{magic,font=old}Я видел твой конец" },
      attack = { "{wave,rainbow}Перемена!", "{magic}Пламя варпа" },
      hurt = { "{wave,magic}Предвидел", "{rainbow}Ха-ха-ха!" },
      win = { "{magic}Всё идёт по плану" } },
    vd_big_mek = {
      intro = { "{font=poster}Ща разберу на запчасти!", "{box=fire}{shout}ВААГХ!" },
      attack = { "{shout}ШОКОВА АТАКА!", "{font=poster}Отвёрткой!" },
      hurt = { "{font=poster}Ой! Щит барахлит", "{shout}ПАЧИНЮ!" },
      win = { "{font=poster}Хароши запчасти" } },
    vd_deff_dread = {
      intro = { "{shape=robot}{shout}ВАААГХ!", "{shake}Лязг. Лязг. Лязг" },
      attack = { "{shout}ДАКА-ДАКА!", "{shake}Клешнёй!" },
      hurt = { "{shake}Бдзынь!", "{shout}ХАРОШ!" },
      win = { "{shout}ВААГХ!" } },
    vd_vashtorr = {
      shape = "robot",
      intro = { "{box=void}{font=old}Я — Вашторр. Я кую богов", "{void}Твоя плоть — сырьё" },
      attack = { "{void}Переплавлю", "{box=fire}{shout}В ГОРН!" },
      hurt = { "{font=old}Занятно", "{void}Брак" },
      win = { "{void}Хороший материал" } },
    vd_morkanaut = {
      shape = "robot",
      intro = { "{box=fire}{shout}ВАААААГХ!", "{shake}Земля дрожит..." },
      attack = { "{shout}КЛЕШНЁЙ!", "{shout}ДАКА!" },
      hurt = { "{shake}Бдзынь!", "{shout}ЕЩЁ ДАВАЙ!" },
      win = { "{shout}ВААГХ!" } },
    vd_lictor = {
      intro = { "{box=dark}{whisper}...", "{whisper}Щёлк" },
      attack = { "{shake}Ххх!", "{box=dark}{whisper}Попался" },
      hurt = { "{shake}Шшш!" },
      win = { "{whisper}Рой идёт" } },
    vd_mawloc = {
      intro = { "{shake}Земля дрожит...", "{shout}СКРАААА!" },
      attack = { "{shout}ХРУМ!", "{shake}Скраа!" },
      hurt = { "{shake}Ххрр!" },
      win = { "{whisper}Биомасса собрана" } },
    vd_patriarch = {
      intro = { "{box=void}{whisper}Дети мои, ко мне", "{whisper}Стань одним из нас" },
      attack = { "{shake}Ххх!", "{box=void}{whisper}Поцелуй генокрада" },
      hurt = { "{whisper}Дети, защитите", "{shake}Шшш!" },
      win = { "{whisper}Ещё одно дитя" } },
    vd_harpy = {
      intro = { "{shout}СКРИИИИ!", "{shape=cloud}{whisper}Шорох крыльев..." },
      attack = { "{shout}СКРААА!", "{toxic}Споры вниз!" },
      hurt = { "{shake}Скрии!" },
      win = { "{shout}СКРИИИ!" } },
    vd_confessor = {
      intro = { "{font=old}Я — Эреб. Я несу {gold}Слово Лоргара", "{void,font=old}Твой Император — ложный бог" },
      attack = { "{wave,void}Боги Хаоса истинны", "{box=blood}Склонись перед {void}Хаосом" },
      hurt = { "{font=old}Ты не видишь истины", "{whisper}Слепец..." },
      win = { "Ещё одна душа {rainbow}для Хаоса" } },
    vd_hold_horror = {
      intro = { "{shape=love}{wave,toxic,font=hand}Дедушка Нургл тебя любит", "{box=toxic}{wave}Прими дары Нургла" },
      attack = { "{wave}Прими мой дар!", "{toxic}Гниль — это жизнь" },
      hurt = { "{wave}Ох-хо-хо!", "{wave,toxic}Хо-хо! Щекотно!" },
      win = { "{wave}Теперь ты в саду Нургла" } },
    vd_walker = {
      shape = "robot", -- титан
      intro = { "{box=fire}{shout}БВАААААМП!", "{shake}Земля дрожит..." },
      attack = { "{shout}БВААМП!", "{fire}Огонь турболазеров!" },
      hurt = { "Пустотные щиты держат", "{shake}Реактор нестабилен" },
      win = { "{shout}БВААААМП!" } },
    vd_warboss = {
      intro = { "{box=fire}{shout}ВААААААГХ!", "{font=poster}Я Газгкулл, пророк {green,font=poster}Горка и Морка!" },
      see = { "{shout}МОЧИ ИХ, ПАРНИ!" },
      attack = { "{shout}ВААГХ!", "{font=poster}Клешнёй по черепушке!" },
      hurt = { "{font=poster}Ха! Ещё давай!", "{shout}ХАРОШ! ЕЩЁ!" },
      win = { "{box=fire}{shout}ХАРОШАЯ ДРАКА! ВААГХ!" } },
    vd_acid_titan = {
      intro = { "{box=dark}{whisper}Разум Улья видит тебя", "{shake}Скрииииии!" },
      attack = { "{shake}Скрааа!", "{shout,toxic}СКРААААА!" },
      hurt = { "{shake}Ххрр!" },
      win = { "{whisper}Биомасса собрана" } },
    vd_reaper = {
      intro = { "{shout}РРРАААР!" },
      attack = { "{shout}РАААР!", "{shake}Хрррк!" },
      hurt = { "{shake}Ррр..." },
      win = { "{shout}РРРАААР!" } },
    vd_fallen_master = {
      intro = { "{font=old}Я — Абаддон. Долгая война продолжается", "{box=void}{font=old}Империум падёт" },
      see = { "{void}Склонись" },
      attack = { "{box=void}{shout}СМЕРТЬ ЛОЖНОМУ ИМПЕРАТОРУ!", "{font=old}Коготь Хоруса!" },
      hurt = { "{shake}Этого мало", "{font=old}Жалкая попытка" },
      win = { "{void}Следующей падёт Терра" } },
    vd_forge_lord = {
      intro = { "{wave}Любопытный образец", "Хвала Омниссии. Начнём опыт" },
      attack = { "{red}Плоть слаба", "Для науки" },
      hurt = { "{shape=robot}Повреждение 3%. Допустимо", "Запишу как данные" },
      win = { "{shape=robot}Образец получен" } },
    vd_swarm_mind = {
      intro = { "{box=void}{whisper}Мы — Рой", "{shake}Скрииии!" },
      see = { "{shape=ghost}{whisper}Голод..." },
      attack = { "{shake}Скрааа!", "{box=void}{whisper}Поглотить" },
      hurt = { "{shake}Ххрр!" },
      win = { "{shape=ghost}{whisper}Биомасса поглощена" } },
  },

  room = {
    -- Корабль-собор
    { id = "vd_candelabra", name = "Канделябр Экклезиархии", kind = "floor", w = 1, d = 1, rarity = "common", src = "vd_cathedral", on = false },
    { id = "vd_skull_candle", name = "Череп со свечой", kind = "small", w = 1, d = 1, rarity = "common", src = "vd_cathedral" },
    { id = "vd_rose_window", name = "Витраж с Императором", kind = "wall", w = 1, d = 1, rarity = "common", src = "vd_cathedral" },
    { id = "vd_lectern", name = "Аналой с «Лектио Дивинитатус»", kind = "floor", w = 1, d = 1, rarity = "common", src = "vd_cathedral" },
    { id = "vd_pew", name = "Скамья Экклезиархии", kind = "floor", w = 2, d = 1, rarity = "common", src = "vd_cathedral", surface = 14, on = false },
    { id = "vd_reliquary", name = "Реликварий с пальцем святого", kind = "small", w = 1, d = 1, rarity = "rare", src = "vd_cathedral" },
    { id = "vd_order_banner", name = "Знамя Ультрамаринов", kind = "wall", w = 1, d = 1, rarity = "rare", src = "vd_cathedral" },
    { id = "vd_vigil_throne", name = "Золотой Трон", kind = "floor", w = 2, d = 2, rarity = "gold", src = "vd_cathedral", on = false },
    -- Марс
    { id = "vd_wall_cog", name = "Шестерня Механикус", kind = "wall", w = 1, d = 1, rarity = "common", src = "vd_forge" },
    { id = "vd_drone_lamp", name = "Сервочереп-светильник", kind = "small", w = 1, d = 1, rarity = "common", src = "vd_forge" },
    { id = "vd_grate", name = "Палубная решётка Механикус", kind = "carpet", w = 2, d = 2, rarity = "common", src = "vd_forge" },
    { id = "vd_tool_rack", name = "Стойка техножреца", kind = "floor", w = 1, d = 1, rarity = "common", src = "vd_forge", on = false },
    { id = "vd_terminal", name = "Терминал когитатора", kind = "floor", w = 1, d = 1, rarity = "common", src = "vd_forge", on = false },
    { id = "vd_trophy_helm", name = "Шлем космодесантника", kind = "small", w = 1, d = 1, rarity = "rare", src = "vd_forge" },
    { id = "vd_scrap_bike", name = "Красный орочий байк", kind = "floor", w = 2, d = 1, rarity = "rare", src = "vd_forge", on = false },
    { id = "vd_armor_stand", name = "Терминаторская броня", kind = "floor", w = 1, d = 1, rarity = "gold", src = "vd_forge", on = false },
    -- Улей
    { id = "vd_chitin_skull", name = "Череп карнифекса", kind = "wall", w = 1, d = 1, rarity = "common", src = "vd_spire" },
    { id = "vd_specimen_jar", name = "Колба с генокрадом", kind = "small", w = 1, d = 1, rarity = "common", src = "vd_spire" },
    { id = "vd_sandbags", name = "Мешки с песком", kind = "floor", w = 2, d = 1, rarity = "common", src = "vd_spire", surface = 18, on = false },
    { id = "vd_ammo_crate", name = "Ящик лазганов", kind = "floor", w = 1, d = 1, rarity = "common", src = "vd_spire", surface = 16 },
    { id = "vd_hive_lamp", name = "Фонарь подулья", kind = "floor", w = 1, d = 1, rarity = "common", src = "vd_spire", on = false },
    { id = "vd_egg_cluster", name = "Окаменевшая спора", kind = "floor", w = 1, d = 1, rarity = "rare", src = "vd_spire" },
    { id = "vd_poster", name = "Плакат «Император защищает»", kind = "wall", w = 1, d = 1, rarity = "rare", src = "vd_spire" },
    { id = "vd_reaper_mount", name = "Чучело генокрада", kind = "floor", w = 2, d = 2, rarity = "gold", src = "vd_spire", on = false },
  },
}
