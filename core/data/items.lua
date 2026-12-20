-- Предметы: пассивки. hooks вызываются ядром, mods суммируются по количеству копий.
-- hook(s, ctx, n, G) где n — число копий, G — модуль game (помощники).
-- Редкость как в ММО: common — зелёный, rare — синий, epic — фиолетовый, legendary — оранжевый.
-- set — набор: разные предметы одного набора дают бонусы на 2 и 4 предметах (I.sets).
-- icon — спрайт из паков (0x72 DungeonTileset II, pbarry Skill Icons sk_r_c).
local I = {}

local function dmgAll(s, G, amount, src) G.damageVisibleEnemies(s, amount, src or "item") end
local function strongest(s, G)
  local best
  G.forVisibleEnemies(s, function(card, r, c) if not best or card.v > best.v then best = { r = r, c = c, v = card.v } end end)
  return best
end

I.list = {
  -- ===================== Зелёные (common) =====================
  apple = { name = "Яблоко", rarity = "common", set = "blood", icon = "it_12_6", desc = "Восстанавливает 4 здоровья в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.heal(s, 4 * n, "apple") end } },
  bread = { name = "Чёрствый хлеб", rarity = "common", set = "blood", icon = "it_6_1", desc = "Восстанавливает 1 здоровья каждые 10 ходов",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.turn % 10 == 9 then G.heal(s, n, "bread") end end } },
  rivets = { name = "Заклёпки", rarity = "common", set = "guard", icon = "it_11_5", desc = "+2 к броне от щитов",
    mods = { shieldBonus = 2 } },
  iron_ring = { name = "Железное кольцо", rarity = "common", set = "guard", icon = "it_0_0", desc = "+1 к броне в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, n, "iron_ring") end } },
  soft_boots = { name = "Мягкие сапоги", rarity = "common", set = "shadow", icon = "it_10_5", desc = "Скрытность на 1 ход в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "stealth", n) end } },
  candle = { name = "Огарок", rarity = "common", set = "arcane", icon = "it_4_12", desc = "+1 маны от зелий маны",
    mods = { manaBonus = 1 } },
  mana_shard = { name = "Осколок маны", rarity = "common", set = "arcane", icon = "it_3_1", desc = "+1 маны в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, n, "mana_shard") end } },
  whetstone = { name = "Точильный камень", rarity = "common", set = "blades", icon = "it_6_0", desc = "+3 к урону клинков",
    mods = { bladeBonus = 3 } },
  throwing_knife = { name = "Метательный нож", rarity = "common", set = "blades", icon = "it_8_11", desc = "В начале этажа наносит 2 урона всем видимым монстрам",
    hooks = { onLevelStart = function(s, ctx, n, G) dmgAll(s, G, 2 * n) end } },
  -- статусы врагов превращаются в пользу: предмет не только защищает, но и кормит сборку
  antidote_root = { name = "Корень-противоядие", rarity = "common", set = "blood", icon = "it_12_2", desc = "Яд проходит на 1 быстрее\nПри отравлении +1 к здоровью",
    mods = { poisonDecay = 1 },
    hooks = { onStatusGained = function(s, ctx, n, G) if ctx.status == "poison" then G.heal(s, n, "antidote_root") end end } },
  salt = { name = "Соль", rarity = "common", set = "venom", icon = "it_13_0", desc = "При отравлении +2 к броне",
    hooks = { onStatusGained = function(s, ctx, n, G) if ctx.status == "poison" then G.addArmor(s, 2 * n, "salt") end end } },
  torch = { name = "Факел", rarity = "common", set = "guard", icon = "it_7_12", desc = "Слепота проходит на 2 быстрее\nПри Слепоте +3 к броне\n+1 к броне в начале этажа",
    mods = { blindDecay = 2 },
    hooks = {
      onLevelStart = function(s, ctx, n, G) G.addArmor(s, n, "torch") end,
      onStatusGained = function(s, ctx, n, G) if ctx.status == "blind" then G.addArmor(s, 3 * n, "torch") end end } },
  wax_seal = { name = "Восковая печать", rarity = "common", set = "arcane", icon = "it_2_3", desc = "Бессилие проходит на 1 быстрее\nПри Бессилии +3 маны",
    mods = { powerlessDecay = 1 },
    hooks = { onStatusGained = function(s, ctx, n, G) if ctx.status == "powerless" then G.addMana(s, 3 * n, "wax_seal") end end } },
  lucky_coin = { name = "Счастливая монета", rarity = "common", set = "gold", icon = "it_3_7", desc = "+2 золота с каждой карты золота",
    mods = { goldBonus = 2 } },
  coin_purse = { name = "Кошель", rarity = "common", set = "gold", icon = "it_3_8", desc = "+5 золота в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addGold(s, 5 * n, "coin_purse") end } },
  piggy = { name = "Копилка", rarity = "common", set = "gold", icon = "it_5_2", desc = "+1 золота за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addGold(s, n, "piggy") end } },
  thick_skin = { name = "Толстая кожа", rarity = "common", set = "titan", icon = "it_3_0", desc = "+3 к макс. здоровью",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 3) end } },
  herbs = { name = "Травяной сбор", rarity = "common", set = "blood", icon = "it_12_0", desc = "+1 к лечению от зелий здоровья",
    mods = { potionBonus = 1 } },
  bandage = { name = "Бинты", rarity = "common", set = "guard", icon = "it_10_12", desc = "Каждый щит восстанавливает 1 здоровья",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "shield" then G.heal(s, n, "bandage") end end } },
  flask_belt = { name = "Пояс с флягами", rarity = "common", set = "arcane", icon = "it_5_8", desc = "Зелья маны восстанавливают 1 здоровья",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "mana" then G.heal(s, n, "flask_belt") end end } },
  spoon = { name = "Ложка алхимика", rarity = "common", set = "arcane", icon = "it_5_9", desc = "Зелья здоровья дают 1 маны",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "potion" then G.addMana(s, n, "spoon") end end } },
  copper_bell = { name = "Медный колокольчик", rarity = "common", set = "gold", icon = "it_5_0", desc = "+4 золота за каждую единицу макс. здоровья, которую получает герой\n+1 к макс. здоровью от сердец",
    mods = { heartBonus = 1 },
    hooks = { onMaxHp = function(s, ctx, n, G) G.addGold(s, 4 * ctx.n * n, "copper_bell") end } },
  flint = { name = "Кремень", rarity = "common", set = "blades", icon = "it_4_2", desc = "+3 к броне за каждый клинок\n+1 к урону клинков",
    mods = { bladeBonus = 1 },
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "blade" then G.addArmor(s, 3 * n, "flint") end end } },
  rabbit_foot = { name = "Заячья лапка", rarity = "common", set = "bones", icon = "it_11_12", desc = "+1 трофей за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addTrophies(s, n, "rabbit_foot") end } },
  quiver = { name = "Колчан", rarity = "common", set = "guard", icon = "it_7_5", desc = "+1 к броне и +1 трофей за победу над монстром силой до 4",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v <= 4 then G.addArmor(s, n, "quiver"); G.addTrophies(s, n, "quiver") end end } },
  old_map = { name = "Старая карта", rarity = "common", set = "bones", icon = "it_3_9", desc = "Капканы и пламя не ранят, а дают 1 трофей",
    mods = { trapTrophy = 1 } },
  venom_tithe = { name = "Десятина яда", rarity = "common", set = "venom", icon = "it_4_10", desc = "+2 золота при каждом отравлении",
    hooks = { onStatusGained = function(s, ctx, n, G) if ctx.status == "poison" then G.addGold(s, 2 * n, "venom_tithe") end end } },
  leather_cap = { name = "Кожаный шлем", rarity = "common", set = "titan", icon = "it_3_10", desc = "+2 к макс. здоровью\n+1 к броне",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 2); G.addArmor(s, 1, "leather_cap") end } },

  -- ===================== Синие (rare) =====================
  crystal_ball = { name = "Хрустальный шар", rarity = "rare", unique = true, set = "blades", icon = "it_3_5", desc = "+1 видимый ряд",
    mods = { visibleRows = 1 } },
  dragon_liver = { name = "Печень дракона", rarity = "rare", set = "blood", icon = "it_13_2", desc = "+1 к макс. здоровью от сердец",
    mods = { heartBonus = 1 } },
  bone_ward = { name = "Костяной оберег", rarity = "rare", set = "guard", icon = "it_9_12", desc = "+1 к броне за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addArmor(s, n, "bone_ward") end } },
  blood_trophy = { name = "Кровавый трофей", rarity = "rare", set = "blood", icon = "it_4_11", desc = "Каждая победа над монстром восстанавливает 1 здоровья",
    hooks = { onKill = function(s, ctx, n, G) G.heal(s, n, "blood_trophy") end } },
  acid_blood = { name = "Кислотная кровь", rarity = "rare", set = "venom", icon = "it_5_10", desc = "При Яде 3+ атака монстра ослабляет его на 2",
    hooks = { beforeEnemyAttack = function(s, ctx, n, G)
      if s.hero.st.poison >= 3 then ctx.card.v = ctx.card.v - 2 * n end end } },
  sin_price = { name = "Цена греха", rarity = "rare", set = "sin", icon = "it_1_4", desc = "Умение дешевле на 1 за каждое проклятие",
    mods = { powerCostPerCurse = -1 } },
  black_candle = { name = "Чёрная свеча", rarity = "rare", set = "sin", icon = "it_13_10", desc = "+1 к урону клинков за каждое проклятие",
    mods = { bladePerCurse = 1 } },
  echo = { name = "Эхо", rarity = "rare", set = "arcane", icon = "it_11_1", desc = "Каждое умение наносит 1 урона всем видимым монстрам",
    hooks = { onPowerUse = function(s, ctx, n, G) dmgAll(s, G, n) end } },
  chain_lightning = { name = "Цепная молния", rarity = "rare", set = "arcane", icon = "it_11_2", desc = "Зелья маны наносят 2 урона соседним монстрам",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "mana" then G.damageAdjacent(s, ctx.col, 2 * n, "chain_lightning") end end } },
  war_drum = { name = "Боевой барабан", rarity = "rare", set = "arcane", icon = "it_8_6", desc = "+1 маны за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addMana(s, n, "war_drum") end } },
  spiked_armor = { name = "Шипастый доспех", rarity = "epic", set = "guard", icon = "it_11_6", desc = "Атака монстра силой 3+ навсегда ослабляет его на 2",
    hooks = { beforeEnemyAttack = function(s, ctx, n, G) if ctx.card.v >= 3 then ctx.card.v = ctx.card.v - 2 * n end end } },
  mercenary_scales = { name = "Весы наёмника", rarity = "rare", set = "gold", icon = "it_7_9", desc = "Победа над монстром даёт золото: половину его силы",
    hooks = { onKill = function(s, ctx, n, G) G.addGold(s, math.ceil(ctx.card.v / 2) * n, "scales") end } },
  venom_shell = { name = "Ядовитый панцирь", rarity = "rare", unique = true, set = "venom", icon = "it_11_7", desc = "Урон при атаке героя снижен на величину Яда",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "step" then ctx.amount = ctx.amount - s.hero.st.poison end end } },
  tracker_cloak = { name = "Плащ следопыта", rarity = "rare", unique = true, set = "gold", icon = "it_10_6", desc = "Капканы, пламя, туман и печати дают 3 золота вместо своего эффекта",
    mods = { traceGold = 1 } },
  abundance_cup = { name = "Чаша изобилия", rarity = "epic", unique = true, set = "blood", icon = "it_2_11", desc = "Половина лечения сверх максимума становится бронёй (до 2 за раз)",
    mods = { overheal = 1 } },
  iron_skin = { name = "Железная кожа", rarity = "epic", set = "guard", icon = "it_9_9", desc = "Атаки монстров силой 3+ слабее на 1",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" and ctx.amount >= 3 then ctx.amount = ctx.amount - n end end } },
  guardian_amulet = { name = "Амулет стража", rarity = "rare", set = "guard", icon = "it_0_8", desc = "Защита на 2 хода в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "guard", 2 * n) end } },
  shadow_hood = { name = "Капюшон теней", rarity = "epic", set = "shadow", icon = "it_9_8", desc = "Скрытность на 1 ход после каждого 2-го умения",
    hooks = { onPowerUse = function(s, ctx, n, G)
      s.flags.hood = (s.flags.hood or 0) + 1
      if s.flags.hood % 2 == 0 then G.addStatus(s, "stealth", n) end end } },
  focus_lens = { name = "Линза фокуса", rarity = "rare", set = "arcane", icon = "it_0_5", desc = "+1 к урону умений",
    mods = { powerDamage = 1 } },
  conduit = { name = "Проводник", rarity = "rare", set = "arcane", icon = "it_11_4", desc = "+2 к броне после каждого умения",
    hooks = { onPowerUse = function(s, ctx, n, G) G.addArmor(s, 2 * n, "conduit") end } },
  mana_battery = { name = "Батарея маны", rarity = "rare", set = "arcane", icon = "it_5_12", desc = "+1 маны после каждого умения",
    hooks = { onPowerUse = function(s, ctx, n, G) G.addMana(s, n, "mana_battery") end } },
  hungry_blade = { name = "Голодный клинок", rarity = "rare", set = "blades", icon = "it_8_12", desc = "Монстр, павший не от атаки героя (клинок, умение, предмет), восстанавливает 2 здоровья",
    hooks = { onEffectKill = function(s, ctx, n, G) G.heal(s, 2 * n, "hungry_blade") end } },
  hunter_bow = { name = "Лук охотника", rarity = "rare", set = "blades", icon = "it_9_11", desc = "В начале этажа наносит 3 урона сильнейшему видимому монстру",
    hooks = { onLevelStart = function(s, ctx, n, G)
      local b = strongest(s, G); if b then G.hitEnemy(s, b.r, b.c, 3 * n, "item") end end } },
  thorn_ring = { name = "Кольцо шипов", rarity = "rare", set = "guard", icon = "it_0_3", desc = "При получении урона наносит 2 урона сильнейшему видимому монстру",
    hooks = { onDamageTaken = function(s, ctx, n, G)
      local b = strongest(s, G); if b then G.hitEnemy(s, b.r, b.c, 2 * n, "item") end end } },
  lantern = { name = "Фонарь", rarity = "rare", unique = true, set = "arcane", icon = "it_4_7", desc = "Невосприимчивость к Слепоте\nВместо Слепоты +2 маны",
    mods = { blindImmune = 1 },
    hooks = { onStatusBlocked = function(s, ctx, n, G) if ctx.status == "blind" then G.addMana(s, 2, "lantern") end end } },
  spare_armor = { name = "Запасной доспех", rarity = "rare", set = "shadow", icon = "it_10_1", desc = "Пока брони нет, каждый 6-й ход даёт Скрытность на 1 ход",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.armor == 0 and s.turn % 6 == 0 then G.addStatus(s, "stealth", n) end end } },
  viper_cloak = { name = "Плащ гадюки", rarity = "rare", set = "venom", icon = "it_12_5", desc = "+1 к броне в конце хода, пока действует Яд",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.st.poison > 0 then G.addArmor(s, n, "viper_cloak") end end } },
  miner_pick = { name = "Кирка рудокопа", rarity = "rare", set = "gold", icon = "it_6_5", desc = "+4 золота за победу над монстром силой 6+",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v >= 6 then G.addGold(s, 4 * n, "miner_pick") end end } },

  -- ===================== Фиолетовые (epic) =====================
  anvil = { name = "Наковальня", rarity = "epic", unique = true, set = "guard", icon = "it_8_7", desc = "Щиты прибавляют броню, а не заменяют её (не больше двух щитов)",
    mods = { anvil = 1 } },
  dusk_cloak = { name = "Плащ сумерек", rarity = "epic", unique = true, set = "shadow", icon = "it_0_2", desc = "Пока брони нет, атаки монстров слабее на 2 (не меньше 1)",
    mods = { duskCloak = 1 } },
  living_armor = { name = "Живой доспех", rarity = "epic", set = "guard", icon = "it_10_0", desc = "+1 к броне за каждый ход без урона (до 4 за этаж)",
    hooks = {
      onLevelStart = function(s, ctx, n, G) s.flags.livArm = 0 end,
      onTurnEnd = function(s, ctx, n, G)
        if not s.tookDamage and (s.flags.livArm or 0) < 4 * n then
          s.flags.livArm = (s.flags.livArm or 0) + n; G.addArmor(s, n, "living_armor") end end } },
  meteor = { name = "Метеорит", rarity = "epic", set = "blades", icon = "it_4_6", desc = "В начале этажа наносит 2 урона всем видимым монстрам\nПавшие от него оставляют клинок",
    hooks = {
      onLevelStart = function(s, ctx, n, G) dmgAll(s, G, 2 * n, "meteor") end,
      onEffectKill = function(s, ctx, n, G) if ctx.src == "meteor" then G.spawnBlade(s) end end } },
  vampire_fang = { name = "Клык вампира", rarity = "epic", unique = true, set = "blood", icon = "it_0_11", desc = "Победа над монстром восстанавливает здоровье: половину его силы\n−4 к макс. здоровью",
    hooks = {
      onPickup = function(s, ctx, n, G) G.loseMaxHp(s, 4) end,
      onKill = function(s, ctx, n, G) G.heal(s, math.floor(ctx.card.v / 2), "vampire_fang") end } },
  berserker_axe = { name = "Топор берсерка", rarity = "epic", unique = true, set = "blood", icon = "it_6_10", desc = "Урон при атаке героя снижен на 1 за каждые 3 недостающих здоровья",
    hooks = { beforeDamage = function(s, ctx, n, G)
      if ctx.src == "step" then ctx.amount = ctx.amount - math.floor((s.hero.maxHp - s.hero.hp) / 3) end end } },
  storm_crown = { name = "Корона бурь", rarity = "epic", set = "arcane", icon = "it_2_7", desc = "Каждое умение наносит 2 урона сильнейшему видимому монстру и 1 — остальным",
    hooks = { onPowerUse = function(s, ctx, n, G)
      local b = strongest(s, G); dmgAll(s, G, n)
      if b and s.board[b.r][b.c].v then G.hitEnemy(s, b.r, b.c, n, "item") end end } },
  golden_idol = { name = "Золотой идол", rarity = "epic", unique = true, set = "gold", icon = "it_2_9", desc = "Золото с карт удваивается",
    mods = { goldMult = 1 } },
  titan_belt = { name = "Пояс титана", rarity = "epic", set = "titan", icon = "it_10_3", desc = "+6 к макс. здоровью",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 6) end } },
  soul_jar = { name = "Сосуд душ", rarity = "epic", set = "blood", icon = "it_4_8", desc = "+1 к макс. здоровью за победу над монстром силой 5+ (всего до 6)",
    hooks = { onKill = function(s, ctx, n, G)
      if ctx.card.v >= 5 and (s.flags.soulJar or 0) < 6 then s.flags.soulJar = (s.flags.soulJar or 0) + 1; G.addMaxHp(s, n) end end } },
  frost_amulet = { name = "Ледяной амулет", rarity = "epic", set = "blades", icon = "it_5_5", desc = "Каждый 2-й ход наносит 1 урона всем видимым монстрам",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.turn % 2 == 1 then dmgAll(s, G, n) end end } },
  blade_dance = { name = "Танец клинков", rarity = "epic", unique = true, set = "blades", icon = "it_8_2", desc = "Клинки бьют дважды",
    mods = { bladeRepeat = 1 } },
  philosopher_stone = { name = "Философский камень", rarity = "rare", set = "arcane", icon = "it_3_6", desc = "Лечение зелий сверх максимума становится маной, а мана сверх максимума — здоровьем",
    mods = { alchemy = 1 } },
  toxic_blade = { name = "Отравленный клинок", rarity = "epic", unique = true, set = "venom", icon = "it_8_4", desc = "Клинки наносят дополнительный урон, равный Яду",
    mods = { bladePerPoison = 1 } },
  heavy_plate = { name = "Тяжёлые латы", rarity = "epic", set = "guard", icon = "it_11_8", desc = "+3 к броне от щитов\nУмение дороже на 1",
    mods = { shieldBonus = 3, powerCost = 1 } },
  -- ядра сборок: петли, где одно действие кормит другое
  resonance = { name = "Резонанс", rarity = "epic", set = "arcane", icon = "it_13_7", desc = "Монстр, павший от умения, даёт 1 маны",
    hooks = { onEffectKill = function(s, ctx, n, G) if ctx.src == "power" then G.addMana(s, n, "resonance") end end } },
  mirror_shield = { name = "Зеркальный щит", rarity = "epic", set = "guard", icon = "it_9_5", desc = "Урон, поглощённый бронёй, вдвойне отражается в сильнейшего видимого монстра",
    hooks = { onArmorAbsorb = function(s, ctx, n, G)
      local b = strongest(s, G); if b then G.hitEnemy(s, b.r, b.c, 2 * ctx.amount * n, "item") end end } },
  fortress = { name = "Крепость", rarity = "legendary", unique = true, set = "guard", icon = "it_10_2", desc = "Атака героя ничего не стоит, если брони не меньше силы монстра",
    mods = { fortress = 1 } },
  soul_forge = { name = "Кузня душ", rarity = "epic", set = "blades", icon = "it_7_10", desc = "Каждая 2-я победа над монстром кладёт впереди клинок",
    hooks = {
      onKill = function(s, ctx, n, G) s.forge = (s.forge or 0) + 1; if s.forge % 2 == 0 then for _ = 1, n do G.spawnBlade(s) end end end } },
  gilded_edge = { name = "Позолоченное лезвие", rarity = "epic", set = "gold", icon = "it_8_1", desc = "+1 к урону умений и клинков за каждые 15 золота",
    mods = { gildedEdge = 1 } },
  greed = { name = "Жадность", rarity = "legendary", unique = true, set = "gold", icon = "it_2_0", desc = "Нехватка маны оплачивается золотом: 3 за единицу",
    mods = { goldMana = 1 } },
  shadow_strike = { name = "Удар из тени", rarity = "epic", unique = true, set = "shadow", icon = "it_8_5", desc = "Из Скрытности атака героя не стоит ему урона, но Скрытность пропадает",
    mods = { shadowStrike = 1 } },
  assassin_mark = { name = "Метка убийцы", rarity = "epic", set = "shadow", icon = "it_7_11", desc = "Победа над монстром даёт Скрытность на следующий ход (не чаще раза в 3 хода)",
    -- скрытность включается в конце хода, чтобы действовать весь следующий ход и быть видной на карте героя
    hooks = { onKill = function(s, ctx, n, G)
        if s.turn - (s.flags.markAt or -99) >= 3 then s.flags.markAt = s.turn; s.markPending = (s.markPending or 0) + n end end,
      onTurnEnd = function(s, ctx, n, G)
        if (s.markPending or 0) > 0 then G.addStatus(s, "stealth", s.markPending); s.markPending = 0 end
      end } },
  ancient_tome = { name = "Древний фолиант", rarity = "epic", set = "arcane", icon = "it_12_9", desc = "+2 маны в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, 2 * n, "ancient_tome") end } },
  iron_will = { name = "Железная воля", rarity = "rare", unique = true, set = "guard", icon = "it_9_4", desc = "Невосприимчивость к Бессилию\nВместо Бессилия +2 к броне",
    mods = { powerlessImmune = 1 },
    hooks = { onStatusBlocked = function(s, ctx, n, G) if ctx.status == "powerless" then G.addArmor(s, 2, "iron_will") end end } },
  bone_crown = { name = "Корона костей", rarity = "rare", set = "bones", icon = "it_2_8", desc = "+3 трофея за каждые кости",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "trace" and ctx.card.id == "bones" then G.addTrophies(s, 3 * n, "bone_crown") end end } },
  leech_rune = { name = "Руна кровососа", rarity = "epic", set = "blood", icon = "it_12_12", desc = "Умение восстанавливает 1 здоровья за каждого задетого монстра (до 2 за умение)",
    mods = { powerLeech = 1 } },
  overcharge = { name = "Перегрузка", rarity = "epic", unique = true, set = "arcane", icon = "it_11_3", desc = "+3 к урону умений\nУмение дороже на 2",
    mods = { powerDamage = 3, powerCost = 2 } },
  soul_harvester = { name = "Жнец душ", rarity = "rare", unique = true, set = "bones", icon = "it_13_11", desc = "Монстр, павший не от атаки героя (клинок, умение, предмет), даёт трофеи по его силе",
    hooks = { onEffectKill = function(s, ctx, n, G) G.addTrophies(s, ctx.v, "soul_harvester") end } },
  ritual_dagger = { name = "Ритуальный кинжал", rarity = "epic", unique = true, set = "blood", icon = "it_8_3", desc = "Умение дешевле на 2\nКаждое умение наносит герою 3 урона (броня поглощает, может убить)",
    mods = { powerCost = -2 },
    hooks = { onPowerUse = function(s, ctx, n, G) G.damageHero(s, 3, "ritual_dagger") end } },

  -- ===================== Легендарные (legendary) =====================
  snake_heart = { name = "Змеиное сердце", rarity = "legendary", unique = true, set = "venom", icon = "it_0_6", desc = "Яд наносит урон только через ход",
    mods = { snakeHeart = 1 } },
  endless_circle = { name = "Бесконечный круг", rarity = "legendary", unique = true, set = "arcane", icon = "it_2_10", desc = "Первое умение на каждом этаже дешевле на 2",
    mods = { freeFirstPower = 1 } },
  second_wind = { name = "Второе дыхание", rarity = "legendary", unique = true, set = "titan", icon = "it_1_7", desc = "Однажды спасает от смерти и оставляет половину здоровья",
    mods = { secondWind = 1 } },
  pact = { name = "Пакт", rarity = "legendary", unique = true, set = "sin", icon = "it_12_8", desc = "+2 к макс. здоровью за каждое проклятие",
    hooks = {
      onPickup = function(s, ctx, n, G) G.addMaxHp(s, 2 * G.curseCount(s)) end,
      onItemGained = function(s, ctx, n, G) if ctx.def.cursed then G.addMaxHp(s, 2) end end } },
  twin_rune = { name = "Руна близнецов", rarity = "legendary", unique = true, set = "arcane", icon = "it_13_12", desc = "Умение срабатывает дважды\nУмение дороже на 1",
    mods = { powerRepeat = 1, powerCost = 1 } },
  blood_seal = { name = "Кровавая печать", rarity = "legendary", unique = true, set = "blood", icon = "it_1_3", desc = "Нехватка маны оплачивается здоровьем: 2 за единицу",
    mods = { bloodMana = 1 } },
  dragon_heart = { name = "Сердце дракона", rarity = "legendary", unique = true, set = "blood", icon = "it_3_3", desc = "Восстанавливает половину здоровья в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.heal(s, math.ceil(s.hero.maxHp / 2), "dragon_heart") end } },
  reaper_scythe = { name = "Коса жнеца", rarity = "legendary", unique = true, set = "blades", icon = "it_6_12", desc = "В конце хода добивает видимых монстров силой до 2",
    hooks = { onTurnEnd = function(s, ctx, n, G)
      local t = {}
      G.forVisibleEnemies(s, function(card, r, c) if card.v <= 2 then t[#t + 1] = { r, c, card.v } end end)
      for _, x in ipairs(t) do G.hitEnemy(s, x[1], x[2], x[3], "item") end end } },
  aegis = { name = "Эгида", rarity = "legendary", unique = true, set = "guard", icon = "it_11_9", desc = "Первый удар на каждом этаже не наносит урона",
    hooks = {
      onLevelStart = function(s, ctx, n, G) s.flags.aegisUsed = false end,
      beforeDamage = function(s, ctx, n, G)
        if not s.flags.aegisUsed and ctx.amount > 0 and ctx.src ~= "poison" then s.flags.aegisUsed = true; ctx.amount = 0 end end } },
  midas_hand = { name = "Рука Мидаса", rarity = "legendary", unique = true, set = "gold", icon = "it_9_10", desc = "Победа над монстром даёт золото: вдвое больше его силы",
    hooks = { onKill = function(s, ctx, n, G) G.addGold(s, 2 * ctx.card.v, "midas_hand") end } },
  phylactery = { name = "Филактерия", rarity = "legendary", unique = true, set = "titan", icon = "it_0_9", desc = "+1 к макс. здоровью за каждую победу над монстром (всего до 8)",
    hooks = {
      onKill = function(s, ctx, n, G)
        if (s.flags.phyl or 0) < 8 then s.flags.phyl = (s.flags.phyl or 0) + 1; G.addMaxHp(s, 1) end end } },
  storm_eye = { name = "Око бури", rarity = "legendary", unique = true, set = "arcane", icon = "it_3_4", desc = "Победа над монстром наносит 2 урона соседним монстрам",
    hooks = { onKill = function(s, ctx, n, G) if ctx.col then G.damageAdjacent(s, ctx.col, 2, "storm_eye", ctx.row) end end } },

  -- ===================== Новые связки (2026-12-09) =====================
  -- источник яда для набора «Яд» у любого героя
  venom_vial = { name = "Флакон яда", rarity = "common", set = "venom", icon = "it_4_9", desc = "Яд +3 в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "poison", 3 * n) end } },
  death_cap = { name = "Бледная поганка", rarity = "rare", unique = true, set = "venom", icon = "it_12_4", desc = "Лужи и споры дают вдвое больше Яда",
    mods = { toxinMult = 1 } },
  -- трофеи как ресурс
  skull_necklace = { name = "Ожерелье черепов", rarity = "rare", set = "bones", icon = "it_1_10", desc = "+1 к броне в начале этажа за каждые 4 трофея (до +6)",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, math.min(6, math.floor(s.hero.trophies / 4)) * n, "skull_necklace") end } },
  bone_broker = { name = "Скупщик костей", rarity = "rare", unique = true, set = "bones", icon = "it_3_11", desc = "Если золота не хватает, Торговец берёт трофеи (1 за 1)",
    mods = { trophyPay = 1 } },
  -- макс. здоровье как ресурс
  giant_helm = { name = "Шлем великана", rarity = "epic", unique = true, set = "titan", icon = "it_9_6", desc = "Атаки монстров слабее на 1 за каждые 20 макс. здоровья",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" then ctx.amount = ctx.amount - math.floor(s.hero.maxHp / 20) end end } },
  -- проклятия как ресурс
  sin_ledger = { name = "Книга грехов", rarity = "common", set = "sin", icon = "it_12_11", desc = "В начале этажа +2 золота и +1 трофей за каждое проклятие",
    hooks = { onLevelStart = function(s, ctx, n, G)
      local c = G.curseCount(s)
      if c > 0 then G.addGold(s, 2 * c * n, "sin_ledger"); G.addTrophies(s, c * n, "sin_ledger") end end } },

  -- ===================== Проклятия =====================
  rusty_chain = { name = "Ржавая цепь", rarity = "common", cursed = true, icon = "it_0_4", desc = "Отнимает 3 здоровья в начале этажа (не ниже 1)",
    hooks = { onLevelStart = function(s, ctx, n, G) G.loseHpSafe(s, 3 * n, "rusty_chain") end } },
  fog_eye = { name = "Глаз в тумане", rarity = "common", cursed = true, icon = "it_5_7", desc = "−1 видимый ряд",
    mods = { visibleRows = -1 } },
  whisper = { name = "Шёпот", rarity = "common", cursed = true, unique = true, icon = "it_11_11", desc = "+1 к урону атак монстров",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" then ctx.amount = ctx.amount + 1 end end } },
  hive = { name = "Улей", rarity = "common", cursed = true, icon = "it_13_6", desc = "Монстров на этажах больше\nПобеды не дают маны",
    mods = { enemyWeight = 30, noKillMana = 1 } },
  holey_pocket = { name = "Дырявый карман", rarity = "common", cursed = true, icon = "it_6_2", desc = "−2 золота с каждой карты золота\nТорговец дороже на 3",
    mods = { goldBonus = -2, priceUp = 3 } },
  cracked_flask = { name = "Треснувшая фляга", rarity = "common", cursed = true, icon = "it_5_11", desc = "−3 к лечению от зелий здоровья",
    mods = { potionBonus = -3 } },
  dull_edge = { name = "Тупое лезвие", rarity = "common", cursed = true, icon = "it_7_1", desc = "−3 к урону клинков",
    mods = { bladeBonus = -3 } },
  leaden_heart = { name = "Свинцовое сердце", rarity = "common", cursed = true, icon = "it_5_6", desc = "Умение дороже на 2",
    mods = { powerCost = 2 } },
  bleeding = { name = "Кровотечение", rarity = "common", cursed = true, icon = "it_13_5", desc = "Каждый 4-й ход отнимает 1 здоровья (не ниже 1)",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.turn % 4 == 0 then G.loseHpSafe(s, n, "bleeding") end end } },
  brittle_bones = { name = "Ломкие кости", rarity = "common", cursed = true, icon = "it_10_11", desc = "−2 к броне от щитов",
    mods = { shieldBonus = -2 } },

  -- ===================== Набор «Зима» (только Новогодний сезон) =====================
  -- иконки ak_* — пак Akari «Christmas icon pack»
  ny_hat = { name = "Колпак", rarity = "common", set = "winter", season = "newyear", icon = "ak_hat", desc = "Холод не действует, а Иней даёт 1 броню",
    mods = { chillImmune = 1 } },
  ny_trumpet = { name = "Труба", rarity = "common", set = "winter", season = "newyear", icon = "ak_trumpet", desc = "+3 золота с каждого Подарка",
    hooks = { onGift = function(s, ctx, n, G) G.addGold(s, 3 * n, "ny_trumpet") end } },
  ny_candy = { name = "Леденцовая трость", rarity = "common", set = "winter", season = "newyear", icon = "ak_candy", desc = "Каждый Подарок восстанавливает 2 здоровья",
    hooks = { onGift = function(s, ctx, n, G) G.heal(s, 2 * n, "ny_candy") end } },
  ny_drum = { name = "Барабан", rarity = "rare", set = "winter", season = "newyear", icon = "ak_drum", desc = "Заводные игрушки бьют один раз\n+1 к броне в начале этажа",
    mods = { toyCalm = 1 }, hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, n, "ny_drum") end } },
  ny_snowflake = { name = "Снежинка", rarity = "rare", set = "winter", season = "newyear", icon = "ak_snowflake", desc = "Скольжение по Наледи наносит 2 урона всем видимым монстрам",
    hooks = { onSlide = function(s, ctx, n, G) G.damageVisibleEnemies(s, 2 * n, "ny_snowflake") end } },
  ny_sack = { name = "Мешок подарков", rarity = "epic", unique = true, set = "winter", season = "newyear", icon = "ak_gift", desc = "Подарки не бывают мимиками, а внутри их больше",
    mods = { giftSafe = 1, giftPlus = 2 } },
  ny_star = { name = "Звезда на ёлку", rarity = "legendary", unique = true, set = "winter", season = "newyear", icon = "ak_star", desc = "В начале этажа +2 к броне и +2 маны\nПод Холодом монстры слабее на 1",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, 2 * n, "ny_star"); G.addMana(s, 2 * n, "ny_star") end,
      beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" and (s.hero.st.chill or 0) > 0 then ctx.amount = ctx.amount - n end end } },
  ny_mistletoe = { name = "Омела", rarity = "rare", set = "winter", season = "newyear", icon = "ak_mistletoe", desc = "+2 к лечению от зелий\nЗелье снимает Холод",
    mods = { potionBonus = 2 }, hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "potion" then s.hero.st.chill = 0 end end } },
}

