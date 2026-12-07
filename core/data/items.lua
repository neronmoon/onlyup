-- Предметы: пассивки. hooks вызываются ядром, mods суммируются по количеству копий.
-- hook(s, ctx, n, G) где n — число копий, G — модуль game (помощники).
local I = {}

local function visibleEnemiesDamage(s, G, amount)
  G.damageVisibleEnemies(s, amount, "item")
end

I.list = {
  -- ===== Common =====
  apple = { name = "Яблоко", rarity = "common", desc = "В начале уровня +4 HP.",
    hooks = { onLevelStart = function(s, ctx, n, G) G.heal(s, 4 * n, "apple") end } },
  rivets = { name = "Заклёпки", rarity = "common", desc = "Щиты дают +1.",
    mods = { shieldBonus = 1 } },
  soft_boots = { name = "Мягкие сапоги", rarity = "common", desc = "В начале уровня Скрытность +1.",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addStatus(s, "stealth", n) end } },
  candle = { name = "Огарок", rarity = "common", desc = "Зелья маны дают +1.",
    mods = { manaBonus = 1 } },
  whetstone = { name = "Точильный камень", rarity = "common", desc = "Клинки бьют на +1.",
    mods = { bladeBonus = 1 } },
  antidote_root = { name = "Корень-противоядие", rarity = "common", desc = "Яд спадает на 1 быстрее.",
    mods = { poisonDecay = 1 } },
  lucky_coin = { name = "Счастливая монета", rarity = "common", desc = "Золото даёт +1.",
    mods = { goldBonus = 1 } },
  thick_skin = { name = "Толстая кожа", rarity = "common", desc = "+3 к макс. HP.",
    hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 3) end } },
  herbs = { name = "Травяной сбор", rarity = "common", desc = "Зелья лечат на +1.",
    mods = { potionBonus = 1 } },

  -- ===== Rare =====
  venom_tithe = { name = "Десятина яда", rarity = "rare", desc = "Получая Яд, +2 золота.",
    hooks = { onStatusGained = function(s, ctx, n, G)
      if ctx.status == "poison" then G.addGold(s, 2 * n, "venom_tithe") end end } },
  anvil = { name = "Наковальня", rarity = "rare", unique = true, desc = "Щиты суммируются (до 2× значения щита).",
    mods = { anvil = 1 } },
  dusk_cloak = { name = "Плащ сумерек", rarity = "rare", unique = true, desc = "Пока брони 0, враги не атакуют.",
    mods = { duskCloak = 1 } },
  echo = { name = "Эхо", rarity = "rare", desc = "После умения 1 урон всем видимым врагам.",
    hooks = { onPowerUse = function(s, ctx, n, G) visibleEnemiesDamage(s, G, n) end } },
  chain_lightning = { name = "Цепная молния", rarity = "rare", desc = "Зелье маны бьёт соседних врагов на 2.",
    hooks = { onPickCard = function(s, ctx, n, G)
      if ctx.kind == "mana" then G.damageAdjacent(s, ctx.col, 2 * n, "chain_lightning") end end } },
  dragon_liver = { name = "Печень дракона", rarity = "rare", desc = "Сердца дают +1 макс. HP сверху.",
    mods = { heartBonus = 1 } },
  bone_ward = { name = "Костяной оберег", rarity = "rare", desc = "Убив врага ударом, +1 брони.",
    hooks = { onKill = function(s, ctx, n, G) G.addArmor(s, n, "bone_ward") end } },
  blood_trophy = { name = "Кровавый трофей", rarity = "rare", desc = "Убив врага, +1 HP.",
    hooks = { onKill = function(s, ctx, n, G) G.heal(s, n, "blood_trophy") end } },
  acid_blood = { name = "Кислотная кровь", rarity = "rare", desc = "При Яде ≥3 атакующий враг слабеет на 3.",
    hooks = { beforeEnemyAttack = function(s, ctx, n, G)
      if s.hero.st.poison >= 3 then ctx.card.v = ctx.card.v - 3 * n end end } },
  sin_price = { name = "Цена греха", rarity = "rare", desc = "Умение дешевле на 1 за каждое проклятие.",
    mods = { powerCostPerCurse = -1 } },
  black_candle = { name = "Чёрная свеча", rarity = "rare", desc = "Клинки +1 за каждое проклятие.",
    mods = { bladePerCurse = 1 } },

  -- ===== Legendary =====
  snake_heart = { name = "Змеиное сердце", rarity = "legendary", unique = true, desc = "Яд лечит вместо урона.",
    mods = { snakeHeart = 1 } },
  living_armor = { name = "Живой доспех", rarity = "legendary", desc = "Ход без урона: +1 брони.",
    hooks = { onTurnEnd = function(s, ctx, n, G)
      if not s.tookDamage then G.addArmor(s, n, "living_armor") end end } },
  endless_circle = { name = "Бесконечный круг", rarity = "legendary", unique = true, desc = "Первое умение на уровне бесплатно.",
    mods = { freeFirstPower = 1 } },
  meteor = { name = "Метеорит", rarity = "legendary", desc = "В начале уровня видимые враги −2.",
    hooks = { onLevelStart = function(s, ctx, n, G) visibleEnemiesDamage(s, G, 2 * n) end } },
  second_wind = { name = "Второе дыхание", rarity = "legendary", unique = true, desc = "Один раз переживи смерть с 50% HP.",
    mods = { secondWind = 1 } },
  pact = { name = "Пакт", rarity = "legendary", unique = true, desc = "+2 макс. HP за каждое проклятие.",
    hooks = {
      onPickup = function(s, ctx, n, G) G.addMaxHp(s, 2 * G.curseCount(s)) end,
      onItemGained = function(s, ctx, n, G) if ctx.def.cursed then G.addMaxHp(s, 2) end end } },

  -- ===== Cursed =====
  rusty_chain = { name = "Ржавая цепь", rarity = "common", cursed = true, desc = "В начале уровня −2 HP (не ниже 1).",
    hooks = { onLevelStart = function(s, ctx, n, G) G.loseHpSafe(s, 2 * n, "rusty_chain") end } },
  fog_eye = { name = "Глаз в тумане", rarity = "common", cursed = true, desc = "Видно на 1 ряд меньше.",
    mods = { visibleRows = -1 } },
  whisper = { name = "Шёпот", rarity = "common", cursed = true, unique = true, desc = "Все враги бьют веером.",
    mods = { globalFan = 1 } },
  hive = { name = "Улей", rarity = "common", cursed = true, desc = "Врагов на уровнях больше.",
    mods = { enemyWeight = 12 } },
  holey_pocket = { name = "Дырявый карман", rarity = "common", cursed = true, desc = "Золото даёт −1.",
    mods = { goldBonus = -1 } },
}

I.rarityWeights = { common = 70, rare = 24, legendary = 6 }

return I
