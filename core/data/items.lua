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
  apple = { name = "Яблоко", rarity = "common", set = "blood", desc = "+4 к здоровью в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.heal(s, 4 * n, "apple") end } },
  bread = { name = "Чёрствый хлеб", rarity = "common", set = "blood", icon = "sk_6_1", desc = "+1 к здоровью за каждые 4 хода",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.turn % 4 == 3 then G.heal(s, n, "bread") end end } },
  rivets = { name = "Заклёпки", rarity = "common", set = "guard", desc = "Щиты: +1 к броне",
    mods = { shieldBonus = 1 } },
  iron_ring = { name = "Железное кольцо", rarity = "common", set = "guard", icon = "px_ring", desc = "+1 к броне в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, n, "iron_ring") end } },
  soft_boots = { name = "Мягкие сапоги", rarity = "common", desc = "Скрытность +1 в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "stealth", n) end } },
  candle = { name = "Огарок", rarity = "common", set = "arcane", desc = "Зелья маны: +1 маны",
    mods = { manaBonus = 1 } },
  mana_shard = { name = "Осколок маны", rarity = "common", set = "arcane", icon = "sk_1_4", desc = "+1 маны в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, n, "mana_shard") end } },
  whetstone = { name = "Точильный камень", rarity = "common", set = "blades", desc = "Клинки: +1 к урону",
    mods = { bladeBonus = 1 } },
  throwing_knife = { name = "Метательный нож", rarity = "common", set = "blades", icon = "weapon_throwing_axe", desc = "В начале этажа: 1 урона всем видимым монстрам",
    hooks = { onLevelStart = function(s, ctx, n, G) dmgAll(s, G, n) end } },
  antidote_root = { name = "Корень-противоядие", rarity = "common", desc = "Яд слабеет на 1 быстрее",
    mods = { poisonDecay = 1 } },
  salt = { name = "Соль", rarity = "common", icon = "sk_6_3", desc = "Получаемый Яд −1",
    mods = { poisonIn = -1 } },
  torch = { name = "Факел", rarity = "common", icon = "sk_7_5", desc = "Слепота слабеет на 1 быстрее",
    mods = { blindDecay = 1 } },
  wax_seal = { name = "Восковая печать", rarity = "common", icon = "sk_7_1", desc = "Бессилие слабеет на 1 быстрее",
    mods = { powerlessDecay = 1 } },
  lucky_coin = { name = "Счастливая монета", rarity = "common", set = "gold", desc = "Золото с карт: +1",
    mods = { goldBonus = 1 } },
  coin_purse = { name = "Кошель", rarity = "common", set = "gold", icon = "px_bag", desc = "+3 золота в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addGold(s, 3 * n, "coin_purse") end } },
  piggy = { name = "Копилка", rarity = "common", set = "gold", icon = "coin", desc = "+1 золота за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addGold(s, n, "piggy") end } },
  thick_skin = { name = "Толстая кожа", rarity = "common", desc = "+3 к макс. здоровью",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 3) end } },
  herbs = { name = "Травяной сбор", rarity = "common", set = "blood", desc = "Зелья здоровья: +1 к лечению",
    mods = { potionBonus = 1 } },
  bandage = { name = "Бинты", rarity = "common", icon = "sk_6_0", desc = "Щиты: +1 к здоровью",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "shield" then G.heal(s, n, "bandage") end end } },
  flask_belt = { name = "Пояс с флягами", rarity = "common", icon = "flask_blue", desc = "Зелья маны: +1 к здоровью",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "mana" then G.heal(s, n, "flask_belt") end end } },
  spoon = { name = "Ложка алхимика", rarity = "common", icon = "flask_yellow", desc = "Зелья здоровья: +1 маны",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "potion" then G.addMana(s, n, "spoon") end end } },
  copper_bell = { name = "Медный колокольчик", rarity = "common", set = "gold", icon = "sk_6_4", desc = "Сердца: +3 золота",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "heart" then G.addGold(s, 3 * n, "copper_bell") end end } },
  flint = { name = "Кремень", rarity = "common", set = "blades", icon = "sk_2_6", desc = "Клинки: +1 к броне",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "blade" then G.addArmor(s, n, "flint") end end } },
  rabbit_foot = { name = "Заячья лапка", rarity = "common", icon = "sk_0_7", desc = "+1 трофей за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addTrophies(s, n, "rabbit_foot") end } },
  quiver = { name = "Колчан", rarity = "common", set = "guard", icon = "weapon_arrow", desc = "Победа над монстром силой до 3: +1 к броне",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v <= 3 then G.addArmor(s, n, "quiver") end end } },
  old_map = { name = "Старая карта", rarity = "common", icon = "sk_7_3", desc = "Урон от ловушек −1",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "trap" then ctx.amount = ctx.amount - n end end } },
  venom_tithe = { name = "Десятина яда", rarity = "common", set = "venom", desc = "+2 золота при получении Яда",
    hooks = { onStatusGained = function(s, ctx, n, G) if ctx.status == "poison" then G.addGold(s, 2 * n, "venom_tithe") end end } },
  leather_cap = { name = "Кожаный шлем", rarity = "common", icon = "sk_7_2", desc = "+2 к макс. здоровью, +1 к броне",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 2); G.addArmor(s, 1, "leather_cap") end } },

  -- ===================== Синие (rare) =====================
  crystal_ball = { name = "Хрустальный шар", rarity = "rare", unique = true, icon = "sk_1_2", desc = "Виден на 1 ряд больше",
    mods = { visibleRows = 1 } },
  dragon_liver = { name = "Печень дракона", rarity = "rare", set = "blood", desc = "Сердца: ещё +1 к макс. здоровью",
    mods = { heartBonus = 1 } },
  bone_ward = { name = "Костяной оберег", rarity = "rare", set = "guard", desc = "+1 к броне за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addArmor(s, n, "bone_ward") end } },
  blood_trophy = { name = "Кровавый трофей", rarity = "rare", set = "blood", desc = "+1 к здоровью за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.heal(s, n, "blood_trophy") end } },
  acid_blood = { name = "Кислотная кровь", rarity = "rare", set = "venom", desc = "При Яде 3+: ударивший монстр слабеет на 3",
    hooks = { beforeEnemyAttack = function(s, ctx, n, G)
      if s.hero.st.poison >= 3 then ctx.card.v = ctx.card.v - 3 * n end end } },
  sin_price = { name = "Цена греха", rarity = "rare", desc = "Умение дешевле на 1 за каждое проклятие",
    mods = { powerCostPerCurse = -1 } },
  black_candle = { name = "Чёрная свеча", rarity = "rare", set = "blades", desc = "Клинки: +1 к урону за каждое проклятие",
    mods = { bladePerCurse = 1 } },
  echo = { name = "Эхо", rarity = "rare", set = "arcane", desc = "После умения: 1 урона всем видимым монстрам",
    hooks = { onPowerUse = function(s, ctx, n, G) dmgAll(s, G, n) end } },
  chain_lightning = { name = "Цепная молния", rarity = "rare", set = "arcane", desc = "Зелье маны: 2 урона соседним монстрам",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "mana" then G.damageAdjacent(s, ctx.col, 2 * n, "chain_lightning") end end } },
  war_drum = { name = "Боевой барабан", rarity = "rare", set = "arcane", icon = "sk_5_7", desc = "+1 маны за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addMana(s, n, "war_drum") end } },
  spiked_armor = { name = "Шипастый доспех", rarity = "rare", set = "guard", icon = "sk_5_5", desc = "Ударивший монстр слабеет на 1 перед ударом",
    hooks = { beforeEnemyAttack = function(s, ctx, n, G) ctx.card.v = ctx.card.v - n end } },
  mercenary_scales = { name = "Весы наёмника", rarity = "rare", set = "gold", icon = "sk_6_6", desc = "Победа над монстром: золото, половина его силы",
    hooks = { onKill = function(s, ctx, n, G) G.addGold(s, math.ceil(ctx.card.v / 2) * n, "scales") end } },
  venom_shell = { name = "Ядовитый панцирь", rarity = "rare", unique = true, set = "venom", icon = "sk_0_3", desc = "Встреча с монстром: урон меньше на величину Яда",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "step" then ctx.amount = ctx.amount - s.hero.st.poison end end } },
  tracker_cloak = { name = "Плащ следопыта", rarity = "rare", unique = true, icon = "sk_6_2", desc = "Следы и лужи дают 3 золота вместо эффекта",
    mods = { traceGold = 1 } },
  abundance_cup = { name = "Чаша изобилия", rarity = "rare", unique = true, set = "blood", icon = "sk_6_5", desc = "Лечение сверх максимума становится бронёй",
    mods = { overheal = 1 } },
  iron_skin = { name = "Железная кожа", rarity = "rare", set = "guard", icon = "sk_1_6", desc = "Удары монстров мимо: −1 к урону",
    hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" then ctx.amount = ctx.amount - n end end } },
  guardian_amulet = { name = "Амулет стража", rarity = "rare", set = "guard", icon = "sk_5_6", desc = "Защита +2 в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "guard", 2 * n) end } },
  shadow_hood = { name = "Капюшон теней", rarity = "rare", set = "arcane", icon = "px_cloak", desc = "После умения: Скрытность +1",
    hooks = { onPowerUse = function(s, ctx, n, G) G.addStatus(s, "stealth", n) end } },
  focus_lens = { name = "Линза фокуса", rarity = "rare", set = "arcane", icon = "sk_1_1", desc = "Урон умений +1",
    mods = { powerDamage = 1 } },
  conduit = { name = "Проводник", rarity = "rare", icon = "sk_1_7", desc = "После умения: +2 к броне",
    hooks = { onPowerUse = function(s, ctx, n, G) G.addArmor(s, 2 * n, "conduit") end } },
  mana_battery = { name = "Батарея маны", rarity = "rare", set = "arcane", icon = "flask_big_blue", desc = "После умения: +1 маны",
    hooks = { onPowerUse = function(s, ctx, n, G) G.addMana(s, n, "mana_battery") end } },
  hungry_blade = { name = "Голодный клинок", rarity = "rare", set = "blades", icon = "sk_4_2", desc = "Монстр пал от умения или клинка: +1 к здоровью",
    hooks = { onEffectKill = function(s, ctx, n, G) G.heal(s, n, "hungry_blade") end } },
  hunter_bow = { name = "Лук охотника", rarity = "rare", set = "blades", icon = "weapon_bow", desc = "В начале этажа: 3 урона сильнейшему видимому монстру",
    hooks = { onLevelStart = function(s, ctx, n, G)
      local b = strongest(s, G); if b then G.hitEnemy(s, b.r, b.c, 3 * n, "item") end end } },
  thorn_ring = { name = "Кольцо шипов", rarity = "rare", icon = "sk_2_7", desc = "Получен урон: 1 урона всем видимым монстрам",
    hooks = { onDamageTaken = function(s, ctx, n, G) dmgAll(s, G, n) end } },
  lantern = { name = "Фонарь", rarity = "rare", unique = true, icon = "px_candle", desc = "Слепота не действует",
    mods = { blindImmune = 1 } },
  spare_armor = { name = "Запасной доспех", rarity = "rare", set = "guard", icon = "px_shield", desc = "Конец хода без брони: +1 к броне",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.armor == 0 then G.addArmor(s, n, "spare_armor") end end } },
  viper_cloak = { name = "Плащ гадюки", rarity = "rare", set = "venom", icon = "sk_0_6", desc = "При Яде: +1 к броне в конце хода",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.st.poison > 0 then G.addArmor(s, n, "viper_cloak") end end } },
  miner_pick = { name = "Кирка рудокопа", rarity = "rare", set = "gold", icon = "sk_7_7", desc = "Победа над монстром силой 6+: +4 золота",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v >= 6 then G.addGold(s, 4 * n, "miner_pick") end end } },

  -- ===================== Фиолетовые (epic) =====================
  anvil = { name = "Наковальня", rarity = "epic", unique = true, set = "guard", desc = "Щиты прибавляют броню, а не заменяют (до 2× щита)",
    mods = { anvil = 1 } },
  dusk_cloak = { name = "Плащ сумерек", rarity = "epic", unique = true, desc = "Монстры не бьют, пока брони нет",
    mods = { duskCloak = 1 } },
  living_armor = { name = "Живой доспех", rarity = "epic", set = "guard", desc = "+1 к броне за ход без урона",
    hooks = { onTurnEnd = function(s, ctx, n, G)
      if not s.tookDamage then G.addArmor(s, n, "living_armor") end end } },
  meteor = { name = "Метеорит", rarity = "epic", desc = "В начале этажа: 2 урона всем видимым монстрам",
    hooks = { onLevelStart = function(s, ctx, n, G) dmgAll(s, G, 2 * n) end } },
  vampire_fang = { name = "Клык вампира", rarity = "epic", unique = true, set = "blood", icon = "sk_3_6", desc = "Победа над монстром: здоровье, половина его силы. −4 к макс. здоровью",
    hooks = {
      onPickup = function(s, ctx, n, G) G.loseMaxHp(s, 4) end,
      onKill = function(s, ctx, n, G) G.heal(s, math.floor(ctx.card.v / 2), "vampire_fang") end } },
  berserker_axe = { name = "Топор берсерка", rarity = "epic", unique = true, icon = "weapon_double_axe", desc = "Встреча с монстром: −1 к урону за каждые 3 недостающих здоровья",
    hooks = { beforeDamage = function(s, ctx, n, G)
      if ctx.src == "step" then ctx.amount = ctx.amount - math.floor((s.hero.maxHp - s.hero.hp) / 3) end end } },
  storm_crown = { name = "Корона бурь", rarity = "epic", set = "arcane", icon = "sk_1_3", desc = "После умения: 2 урона всем видимым монстрам",
    hooks = { onPowerUse = function(s, ctx, n, G) dmgAll(s, G, 2 * n) end } },
  golden_idol = { name = "Золотой идол", rarity = "epic", unique = true, set = "gold", icon = "weapon_golden_sword", desc = "Золото с карт удваивается",
    mods = { goldMult = 1 } },
  titan_belt = { name = "Пояс титана", rarity = "epic", icon = "sk_7_0", desc = "+6 к макс. здоровью",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 6) end } },
  soul_jar = { name = "Сосуд душ", rarity = "epic", set = "blood", icon = "sk_3_5", desc = "Победа над монстром силой 5+: +1 к макс. здоровью",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v >= 5 then G.addMaxHp(s, n) end end } },
  frost_amulet = { name = "Ледяной амулет", rarity = "epic", icon = "sk_1_0", desc = "Каждый 2-й ход: 1 урона всем видимым монстрам",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.turn % 2 == 1 then dmgAll(s, G, n) end end } },
  blade_dance = { name = "Танец клинков", rarity = "epic", unique = true, set = "blades", icon = "sk_3_2", desc = "Клинки бьют дважды",
    mods = { bladeRepeat = 1 } },
  philosopher_stone = { name = "Философский камень", rarity = "epic", icon = "sk_2_3", desc = "Зелья здоровья: +2 маны. Зелья маны: +2 к здоровью",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "potion" then G.addMana(s, 2 * n, "philosopher")
      elseif ctx.kind == "mana" then G.heal(s, 2 * n, "philosopher") end end } },
  toxic_blade = { name = "Отравленный клинок", rarity = "epic", unique = true, set = "venom", icon = "sk_4_3", desc = "Клинки: + урон, равный Яду",
    mods = { bladePerPoison = 1 } },
  heavy_plate = { name = "Тяжёлые латы", rarity = "epic", set = "guard", icon = "px_gold_shield", desc = "Щиты: +3 к броне. Умение дороже на 1",
    mods = { shieldBonus = 3, powerCost = 1 } },
  assassin_mark = { name = "Метка убийцы", rarity = "epic", icon = "sk_3_4", desc = "Победа над монстром: Скрытность +1",
    hooks = { onKill = function(s, ctx, n, G) G.addStatus(s, "stealth", n) end } },
  ancient_tome = { name = "Древний фолиант", rarity = "epic", set = "arcane", icon = "sk_5_0", desc = "+3 маны в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, 3 * n, "ancient_tome") end } },
  iron_will = { name = "Железная воля", rarity = "epic", unique = true, icon = "sk_4_7", desc = "Бессилие не действует",
    mods = { powerlessImmune = 1 } },
  bone_crown = { name = "Корона костей", rarity = "epic", icon = "skull", desc = "Кости дают +3 трофея",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "trace" and ctx.card.id == "bones" then G.addTrophies(s, 3 * n, "bone_crown") end end } },
  leech_rune = { name = "Руна кровососа", rarity = "epic", set = "blood", icon = "sk_3_0", desc = "Умение лечит на 1 за каждого задетого монстра",
    mods = { powerLeech = 1 } },
  overcharge = { name = "Перегрузка", rarity = "epic", unique = true, set = "arcane", icon = "sk_2_5", desc = "Урон умений +3. Умение дороже на 2",
    mods = { powerDamage = 3, powerCost = 2 } },
  soul_harvester = { name = "Жнец душ", rarity = "epic", unique = true, icon = "sk_3_1", desc = "Монстр пал от умения или клинка: трофеи, как за победу",
    hooks = { onEffectKill = function(s, ctx, n, G) G.addTrophies(s, ctx.v, "soul_harvester") end } },
  ritual_dagger = { name = "Ритуальный кинжал", rarity = "epic", unique = true, icon = "weapon_red_gem_sword", desc = "Умение дешевле на 2, но стоит 2 здоровья",
    mods = { powerCost = -2 },
    hooks = { onPowerUse = function(s, ctx, n, G) G.loseHpSafe(s, 2, "ritual_dagger") end } },

  -- ===================== Легендарные (legendary) =====================
  snake_heart = { name = "Змеиное сердце", rarity = "legendary", unique = true, set = "venom", desc = "Яд лечит вместо урона",
    mods = { snakeHeart = 1 } },
  endless_circle = { name = "Бесконечный круг", rarity = "legendary", unique = true, set = "arcane", desc = "Первое умение на этаже бесплатно",
    mods = { freeFirstPower = 1 } },
  second_wind = { name = "Второе дыхание", rarity = "legendary", unique = true, desc = "Один раз спасает от смерти, оставляя 50% здоровья",
    mods = { secondWind = 1 } },
  pact = { name = "Пакт", rarity = "legendary", unique = true, desc = "+2 к макс. здоровью за каждое проклятие",
    hooks = {
      onPickup = function(s, ctx, n, G) G.addMaxHp(s, 2 * G.curseCount(s)) end,
      onItemGained = function(s, ctx, n, G) if ctx.def.cursed then G.addMaxHp(s, 2) end end } },
  twin_rune = { name = "Руна близнецов", rarity = "legendary", unique = true, icon = "sk_6_7", desc = "Умение срабатывает дважды",
    mods = { powerRepeat = 1 } },
  blood_seal = { name = "Кровавая печать", rarity = "legendary", unique = true, set = "blood", icon = "sk_2_0", desc = "Не хватает маны — умение оплачивается здоровьем, 2 за единицу",
    mods = { bloodMana = 1 } },
  dragon_heart = { name = "Сердце дракона", rarity = "legendary", unique = true, set = "blood", icon = "ui_heart_full", desc = "Полное лечение в начале этажа",
    hooks = { onLevelStart = function(s, ctx, n, G) G.heal(s, s.hero.maxHp, "dragon_heart") end } },
  reaper_scythe = { name = "Коса жнеца", rarity = "legendary", unique = true, icon = "sk_4_6", desc = "Конец хода: видимые монстры силой до 2 падают",
    hooks = { onTurnEnd = function(s, ctx, n, G)
      local t = {}
      G.forVisibleEnemies(s, function(card, r, c) if card.v <= 2 then t[#t + 1] = { r, c, card.v } end end)
      for _, x in ipairs(t) do G.hitEnemy(s, x[1], x[2], x[3], "item") end end } },
  aegis = { name = "Эгида", rarity = "legendary", unique = true, set = "guard", icon = "sk_1_2", desc = "Первый удар на этаже не наносит урона",
    hooks = {
      onLevelStart = function(s, ctx, n, G) s.flags.aegisUsed = false end,
      beforeDamage = function(s, ctx, n, G)
        if not s.flags.aegisUsed and ctx.amount > 0 and ctx.src ~= "poison" then s.flags.aegisUsed = true; ctx.amount = 0 end end } },
  midas_hand = { name = "Рука Мидаса", rarity = "legendary", unique = true, set = "gold", icon = "sk_6_0", desc = "Победа над монстром: золото, равное его силе",
    hooks = { onKill = function(s, ctx, n, G) G.addGold(s, ctx.card.v, "midas_hand") end } },
  phylactery = { name = "Филактерия", rarity = "legendary", unique = true, icon = "sk_3_3", desc = "+1 к макс. здоровью за каждую победу над монстром",
    hooks = { onKill = function(s, ctx, n, G) G.addMaxHp(s, 1) end } },
  storm_eye = { name = "Око бури", rarity = "legendary", unique = true, set = "arcane", icon = "sk_1_5", desc = "Победа над монстром: 2 урона соседним монстрам",
    hooks = { onKill = function(s, ctx, n, G) if ctx.col then G.damageAdjacent(s, ctx.col, 2, "storm_eye") end end } },

  -- ===================== Проклятия =====================
  rusty_chain = { name = "Ржавая цепь", rarity = "common", cursed = true, desc = "−2 здоровья в начале этажа (не ниже 1)",
    hooks = { onLevelStart = function(s, ctx, n, G) G.loseHpSafe(s, 2 * n, "rusty_chain") end } },
  fog_eye = { name = "Глаз в тумане", rarity = "common", cursed = true, desc = "Виден на 1 ряд меньше",
    mods = { visibleRows = -1 } },
  whisper = { name = "Шёпот", rarity = "common", cursed = true, unique = true, desc = "Все монстры бьют прямо и наискосок",
    mods = { globalFan = 1 } },
  hive = { name = "Улей", rarity = "common", cursed = true, desc = "Монстров на этажах больше",
    mods = { enemyWeight = 12 } },
  holey_pocket = { name = "Дырявый карман", rarity = "common", cursed = true, desc = "Золото с карт: −1",
    mods = { goldBonus = -1 } },
  cracked_flask = { name = "Треснувшая фляга", rarity = "common", cursed = true, icon = "flask_red", desc = "Зелья здоровья: −1 к лечению",
    mods = { potionBonus = -1 } },
  dull_edge = { name = "Тупое лезвие", rarity = "common", cursed = true, icon = "weapon_rusty_sword", desc = "Клинки: −1 к урону",
    mods = { bladeBonus = -1 } },
  leaden_heart = { name = "Свинцовое сердце", rarity = "common", cursed = true, icon = "ui_heart_empty", desc = "Умение дороже на 1",
    mods = { powerCost = 1 } },
  bleeding = { name = "Кровотечение", rarity = "common", cursed = true, icon = "sk_4_2", desc = "Каждый 4-й ход: −1 здоровья (не ниже 1)",
    hooks = { onTurnEnd = function(s, ctx, n, G) if s.turn % 4 == 0 then G.loseHpSafe(s, n, "bleeding") end end } },
  brittle_bones = { name = "Ломкие кости", rarity = "common", cursed = true, icon = "skull", desc = "Щиты: −1 к броне",
    mods = { shieldBonus = -1 } },
}

-- Наборы: бонусы складываются (на 4 предметах действуют оба)
I.setOrder = { "blood", "guard", "blades", "arcane", "venom", "gold" }
I.sets = {
  blood = { name = "Кровь", bonuses = {
    { need = 2, desc = "Любое лечение +1", mods = { healBonus = 1 } },
    { need = 4, desc = "Победа над монстром: +2 к здоровью", hooks = { onKill = function(s, ctx, n, G) G.heal(s, 2, "set_blood") end } },
  } },
  guard = { name = "Страж", bonuses = {
    { need = 2, desc = "Щиты: +1 к броне", mods = { shieldBonus = 1 } },
    { need = 4, desc = "Ударивший монстр слабеет на 2", hooks = { beforeEnemyAttack = function(s, ctx, n, G) ctx.card.v = ctx.card.v - 2 end } },
  } },
  blades = { name = "Клинки", bonuses = {
    { need = 2, desc = "Клинки: +1 к урону", mods = { bladeBonus = 1 } },
    { need = 4, desc = "Клинки бьют ещё раз", mods = { bladeRepeat = 1 } },
  } },
  arcane = { name = "Магия", bonuses = {
    { need = 2, desc = "Умение дешевле на 1", mods = { powerCost = -1 } },
    { need = 4, desc = "Урон умений +2", mods = { powerDamage = 2 } },
  } },
  venom = { name = "Яд", bonuses = {
    { need = 2, desc = "При Яде: +1 к броне в конце хода", hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.st.poison > 0 then G.addArmor(s, 1, "set_venom") end end } },
    { need = 4, desc = "При Яде: 1 урона всем видимым монстрам в конце хода", hooks = { onTurnEnd = function(s, ctx, n, G) if s.hero.st.poison > 0 then G.damageVisibleEnemies(s, 1, "set_venom") end end } },
  } },
  gold = { name = "Торговец", bonuses = {
    { need = 2, desc = "Золото с карт: +1", mods = { goldBonus = 1 } },
    { need = 4, desc = "Цены у Торговца и в сундуках −30%", mods = { discount = 1 } },
  } },
}

I.rarityWeights = { common = 58, rare = 27, epic = 11, legendary = 4 }

return I
