local H = {}

-- Умения: apply(s, G) -> true если сработало
H.powers = {
  spark = { name = "Искра", cost = 4, desc = "2 урона всем видимым врагам.",
    apply = function(s, G) G.damageVisibleEnemies(s, 2, "power") return true end },
  whirl = { name = "Вихрь", cost = 4, desc = "Перемешать видимые карты (кроме босса).",
    apply = function(s, G) G.shuffleVisible(s) return true end },
  stance = { name = "Стойка", cost = 6, desc = "Броня = 2 × число видимых врагов.",
    apply = function(s, G)
      local v = 2 * G.countVisibleEnemies(s)
      if v > s.hero.armor then G.addArmor(s, v - s.hero.armor, "power") end
      return true end },
  miasma = { name = "Миазмы", cost = 3, desc = "Видимые враги −1, Яд +2 себе.",
    apply = function(s, G) G.damageVisibleEnemies(s, 1, "power") G.addStatus(s, "poison", 2) return true end },
  raise_dead = { name = "Поднять мертвеца", cost = 3, desc = "Слабейший видимый враг падает. Броня + его сила + 2.",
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
  harvest = { name = "Жатва душ", cost = 2, desc = "Тратит до 10 трофеев: +1 HP за каждые 2.",
    apply = function(s, G)
      local t = math.min(10, s.hero.trophies)
      if t < 2 then return false end
      local heal = math.floor(t / 2)
      s.hero.trophies = s.hero.trophies - heal * 2
      G.emit(s, { t = "spend", cur = "trophies", n = heal * 2 })
      G.heal(s, heal, "power")
      return true end },
  drink_venom = { name = "Выпить яд", cost = 4, desc = "Снять Яд, +2 HP за стак.",
    apply = function(s, G)
      local p = s.hero.st.poison
      if p <= 0 then return false end
      s.hero.st.poison = 0
      G.heal(s, 2 * p, "power")
      return true end },
}

H.list = {
  wanderer = { name = "Странник", hp = 14, armor = 2, maxMana = 10,
    items = { "apple" }, powers = { "spark", "whirl", "stance" } },
  poisoner = { name = "Отравительница", hp = 14, armor = 2, maxMana = 10,
    items = { "venom_tithe", "acid_blood" }, powers = { "miasma", "drink_venom", "spark" } },
  necromancer = { name = "Некромант", hp = 14, armor = 2, maxMana = 10,
    items = { "bone_ward" }, powers = { "raise_dead", "harvest", "spark" } },
}

return H
