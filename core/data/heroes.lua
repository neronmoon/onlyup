local H = {}

-- Умения: apply(s, G) -> true если сработало
H.powers = {
  spark = { name = "Искра", cost = 4, tip = "Добивает слабых и ослабляет сильных. Сильнее всего против толпы монстров.", desc = "2 урона всем видимым монстрам",
    apply = function(s, G) G.damageVisibleEnemies(s, 2, "power") return true end },
  whirl = { name = "Вихрь", cost = 4, tip = "Спасает, когда впереди одни монстры: карты перемешиваются, может открыться проход.", desc = "Перемешивает видимые карты, кроме босса",
    apply = function(s, G) G.shuffleVisible(s) return true end },
  stance = { name = "Стойка", cost = 6, tip = "Перед толпой монстров даёт огромную броню, чтобы пройти сквозь неё.", desc = "Броня: 2 за каждого видимого монстра",
    apply = function(s, G)
      local v = 2 * G.countVisibleEnemies(s)
      if v > s.hero.armor then G.addArmor(s, v - s.hero.armor, "power") end
      return true end },
  miasma = { name = "Миазмы", cost = 3, tip = "Дешёвое и частое. Яд себе — плюс для предметов Отравительницы.", desc = "Видимые монстры −1 к силе, герою Яд +2",
    apply = function(s, G) G.damageVisibleEnemies(s, 1, "power") G.addStatus(s, "poison", 2) return true end },
  raise_dead = { name = "Поднять мертвеца", cost = 3, tip = "Убирает монстра с пути и превращает его силу в броню.", desc = "Слабейший видимый монстр падает. Броня: его сила + 2",
    apply = function(s, G)
      local best
      G.forVisibleEnemies(s, function(card, r, c)
        if not best or card.v < best.v then best = { v = card.v, r = r, c = c } end
      end)
      if not best then return false end
      G.hitEnemy(s, best.r, best.c, best.v, "power")
      s.hero.trophies = s.hero.trophies + best.v
      G.emit(s, { t = "trophy", n = best.v })
      G.addArmor(s, best.v + 2, "power")
      return true end },
  harvest = { name = "Жатва душ", cost = 2, tip = "Лечение за трофеи: трофеи копятся с каждого убийства.", desc = "Тратит до 10 трофеев: +1 к здоровью за каждые 2",
    apply = function(s, G)
      local t = math.min(10, s.hero.trophies)
      if t < 2 then return false end
      local heal = math.floor(t / 2)
      s.hero.trophies = s.hero.trophies - heal * 2
      G.emit(s, { t = "spend", cur = "trophies", n = heal * 2 })
      G.heal(s, heal, "power")
      return true end },
  drink_venom = { name = "Выпить яд", cost = 4, tip = "Накопленный Яд превращается в большое лечение одним нажатием.", desc = "Снимает Яд: +2 к здоровью за каждую единицу",
    apply = function(s, G)
      local p = s.hero.st.poison
      if p <= 0 then return false end
      s.hero.st.poison = 0
      G.heal(s, 2 * p, "power")
      return true end },
}

-- сильнейший видимый монстр
local function strongestEnemy(s, G)
  local best
  G.forVisibleEnemies(s, function(card, r, c) if not best or card.v > best.v then best = { v = card.v, r = r, c = c } end end)
  return best
end
H.powers.fireball = { name = "Огненный шар", cost = 3, tip = "Снимает самого опасного монстра на пути. Бьёт и босса.", desc = "5 урона сильнейшему видимому монстру",
  apply = function(s, G)
    local b = strongestEnemy(s, G)
    if b then G.hitEnemy(s, b.r, b.c, 5, "power") return true end
    for r = 1, G.visibleRows(s) do if s.board[r][1].kind == "boss" then G.hitEnemy(s, r, 1, 5, "power") return true end end
    return false end }
