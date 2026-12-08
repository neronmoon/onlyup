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
  rivets = { name = "Заклёпки", rarity = "common", set = "guard", icon = "it_11_5", desc = "+1 к броне от щитов",
    mods = { shieldBonus = 1 } },
  iron_ring = { name = "Железное кольцо", rarity = "common", set = "guard", icon = "it_0_0", desc = "+1 к броне в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, n, "iron_ring") end } },
  soft_boots = { name = "Мягкие сапоги", rarity = "common", set = "shadow", icon = "it_10_5", desc = "Скрытность на 1 ход в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "stealth", n) end } },
  candle = { name = "Огарок", rarity = "common", set = "arcane", icon = "it_4_12", desc = "+1 маны от зелий маны",
    mods = { manaBonus = 1 } },
  mana_shard = { name = "Осколок маны", rarity = "common", set = "arcane", icon = "it_3_1", desc = "+1 маны в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, n, "mana_shard") end } },
  whetstone = { name = "Точильный камень", rarity = "common", set = "blades", icon = "it_6_0", desc = "+1 к урону клинков",
    mods = { bladeBonus = 1 } },
  throwing_knife = { name = "Метательный нож", rarity = "common", set = "blades", icon = "it_8_11", desc = "В начале этажа наносит 1 урона всем видимым монстрам",
    hooks = { onLevelStart = function(s, ctx, n, G) dmgAll(s, G, n) end } },
  antidote_root = { name = "Корень-противоядие", rarity = "common", icon = "it_12_2", desc = "Яд проходит на 1 быстрее",
    mods = { poisonDecay = 1 } },
  salt = { name = "Соль", rarity = "common", icon = "it_13_0", desc = "Получаемый Яд снижен на 1",
    mods = { poisonIn = -1 } },
  torch = { name = "Факел", rarity = "common", icon = "it_7_12", desc = "Слепота проходит на 2 быстрее",
    mods = { blindDecay = 2 } },
  wax_seal = { name = "Восковая печать", rarity = "common", icon = "it_2_3", desc = "Бессилие проходит на 1 быстрее",
    mods = { powerlessDecay = 1 } },
  lucky_coin = { name = "Счастливая монета", rarity = "common", set = "gold", icon = "it_3_7", desc = "+1 золота с каждой карты золота",
    mods = { goldBonus = 1 } },
  coin_purse = { name = "Кошель", rarity = "common", set = "gold", icon = "it_3_8", desc = "+3 золота в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addGold(s, 3 * n, "coin_purse") end } },
  piggy = { name = "Копилка", rarity = "common", set = "gold", icon = "it_5_2", desc = "+1 золота за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addGold(s, n, "piggy") end } },
  thick_skin = { name = "Толстая кожа", rarity = "common", icon = "it_3_0", desc = "+3 к макс. здоровью",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 3) end } },
  herbs = { name = "Травяной сбор", rarity = "common", set = "blood", icon = "it_12_0", desc = "+1 к лечению от зелий здоровья",
    mods = { potionBonus = 1 } },
  bandage = { name = "Бинты", rarity = "common", icon = "it_10_12", desc = "Каждый щит восстанавливает 1 здоровья",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "shield" then G.heal(s, n, "bandage") end end } },
  flask_belt = { name = "Пояс с флягами", rarity = "common", icon = "it_5_8", desc = "Зелья маны восстанавливают 1 здоровья",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "mana" then G.heal(s, n, "flask_belt") end end } },
  spoon = { name = "Ложка алхимика", rarity = "common", icon = "it_5_9", desc = "Зелья здоровья дают 1 маны",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "potion" then G.addMana(s, n, "spoon") end end } },
  copper_bell = { name = "Медный колокольчик", rarity = "common", set = "gold", icon = "it_5_0", desc = "+5 золота за каждое сердце",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "heart" then G.addGold(s, 5 * n, "copper_bell") end end } },
  flint = { name = "Кремень", rarity = "common", set = "blades", icon = "it_4_2", desc = "+1 к броне за каждый клинок",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "blade" then G.addArmor(s, n, "flint") end end } },
  rabbit_foot = { name = "Заячья лапка", rarity = "common", icon = "it_11_12", desc = "+1 трофей за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addTrophies(s, n, "rabbit_foot") end } },
  quiver = { name = "Колчан", rarity = "common", set = "guard", icon = "it_7_5", desc = "+1 к броне за победу над монстром силой до 3",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v <= 3 then G.addArmor(s, n, "quiver") end end } },
  old_map = { name = "Старая карта", rarity = "common", icon = "it_3_9", desc = "Урон от ловушек снижен на 2",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "trap" then ctx.amount = ctx.amount - 2 * n end end } },
  venom_tithe = { name = "Десятина яда", rarity = "common", set = "venom", icon = "it_4_10", desc = "+2 золота при каждом отравлении",
    hooks = { onStatusGained = function(s, ctx, n, G) if ctx.status == "poison" then G.addGold(s, 2 * n, "venom_tithe") end end } },
  leather_cap = { name = "Кожаный шлем", rarity = "common", icon = "it_3_10", desc = "+2 к макс. здоровью\n+1 к броне",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 2); G.addArmor(s, 1, "leather_cap") end } },

  -- ===================== Синие (rare) =====================
  crystal_ball = { name = "Хрустальный шар", rarity = "rare", unique = true, icon = "it_3_5", desc = "+1 видимый ряд",
    mods = { visibleRows = 1 } },
  dragon_liver = { name = "Печень дракона", rarity = "rare", set = "blood", icon = "it_13_2", desc = "+1 к макс. здоровью от сердец",
    mods = { heartBonus = 1 } },
  bone_ward = { name = "Костяной оберег", rarity = "rare", set = "guard", icon = "it_9_12", desc = "+1 к броне за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addArmor(s, n, "bone_ward") end } },
  blood_trophy = { name = "Кровавый трофей", rarity = "rare", set = "blood", icon = "it_4_11", desc = "Каждая победа над монстром восстанавливает 1 здоровья",
    hooks = { onKill = function(s, ctx, n, G) G.heal(s, n, "blood_trophy") end } },
  acid_blood = { name = "Кислотная кровь", rarity = "rare", set = "venom", icon = "it_5_10", desc = "При Яде 3+ монстр, бьющий мимо, слабеет на 3",
    hooks = { beforeEnemyAttack = function(s, ctx, n, G)
      if s.hero.st.poison >= 3 then ctx.card.v = ctx.card.v - 3 * n end end } },
  sin_price = { name = "Цена греха", rarity = "rare", icon = "it_1_4", desc = "Умение дешевле на 1 за каждое проклятие",
    mods = { powerCostPerCurse = -1 } },
  black_candle = { name = "Чёрная свеча", rarity = "rare", set = "blades", icon = "it_13_10", desc = "+1 к урону клинков за каждое проклятие",
    mods = { bladePerCurse = 1 } },
  echo = { name = "Эхо", rarity = "rare", set = "arcane", icon = "it_11_1", desc = "Каждое умение наносит 1 урона всем видимым монстрам",
    hooks = { onPowerUse = function(s, ctx, n, G) dmgAll(s, G, n) end } },
  chain_lightning = { name = "Цепная молния", rarity = "rare", set = "arcane", icon = "it_11_2", desc = "Зелья маны наносят 2 урона соседним монстрам",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "mana" then G.damageAdjacent(s, ctx.col, 2 * n, "chain_lightning") end end } },
  war_drum = { name = "Боевой барабан", rarity = "rare", set = "arcane", icon = "it_8_6", desc = "+1 маны за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addMana(s, n, "war_drum") end } },
  spiked_armor = { name = "Шипастый доспех", rarity = "epic", set = "guard", icon = "it_11_6", desc = "Монстр силой 3+, бьющий мимо, навсегда слабеет на 1",
    hooks = { beforeEnemyAttack = function(s, ctx, n, G) if ctx.card.v >= 3 then ctx.card.v = ctx.card.v - n end end } },
  mercenary_scales = { name = "Весы наёмника", rarity = "rare", set = "gold", icon = "it_7_9", desc = "Победа над монстром даёт золото: половину его силы",
    hooks = { onKill = function(s, ctx, n, G) G.addGold(s, math.ceil(ctx.card.v / 2) * n, "scales") end } },
  venom_shell = { name = "Ядовитый панцирь", rarity = "rare", unique = true, set = "venom", icon = "it_11_7", desc = "Урон от встречи с монстром снижен на величину Яда",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "step" then ctx.amount = ctx.amount - s.hero.st.poison end end } },
  tracker_cloak = { name = "Плащ следопыта", rarity = "rare", unique = true, icon = "it_10_6", desc = "Следы и лужи дают 3 золота вместо своего эффекта",
    mods = { traceGold = 1 } },
  abundance_cup = { name = "Чаша изобилия", rarity = "epic", unique = true, set = "blood", icon = "it_2_11", desc = "Половина лечения сверх максимума становится бронёй (до 2 за раз)",
    mods = { overheal = 1 } },
  iron_skin = { name = "Железная кожа", rarity = "epic", set = "guard", icon = "it_9_9", desc = "Удары мимо силой 3+ слабее на 1",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" and ctx.amount >= 3 then ctx.amount = ctx.amount - n end end } },
  guardian_amulet = { name = "Амулет стража", rarity = "rare", set = "guard", icon = "it_0_8", desc = "Защита на 2 хода в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "guard", 2 * n) end } },
  shadow_hood = { name = "Капюшон теней", rarity = "epic", set = "shadow", icon = "it_9_8", desc = "Скрытность на 1 ход после каждого умения",
    hooks = { onPowerUse = function(s, ctx, n, G) G.addStatus(s, "stealth", n) end } },
  focus_lens = { name = "Линза фокуса", rarity = "rare", set = "arcane", icon = "it_0_5", desc = "+1 к урону умений",
    mods = { powerDamage = 1 } },
  conduit = { name = "Проводник", rarity = "rare", icon = "it_11_4", desc = "+2 к броне после каждого умения",
    hooks = { onPowerUse = function(s, ctx, n, G) G.addArmor(s, 2 * n, "conduit") end } },
  mana_battery = { name = "Батарея маны", rarity = "rare", set = "arcane", icon = "it_5_12", desc = "+1 маны после каждого умения",
    hooks = { onPowerUse = function(s, ctx, n, G) G.addMana(s, n, "mana_battery") end } },
  hungry_blade = { name = "Голодный клинок", rarity = "rare", set = "blades", icon = "it_8_12", desc = "Монстр, павший от умения или клинка, восстанавливает 1 здоровья",
    hooks = { onEffectKill = function(s, ctx, n, G) G.heal(s, n, "hungry_blade") end } },
  hunter_bow = { name = "Лук охотника", rarity = "rare", set = "blades", icon = "it_9_11", desc = "В начале этажа наносит 3 урона сильнейшему видимому монстру",
    hooks = { onLevelStart = function(s, ctx, n, G)
      local b = strongest(s, G); if b then G.hitEnemy(s, b.r, b.c, 3 * n, "item") end end } },
  thorn_ring = { name = "Кольцо шипов", rarity = "rare", icon = "it_0_3", desc = "При получении урона наносит 2 урона сильнейшему видимому монстру",
    hooks = { onDamageTaken = function(s, ctx, n, G)
      local b = strongest(s, G); if b then G.hitEnemy(s, b.r, b.c, 2 * n, "item") end end } },
  lantern = { name = "Фонарь", rarity = "rare", unique = true, icon = "it_4_7", desc = "Невосприимчивость к Слепоте",
    mods = { blindImmune = 1 } },
  spare_armor = { name = "Запасной доспех", rarity = "rare", set = "guard", icon = "it_10_1", desc = "+1 к броне каждый 3-й ход, если брони нет",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.armor == 0 and s.turn % 3 == 0 then G.addArmor(s, n, "spare_armor") end end } },
  viper_cloak = { name = "Плащ гадюки", rarity = "rare", set = "venom", icon = "it_12_5", desc = "+1 к броне в конце хода, пока действует Яд",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.st.poison > 0 then G.addArmor(s, n, "viper_cloak") end end } },
  miner_pick = { name = "Кирка рудокопа", rarity = "rare", set = "gold", icon = "it_6_5", desc = "+4 золота за победу над монстром силой 6+",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v >= 6 then G.addGold(s, 4 * n, "miner_pick") end end } },

  -- ===================== Фиолетовые (epic) =====================
  anvil = { name = "Наковальня", rarity = "epic", unique = true, set = "guard", icon = "it_8_7", desc = "Щиты прибавляют броню, а не заменяют её (не больше двух щитов)",
    mods = { anvil = 1 } },
  dusk_cloak = { name = "Плащ сумерек", rarity = "epic", unique = true, set = "shadow", icon = "it_0_2", desc = "Пока брони нет, удары мимо слабее на 2 (не меньше 1)",
    mods = { duskCloak = 1 } },
  living_armor = { name = "Живой доспех", rarity = "epic", set = "guard", icon = "it_10_0", desc = "+1 к броне за каждый ход без урона",
    hooks = { onTurnEnd = function(s, ctx, n, G)
      if not s.tookDamage then G.addArmor(s, n, "living_armor") end end } },
  meteor = { name = "Метеорит", rarity = "epic", icon = "it_4_6", desc = "В начале этажа наносит 2 урона всем видимым монстрам",
    hooks = { onLevelStart = function(s, ctx, n, G) dmgAll(s, G, 2 * n) end } },
  vampire_fang = { name = "Клык вампира", rarity = "epic", unique = true, set = "blood", icon = "it_0_11", desc = "Победа над монстром восстанавливает здоровье: половину его силы\n−4 к макс. здоровью",
    hooks = {
      onPickup = function(s, ctx, n, G) G.loseMaxHp(s, 4) end,
      onKill = function(s, ctx, n, G) G.heal(s, math.floor(ctx.card.v / 2), "vampire_fang") end } },
  berserker_axe = { name = "Топор берсерка", rarity = "epic", unique = true, icon = "it_6_10", desc = "Урон от встречи с монстром снижен на 1 за каждые 3 недостающих здоровья",
    hooks = { beforeDamage = function(s, ctx, n, G)
      if ctx.src == "step" then ctx.amount = ctx.amount - math.floor((s.hero.maxHp - s.hero.hp) / 3) end end } },
  storm_crown = { name = "Корона бурь", rarity = "epic", set = "arcane", icon = "it_2_7", desc = "Каждое умение наносит 2 урона сильнейшему видимому монстру и 1 — остальным",
    hooks = { onPowerUse = function(s, ctx, n, G)
      local b = strongest(s, G); dmgAll(s, G, n)
      if b and s.board[b.r][b.c].v then G.hitEnemy(s, b.r, b.c, n, "item") end end } },
  golden_idol = { name = "Золотой идол", rarity = "epic", unique = true, set = "gold", icon = "it_2_9", desc = "Золото с карт удваивается",
    mods = { goldMult = 1 } },
  titan_belt = { name = "Пояс титана", rarity = "epic", icon = "it_10_3", desc = "+6 к макс. здоровью",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 6) end } },
  soul_jar = { name = "Сосуд душ", rarity = "epic", set = "blood", icon = "it_4_8", desc = "+1 к макс. здоровью за победу над монстром силой 5+",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v >= 5 then G.addMaxHp(s, n) end end } },
  frost_amulet = { name = "Ледяной амулет", rarity = "epic", icon = "it_5_5", desc = "Каждый 3-й ход наносит 1 урона всем видимым монстрам",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.turn % 3 == 2 then dmgAll(s, G, n) end end } },
  blade_dance = { name = "Танец клинков", rarity = "epic", unique = true, set = "blades", icon = "it_8_2", desc = "Клинки бьют дважды",
    mods = { bladeRepeat = 1 } },
  philosopher_stone = { name = "Философский камень", rarity = "rare", icon = "it_3_6", desc = "Зелья здоровья дают 1 маны\nЗелья маны восстанавливают 1 здоровья",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "potion" then G.addMana(s, n, "philosopher")
      elseif ctx.kind == "mana" then G.heal(s, n, "philosopher") end end } },
  toxic_blade = { name = "Отравленный клинок", rarity = "epic", unique = true, set = "venom", icon = "it_8_4", desc = "Клинки наносят дополнительный урон, равный Яду",
    mods = { bladePerPoison = 1 } },
  heavy_plate = { name = "Тяжёлые латы", rarity = "epic", set = "guard", icon = "it_11_8", desc = "+3 к броне от щитов\nУмение дороже на 1",
    mods = { shieldBonus = 3, powerCost = 1 } },
  -- ядра сборок: петли, где одно действие кормит другое
  resonance = { name = "Резонанс", rarity = "epic", set = "arcane", icon = "it_13_7", desc = "Монстр, павший от умения, даёт 1 маны",
    hooks = { onEffectKill = function(s, ctx, n, G) if ctx.src == "power" then G.addMana(s, n, "resonance") end end } },
  mirror_shield = { name = "Зеркальный щит", rarity = "epic", set = "guard", icon = "it_9_5", desc = "Урон, поглощённый бронёй, отражается в сильнейшего видимого монстра",
    hooks = { onArmorAbsorb = function(s, ctx, n, G)
      local b = strongest(s, G); if b then G.hitEnemy(s, b.r, b.c, ctx.amount * n, "item") end end } },
  fortress = { name = "Крепость", rarity = "legendary", unique = true, set = "guard", icon = "it_10_2", desc = "Встреча с монстром ничего не стоит, если брони не меньше его силы",
    mods = { fortress = 1 } },
  soul_forge = { name = "Кузня душ", rarity = "epic", set = "blades", icon = "it_7_10", desc = "Каждая 2-я победа над монстром кладёт впереди клинок",
    hooks = {
      onKill = function(s, ctx, n, G) s.forge = (s.forge or 0) + 1; if s.forge % 2 == 0 then for _ = 1, n do G.spawnBlade(s) end end end,
      onEffectKill = function(s, ctx, n, G) s.forge = (s.forge or 0) + 1; if s.forge % 2 == 0 then for _ = 1, n do G.spawnBlade(s) end end end } },
  gilded_edge = { name = "Позолоченное лезвие", rarity = "epic", set = "gold", icon = "it_8_1", desc = "+1 к урону умений и клинков за каждые 15 золота",
    mods = { gildedEdge = 1 } },
  greed = { name = "Жадность", rarity = "legendary", unique = true, set = "gold", icon = "it_2_0", desc = "Нехватка маны оплачивается золотом: 3 за единицу",
    mods = { goldMana = 1 } },
  shadow_strike = { name = "Удар из тени", rarity = "epic", unique = true, set = "shadow", icon = "it_8_5", desc = "Из Скрытности встреча с монстром не наносит урона",
    mods = { shadowStrike = 1 } },
  assassin_mark = { name = "Метка убийцы", rarity = "epic", set = "shadow", icon = "it_7_11", desc = "Каждая победа над монстром даёт Скрытность на следующий ход",
    -- скрытность включается в конце хода, чтобы действовать весь следующий ход и быть видной на карте героя
    hooks = { onKill = function(s, ctx, n, G) s.markPending = (s.markPending or 0) + n end,
      onTurnEnd = function(s, ctx, n, G)
        if (s.markPending or 0) > 0 then G.addStatus(s, "stealth", s.markPending); s.markPending = 0 end
      end } },
  ancient_tome = { name = "Древний фолиант", rarity = "epic", set = "arcane", icon = "it_12_9", desc = "+2 маны в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, 2 * n, "ancient_tome") end } },
  iron_will = { name = "Железная воля", rarity = "rare", unique = true, icon = "it_9_4", desc = "Невосприимчивость к Бессилию",
    mods = { powerlessImmune = 1 } },
  bone_crown = { name = "Корона костей", rarity = "rare", icon = "it_2_8", desc = "+3 трофея за каждые кости",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "trace" and ctx.card.id == "bones" then G.addTrophies(s, 3 * n, "bone_crown") end end } },
  leech_rune = { name = "Руна кровососа", rarity = "epic", set = "blood", icon = "it_12_12", desc = "Умение восстанавливает 1 здоровья за каждого задетого монстра",
    mods = { powerLeech = 1 } },
  overcharge = { name = "Перегрузка", rarity = "epic", unique = true, set = "arcane", icon = "it_11_3", desc = "+3 к урону умений\nУмение дороже на 2",
    mods = { powerDamage = 3, powerCost = 2 } },
  soul_harvester = { name = "Жнец душ", rarity = "rare", unique = true, icon = "it_13_11", desc = "Монстр, павший от умения или клинка, даёт трофеи как за победу",
    hooks = { onEffectKill = function(s, ctx, n, G) G.addTrophies(s, ctx.v, "soul_harvester") end } },
  ritual_dagger = { name = "Ритуальный кинжал", rarity = "epic", unique = true, icon = "it_8_3", desc = "Умение дешевле на 2\nКаждое умение отнимает 2 здоровья",
    mods = { powerCost = -2 },
    hooks = { onPowerUse = function(s, ctx, n, G) G.loseHpSafe(s, 2, "ritual_dagger") end } },

  -- ===================== Легендарные (legendary) =====================
  snake_heart = { name = "Змеиное сердце", rarity = "legendary", unique = true, set = "venom", icon = "it_0_6", desc = "Яд лечит вместо урона",
    mods = { snakeHeart = 1 } },
  endless_circle = { name = "Бесконечный круг", rarity = "legendary", unique = true, set = "arcane", icon = "it_2_10", desc = "Первое умение на каждом этаже бесплатно",
    mods = { freeFirstPower = 1 } },
  second_wind = { name = "Второе дыхание", rarity = "legendary", unique = true, icon = "it_1_7", desc = "Однажды спасает от смерти и оставляет половину здоровья",
    mods = { secondWind = 1 } },
  pact = { name = "Пакт", rarity = "legendary", unique = true, icon = "it_12_8", desc = "+2 к макс. здоровью за каждое проклятие",
    hooks = {
      onPickup = function(s, ctx, n, G) G.addMaxHp(s, 2 * G.curseCount(s)) end,
      onItemGained = function(s, ctx, n, G) if ctx.def.cursed then G.addMaxHp(s, 2) end end } },
  twin_rune = { name = "Руна близнецов", rarity = "legendary", unique = true, icon = "it_13_12", desc = "Умение срабатывает дважды",
    mods = { powerRepeat = 1 } },
  blood_seal = { name = "Кровавая печать", rarity = "legendary", unique = true, set = "blood", icon = "it_1_3", desc = "Нехватка маны оплачивается здоровьем: 2 за единицу",
    mods = { bloodMana = 1 } },
  dragon_heart = { name = "Сердце дракона", rarity = "legendary", unique = true, set = "blood", icon = "it_3_3", desc = "Полностью восстанавливает здоровье в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.heal(s, s.hero.maxHp, "dragon_heart") end } },
  reaper_scythe = { name = "Коса жнеца", rarity = "legendary", unique = true, icon = "it_6_12", desc = "В конце хода добивает видимых монстров силой до 2",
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
  phylactery = { name = "Филактерия", rarity = "legendary", unique = true, icon = "it_0_9", desc = "+1 к макс. здоровью за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addMaxHp(s, 1) end } },
  storm_eye = { name = "Око бури", rarity = "legendary", unique = true, set = "arcane", icon = "it_3_4", desc = "Победа над монстром наносит 2 урона соседним монстрам",
    hooks = { onKill = function(s, ctx, n, G) if ctx.col then G.damageAdjacent(s, ctx.col, 2, "storm_eye") end end } },

  -- ===================== Проклятия =====================
  rusty_chain = { name = "Ржавая цепь", rarity = "common", cursed = true, icon = "it_0_4", desc = "Отнимает 2 здоровья в начале этажа (не ниже 1)",
    hooks = { onLevelStart = function(s, ctx, n, G) G.loseHpSafe(s, 2 * n, "rusty_chain") end } },
  fog_eye = { name = "Глаз в тумане", rarity = "common", cursed = true, icon = "it_5_7", desc = "−1 видимый ряд",
    mods = { visibleRows = -1 } },
  whisper = { name = "Шёпот", rarity = "common", cursed = true, unique = true, icon = "it_11_11", desc = "+1 к урону ударов мимо",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" then ctx.amount = ctx.amount + 1 end end } },
  hive = { name = "Улей", rarity = "common", cursed = true, icon = "it_13_6", desc = "Монстров на этажах больше",
    mods = { enemyWeight = 30 } },
  holey_pocket = { name = "Дырявый карман", rarity = "common", cursed = true, icon = "it_6_2", desc = "−2 золота с каждой карты золота",
    mods = { goldBonus = -2 } },
  cracked_flask = { name = "Треснувшая фляга", rarity = "common", cursed = true, icon = "it_5_11", desc = "−2 к лечению от зелий здоровья",
    mods = { potionBonus = -2 } },
  dull_edge = { name = "Тупое лезвие", rarity = "common", cursed = true, icon = "it_7_1", desc = "−2 к урону клинков",
    mods = { bladeBonus = -2 } },
  leaden_heart = { name = "Свинцовое сердце", rarity = "common", cursed = true, icon = "it_5_6", desc = "Умение дороже на 1",
    mods = { powerCost = 1 } },
  bleeding = { name = "Кровотечение", rarity = "common", cursed = true, icon = "it_13_5", desc = "Каждый 4-й ход отнимает 1 здоровья (не ниже 1)",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.turn % 4 == 0 then G.loseHpSafe(s, n, "bleeding") end end } },
  brittle_bones = { name = "Ломкие кости", rarity = "common", cursed = true, icon = "it_10_11", desc = "−1 к броне от щитов",
    mods = { shieldBonus = -1 } },
}

-- Наборы: бонусы складываются (на 4 предметах действуют оба)
I.setOrder = { "blood", "guard", "blades", "arcane", "venom", "gold" }
I.sets = {
  blood = { name = "Кровь", bonuses = {
    { need = 2, desc = "+1 к любому лечению", mods = { healBonus = 1 } },
    { need = 4, desc = "Каждая победа над монстром восстанавливает 2 здоровья", hooks = { onKill = function(s, ctx, n, G) G.heal(s, 2, "set_blood") end } },
  } },
  guard = { name = "Страж", bonuses = {
    { need = 2, desc = "+1 к броне от щитов", mods = { shieldBonus = 1 } },
    { need = 4, desc = "Монстр, бьющий мимо, слабеет на 2", hooks = { beforeEnemyAttack = function(s, ctx, n, G) ctx.card.v = ctx.card.v - 2 end } },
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
  gold = { name = "Торговец", bonuses = {
    { need = 2, desc = "+1 золота с каждой карты золота", mods = { goldBonus = 1 } },
    { need = 4, desc = "Цены у Торговца и в сундуках ниже на 30%", mods = { discount = 1 } },
  } },
}

I.rarityWeights = { common = 58, rare = 27, epic = 11, legendary = 4 }

return I
