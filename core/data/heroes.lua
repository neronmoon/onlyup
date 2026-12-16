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
  raise_dead = { name = "Поднять мертвеца", cost = 4, tip = "Убирает монстра с пути и превращает его силу в броню.", desc = "Слабейший видимый монстр падает. Броня: его сила + 2",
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
H.powers.fireball = { name = "Огненный шар", cost = 4, tip = "Снимает самого опасного монстра на пути. Бьёт и босса.", desc = "5 урона сильнейшему видимому монстру",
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
H.powers.shadow_step = { name = "Шаг в тень", cost = 3, tip = "Монстры не видят героя и не атакуют его.", desc = "Скрытность на 2 хода",
  apply = function(s, G) G.addStatus(s, "stealth", 2) return true end }
H.powers.pickpocket = { name = "Обчистить", cost = 3, tip = "Чем больше монстров вокруг, тем богаче добыча.", desc = "+3 золота за каждого видимого монстра, Скрытность на 1 ход",
  apply = function(s, G)
    local n = G.countVisibleEnemies(s)
    if n == 0 then return false end
    G.addGold(s, 3 * n, "power"); G.addStatus(s, "stealth", 1) return true end }

-- ===== новые герои =====
local function farthestEnemy(s, G)
  local best
  G.forVisibleEnemies(s, function(card, r, c) if not best or r > best.r or (r == best.r and card.v > best.v) then best = { v = card.v, r = r, c = c } end end)
  return best
end
H.powers.execute = { name = "Казнь", cost = 4, tip = "Снимает сильного монстра целиком, если он не сильнее 6. Сильнее — 4 урона.", desc = "Сильнейший видимый монстр силой до 6 падает, сильнее — 4 урона",
  apply = function(s, G)
    local b = strongestEnemy(s, G)
    if not b then return false end
    G.hitEnemy(s, b.r, b.c, b.v <= 6 and b.v or 4, "power")
    return true end }
H.powers.roar = { name = "Рёв", cost = 3, tip = "Ближний ряд монстров слабеет, а броня растёт за каждого.", desc = "Монстры в ближайшем ряду −2 к силе, +1 к броне за каждого",
  apply = function(s, G)
    local n = 0
    for c = 1, G.COLS do
      if s.board[1][c].kind == "enemy" then G.hitEnemy(s, 1, c, 2, "power"); n = n + 1 end
    end
    if n == 0 then return false end
    G.addArmor(s, n, "power")
    return true end }
H.powers.aimed_shot = { name = "Меткий выстрел", cost = 3, tip = "Бьёт дальнего монстра, пока он не подошёл. Бьёт и босса.", desc = "5 урона самому дальнему видимому монстру",
  apply = function(s, G)
    local b = farthestEnemy(s, G)
    if b then G.hitEnemy(s, b.r, b.c, 5, "power") return true end
    for r = 1, G.visibleRows(s) do if s.board[r][1].kind == "boss" then G.hitEnemy(s, r, 1, 5, "power") return true end end
    return false end }
H.powers.volley = { name = "Залп", cost = 4, tip = "Прочищает одну колонку целиком: там, где монстров больше всего.", desc = "3 урона всем монстрам в колонке, где их больше всего",
  apply = function(s, G)
    local cnt = {}
    G.forVisibleEnemies(s, function(card, r, c) cnt[c] = (cnt[c] or 0) + 1 end)
    local bc, bn = nil, 0
    for c = 1, G.COLS do if (cnt[c] or 0) > bn then bc, bn = c, cnt[c] end end
    if not bc then return false end
    for r = 1, G.visibleRows(s) do if s.board[r][bc].kind == "enemy" then G.hitEnemy(s, r, bc, 3, "power") end end
    return true end }
H.powers.cleanse = { name = "Исцеление", cost = 3, tip = "Лечит и снимает Яд и Бессилие.", desc = "+4 к здоровью, снимает Яд и Бессилие",
  apply = function(s, G)
    local st = s.hero.st
    if s.hero.hp >= s.hero.maxHp and (st.poison or 0) <= 0 and (st.powerless or 0) <= 0 then return false end
    st.poison, st.powerless = 0, 0
    G.heal(s, 4, "power")
    return true end }
H.powers.consecrate = { name = "Освящение", cost = 4, tip = "Мелочь на пути исчезает разом.", desc = "Видимые монстры силой до 3 падают",
  apply = function(s, G)
    local list = {}
    G.forVisibleEnemies(s, function(card, r, c) if card.v <= 3 then list[#list + 1] = { r = r, c = c, v = card.v } end end)
    if #list == 0 then return false end
    for _, e in ipairs(list) do G.hitEnemy(s, e.r, e.c, e.v, "power") end
    return true end }
H.powers.bribe = { name = "Подкуп", cost = 2, tip = "Золото решает: сильнейший монстр уходит с дороги. Не действует на босса.", desc = "Сильнейший видимый монстр уходит за золото: 1 за единицу силы",
  apply = function(s, G)
    local b = strongestEnemy(s, G)
    if not b or s.hero.gold < b.v then return false end
    s.hero.gold = s.hero.gold - b.v
    G.emit(s, { t = "spend", cur = "gold", n = b.v })
    -- подкуп — не удар: зеркальный монстр уходит, ничего не отражая
    s.flags.noReflect = true
    G.hitEnemy(s, b.r, b.c, b.v, "power")
    s.flags.noReflect = false
    return true end }
H.powers.guard_pay = { name = "Стража", cost = 3, tip = "Казна превращается в броню: чем богаче, тем крепче.", desc = "+1 к броне за каждые 5 золота (до 8)",
  apply = function(s, G)
    local n = math.min(8, math.floor(s.hero.gold / 5))
    if n <= 0 then return false end
    G.addArmor(s, n, "power")
    return true end }
H.powers.blood_bolt = { name = "Кровавая стрела", cost = 2, tip = "Дешёвая и мощная, но платится здоровьем. Бьёт и босса.", desc = "Герой теряет 2 здоровья, сильнейший видимый монстр получает 6 урона",
  apply = function(s, G)
    if s.hero.hp <= 2 then return false end
    local b = strongestEnemy(s, G)
    if not b then
      for r = 1, G.visibleRows(s) do if s.board[r][1].kind == "boss" then b = { r = r, c = 1 } break end end
    end
    if not b then return false end
    G.loseHpSafe(s, 2, "power")
    G.hitEnemy(s, b.r, b.c, 6, "power")
    return true end }
H.powers.hex = { name = "Порча", cost = 3, tip = "Все монстры вокруг слабеют, но на героя ложится Яд.", desc = "Видимые монстры −2 к силе, герою Яд +2",
  apply = function(s, G)
    if G.countVisibleEnemies(s) == 0 then return false end
    G.damageVisibleEnemies(s, 2, "power")
    G.addStatus(s, "poison", 2)
    return true end }
H.powers.forge = { name = "Ковка", cost = 4, tip = "Кладёт на поле клинок и укрепляет броню.", desc = "Впереди появляется клинок, +2 к броне",
  apply = function(s, G) G.spawnBlade(s); G.addArmor(s, 2, "power") return true end }
H.powers.temper = { name = "Закалка", cost = 3, tip = "Простая броня, когда впереди драка.", desc = "+4 к броне",
  apply = function(s, G) G.addArmor(s, 4, "power") return true end }

H.list = {
  wanderer = { name = "Странник", about = "Простой и надёжный, лучший выбор для первого забега. Особых правил нет.", hp = 22, armor = 2, maxMana = 10,
    items = { "apple" }, powers = { "spark", "whirl", "stance" } },
  poisoner = { name = "Отравительница", about = "Играет с ядом: пока на ней яд, атакующие монстры слабеют. Рискованнее, но сильнее в долгом забеге.", hp = 14, armor = 2, maxMana = 10,
    items = { "acid_blood" }, powers = { "miasma", "drink_venom", "spark" } },
  necromancer = { name = "Некромант", about = "Живёт за счёт убийств: победы над слабыми монстрами дают броню, а трофеи лечат. Любит драться.", hp = 13, armor = 2, maxMana = 10,
    items = { "quiver" }, powers = { "raise_dead", "harvest", "spark" } },
  rogue = { name = "Воровка", about = "Живёт с золота: богатеет на монстрах и прячется от ударов. Брони мало, рассчитывает на Скрытность.", hp = 15, armor = 1, maxMana = 10,
    items = { "lucky_coin", "soft_boots" }, powers = { "shadow_step", "pickpocket", "whirl" } },
  paladin = { name = "Паладин", about = "Крепкий и медленный: много брони и лечение. Хорош для тех, кто любит идти напролом.", hp = 21, armor = 3, maxMana = 10,
    items = { "iron_ring", "bandage" }, powers = { "prayer", "holy_shield", "smite" } },
  pyromancer = { name = "Пиромантка", about = "Сжигает монстров умениями, но хрупкая. Мана решает всё.", hp = 16, armor = 1, maxMana = 10,
    items = { "mana_shard", "candle" }, powers = { "fireball", "inferno", "spark" } },
  executioner = { name = "Палач", about = "Много здоровья и мало брони. Казнит сильных монстров и рычит на ближних.", hp = 26, armor = 0, maxMana = 10,
    items = { "thick_skin", "blood_trophy" }, powers = { "execute", "roar", "stance" } },
  archer = { name = "Лучник", about = "Видит дальше и стреляет первым: снимает монстров, пока они не подошли. Хрупкий вблизи.", hp = 15, armor = 2, maxMana = 10,
    items = { "crystal_ball", "throwing_knife", "mana_shard" }, powers = { "aimed_shot", "volley", "whirl" } },
  cleric = { name = "Жрец", about = "Лечит себя и снимает яд и бессилие. Мелкие монстры исчезают от его молитвы.", hp = 20, armor = 2, maxMana = 10,
    items = { "herbs", "antidote_root" }, powers = { "cleanse", "consecrate", "holy_shield" } },
  king = { name = "Король", about = "Решает всё золотом: подкупает монстров и нанимает стражу. Без денег слаб.", hp = 20, armor = 2, maxMana = 10,
    items = { "coin_purse", "piggy", "lucky_coin" }, powers = { "bribe", "guard_pay", "pickpocket" } },
  warlock = { name = "Чернокнижник", about = "Платит здоровьем за силу: дешёвые и мощные умения, но каждое ранит его самого.", hp = 19, armor = 2, maxMana = 10,
    items = { "sin_ledger", "flask_belt" }, powers = { "blood_bolt", "hex", "spark" } },
  smith = { name = "Кузнец", about = "Куёт клинки прямо на поле и обрастает бронёй. Медленный, но надёжный.", hp = 16, armor = 3, maxMana = 10,
    items = { "flint", "whetstone" }, powers = { "forge", "temper", "stance" } },
}

return H