H.powers.inferno = { name = "Пламя", cost = 4, tip = "Выжигает два ближайших ряда: монстры рядом слабеют или падают.", desc = "3 урона монстрам в двух ближайших рядах",
  apply = function(s, G)
    local hit, boss = false, false
    for r = 1, math.min(2, G.visibleRows(s)) do
      for c = 1, G.COLS do
        local k = s.board[r][c].kind
        if k == "enemy" then G.hitEnemy(s, r, c, 3, "power"); hit = true end
        if k == "boss" and not boss then G.hitEnemy(s, r, c, 3, "power"); hit, boss = true, true end
      end
    end
    return hit end }
H.powers.prayer = { name = "Молитва", cost = 4, tip = "Простое лечение, когда здоровья мало.", desc = "Восстанавливает 6 здоровья",
  apply = function(s, G) if s.hero.hp >= s.hero.maxHp then return false end G.heal(s, 6, "power") return true end }
H.powers.holy_shield = { name = "Святой щит", cost = 3, tip = "Броня растёт сама каждый ход, пока действует Защита.", desc = "Защита на 4 хода: +1 к броне каждый ход",
  apply = function(s, G) G.addStatus(s, "guard", 4) return true end }
H.powers.smite = { name = "Кара", cost = 5, tip = "Чем больше монстров вокруг, тем крепче броня после удара.", desc = "2 урона всем видимым монстрам, +1 к броне за каждого",
  apply = function(s, G)
    local n = G.countVisibleEnemies(s)
    if n == 0 then return false end
    G.damageVisibleEnemies(s, 2, "power")
    G.addArmor(s, n, "power")
    return true end }
H.powers.shadow_step = { name = "Шаг в тень", cost = 3, tip = "Монстры не видят героя и не бьют мимо проходящего.", desc = "Скрытность на 2 хода",
  apply = function(s, G) G.addStatus(s, "stealth", 2) return true end }
H.powers.pickpocket = { name = "Обчистить", cost = 3, tip = "Чем больше монстров вокруг, тем богаче добыча.", desc = "+3 золота за каждого видимого монстра, Скрытность на 1 ход",
  apply = function(s, G)
    local n = G.countVisibleEnemies(s)
    if n == 0 then return false end
    G.addGold(s, 3 * n, "power"); G.addStatus(s, "stealth", 1) return true end }

H.list = {
  wanderer = { name = "Странник", about = "Простой и надёжный, лучший выбор для первого забега. Особых правил нет.", hp = 16, armor = 2, maxMana = 10,
    items = { "apple" }, powers = { "spark", "whirl", "stance" } },
  poisoner = { name = "Отравительница", about = "Играет с ядом: яд на ней превращается в золото и ослабляет монстров. Рискованнее, но сильнее в долгом забеге.", hp = 13, armor = 2, maxMana = 10,
    items = { "venom_tithe", "acid_blood" }, powers = { "miasma", "drink_venom", "spark" } },
  necromancer = { name = "Некромант", about = "Живёт за счёт убийств: каждая победа над монстром даёт броню, а трофеи лечат. Любит драться.", hp = 12, armor = 2, maxMana = 10,
    items = { "bone_ward" }, powers = { "raise_dead", "harvest", "spark" } },
  rogue = { name = "Воровка", about = "Живёт с золота: богатеет на монстрах и прячется от ударов. Брони мало, рассчитывает на Скрытность.", hp = 13, armor = 1, maxMana = 10,
    items = { "lucky_coin", "soft_boots" }, powers = { "shadow_step", "pickpocket", "whirl" } },
  paladin = { name = "Паладин", about = "Крепкий и медленный: много брони и лечение. Хорош для тех, кто любит идти напролом.", hp = 18, armor = 3, maxMana = 10,
    items = { "rivets", "bandage" }, powers = { "prayer", "holy_shield", "smite" } },
  pyromancer = { name = "Пиромантка", about = "Сжигает монстров умениями, но хрупкая. Мана решает всё.", hp = 13, armor = 1, maxMana = 10,
    items = { "mana_shard", "candle" }, powers = { "fireball", "inferno", "spark" } },
}

return H