-- Наборы: бонусы складываются (на 4 предметах действуют оба)
I.setOrder = { "blood", "guard", "blades", "arcane", "venom", "gold", "shadow", "bones", "titan", "sin", "winter" }
I.sets = {
  winter = { name = "Зима", season = "newyear", bonuses = {
    { need = 2, desc = "Подарки встречаются чаще", mods = { giftWeight = 3 } },
    { need = 4, desc = "Холод не действует; каждый Подарок даёт 1 броню", mods = { chillImmune = 1 }, hooks = { onGift = function(s, ctx, n, G) G.addArmor(s, 1, "set_winter") end } },
  } },
  blood = { name = "Кровь", bonuses = {
    { need = 2, desc = "+1 к любому лечению", mods = { healBonus = 1 } },
    { need = 4, desc = "Каждая победа над монстром восстанавливает 2 здоровья", hooks = { onKill = function(s, ctx, n, G) G.heal(s, 2, "set_blood") end } },
  } },
  guard = { name = "Страж", bonuses = {
    { need = 2, desc = "+1 к броне от щитов", mods = { shieldBonus = 1 } },
    { need = 4, desc = "Атака монстра ослабляет его на 2", hooks = { beforeEnemyAttack = function(s, ctx, n, G) ctx.card.v = ctx.card.v - 2 end } },
  } },
  blades = { name = "Клинки", bonuses = {
    { need = 2, desc = "+1 к урону клинков", mods = { bladeBonus = 1 } },
    { need = 4, desc = "Клинки бьют ещё раз", mods = { bladeRepeat = 1 } },
  } },
  arcane = { name = "Магия", bonuses = {
    { need = 2, desc = "Умение дешевле на 1", mods = { powerCost = -1 } },
    { need = 4, desc = "+2 к урону умений", mods = { powerDamage = 2 } },
  } },
  venom = { name = "Яд", bonuses = {
    { need = 2, desc = "+1 к броне в конце хода, пока действует Яд", hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.st.poison > 0 then G.addArmor(s, 1, "set_venom") end end } },
    { need = 4, desc = "Пока действует Яд, в конце хода наносит 1 урона всем видимым", hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.st.poison > 0 then G.damageVisibleEnemies(s, 1, "set_venom") end end } },
  } },
  shadow = { name = "Тень", bonuses = {
    { need = 2, desc = "Скрытность на 1 ход в начале этажа", hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "stealth", 1) end } },
    { need = 4, desc = "Победа над монстром из Скрытности восстанавливает 2 здоровья", hooks = { onKill = function(s, ctx, n, G) if s.hero.st.stealth > 0 then G.heal(s, 2, "set_shadow") end end } },
  } },
  bones = { name = "Кости", bonuses = {
    { need = 2, desc = "+1 трофей за каждую победу над монстром", hooks = { onKill = function(s, ctx, n, G) G.addTrophies(s, 1, "set_bones") end } },
    { need = 4, desc = "Сундук трофеев дешевле на 4\n+1 к урону умений и клинков за каждые 10 трофеев", mods = { trophyDiscount = 4, trophyPower = 1 } },
  } },
  titan = { name = "Великан", bonuses = {
    { need = 2, desc = "Сердца дают +1 к макс. здоровью", mods = { heartBonus = 1 } },
    { need = 4, desc = "В начале этажа восстанавливает 5 здоровья", hooks = { onLevelStart = function(s, ctx, n, G) G.heal(s, 5, "set_titan") end } },
  } },
  sin = { name = "Грех", bonuses = {
    { need = 2, desc = "Откуп от проклятого сундука стоит 2 здоровья вместо 5", mods = { curseExitCheap = 3 } },
    { need = 4, desc = "+1 к урону умений и клинков за каждое проклятие", mods = { powerPerCurse = 1, bladePerCurse = 1 } },
  } },
  gold = { name = "Торговец", bonuses = {
    { need = 2, desc = "+1 золота с каждой карты золота", mods = { goldBonus = 1 } },
    { need = 4, desc = "Цены у Торговца и в сундуках ниже на 30%", mods = { discount = 1 } },
  } },
}

-- сезонные паки: предметы и наборы только своего сезона
for _, pack in ipairs(require("core.data.packs").list) do
  for id, it in pairs(pack.items or {}) do
    assert(not I.list[id], "предмет " .. id .. " уже есть"); it.season = pack.id; I.list[id] = it
  end
  local sids = {}
  for id in pairs(pack.sets or {}) do sids[#sids + 1] = id end
  table.sort(sids)
  for _, id in ipairs(pack.sets and (pack.setOrder or sids) or {}) do
    local st = pack.sets[id]
    st.season = pack.id; I.sets[id] = st; I.setOrder[#I.setOrder + 1] = id
  end
end

require("core.data.friends_names").apply("items", I.list)   -- мемные имена (только для друзей)

I.rarityWeights = { common = 58, rare = 27, epic = 11, legendary = 4 }

return I
