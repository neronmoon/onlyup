-- Тесты сезона «Тьма меж звёзд» (core/data/seasons/void.lua)
return function(test, eq, blank, G)
  local function new(tower, hero)
    local s = G.new({ seed = 1, tower = tower or "vd_cathedral", hero = hero })
    blank(s); s.items = {}; s.flags.vdEggs = {}
    s.hero.hp = 30; s.hero.maxHp = 30; s.hero.armor = 0; s.hero.mana = 0
    for k in pairs(s.hero.st) do s.hero.st[k] = 0 end
    return s
  end
  local function enemy(id, v) return { kind = "enemy", id = id, v = v, zone = G.Enemies.list[id].zone, status = G.Enemies.list[id].status } end
  local function step(s, col) G.act(s, { type = "move", col = col or 2 }) end

  test("void: Разрыв даёт Скверну, с 4 Скверны удар монстра сильнее на 1", function()
    local s = new()
    s.board[1][2] = { kind = "trace", id = "vd_rift", v = 4 }
    step(s)
    eq(s.hero.st.vd_taint, 3, "taint +4, -1 за шаг")
    s.hero.st.vd_taint = 6
    s.board[2][2] = enemy("vd_cultist", 3)
    local hp = s.hero.hp
    step(s)
    eq(s.hero.hp, hp - 4, "удар 3 +1 от Скверны")
    -- Чёрный псалом отключает
    s = new(); G.addItem(s, "vd_black_psalm"); s.hero.st.vd_taint = 6
    s.board[2][2] = enemy("vd_cultist", 3)
    hp = s.hero.hp; step(s)
    eq(s.hero.hp, hp - 3, "псалом")
  end)

  test("void: умение под Скверной бьёт сильнейшего ещё на половину Скверны", function()
    local s = new()
    s.hero.st.vd_taint = 5
    s.board[2][1] = enemy("vd_husk", 9); s.board[2][3] = enemy("vd_husk", 4)
    G.fire(s, "onPowerUse", {})
    eq(s.board[2][1].v, 7); eq(s.board[2][3].v, 4)
  end)

  test("void: Обетная свеча снимает Скверну и даёт броню, без Скверны — ману", function()
    local s = new()
    s.hero.st.vd_taint = 7
    s.board[1][2] = G.CARD_KINDS.vd_candle.make(s, G)
    step(s)
    eq(s.hero.st.vd_taint, 0); eq(s.hero.armor, 4)
    s = new(); s.hero.st.vd_taint = 3; G.addItem(s, "vd_vow_ribbon"); G.addItem(s, "vd_vow_candle")
    s.hero.hp = 20; s.hero.armor = 0
    s.board[1][2] = G.CARD_KINDS.vd_candle.make(s, G)
    step(s)
    eq(s.hero.armor, 3, "2 + лента"); eq(s.hero.hp, 23, "свеча обета лечит")
    s = new(); s.board[1][2] = G.CARD_KINDS.vd_candle.make(s, G)
    step(s)
    eq(s.hero.mana, 1); eq(s.hero.armor, 0)
  end)

  test("void: Певчий снимает Скверну, Одержимый дешевле под Скверной", function()
    local s = new()
    s.hero.st.vd_taint = 5
    s.board[1][2] = enemy("vd_martyr", 2)
    step(s)
    eq(s.hero.st.vd_taint, 2, "5 -2 -1 за шаг")
    s = new(); s.hero.st.vd_taint = 4
    s.board[1][2] = enemy("vd_possessed", 6)
    local hp = s.hero.hp; step(s)
    eq(s.hero.hp, hp - 4)
    s = new(); s.board[1][2] = enemy("vd_possessed", 6)
    hp = s.hero.hp; step(s)
    eq(s.hero.hp, hp - 6)
  end)

  test("void: Череп-дрон бьёт сильнейшего не-босса, Глушитель сбивает, Лом продлевает", function()
    local s = new("vd_forge")
    s.board[1][2] = G.CARD_KINDS.vd_drone.make(s, G)
    s.board[3][1] = enemy("vd_husk", 8); s.board[3][3] = enemy("vd_husk", 5)
    step(s)
    assert((s.hero.st.vd_servo or 0) >= 2, "servo")
    eq(s.board[2][1].v, 7, "дрон ударил сильнейшего")
    -- Глушитель
    s = new("vd_forge"); s.hero.st.vd_servo = 5
    s.board[2][2] = enemy("vd_jammer", 1)
    step(s)
    eq(s.hero.st.vd_servo, 1, "5 -3 -1")
    -- Лом
    s = new("vd_forge"); s.hero.st.vd_servo = 3
    s.board[1][2] = { kind = "trace", id = "vd_scrap", v = 1 }
    step(s)
    eq(s.hero.armor, 1); eq(s.hero.st.vd_servo, 3, "3 +1 -1")
  end)

  test("void: громилы толпой дороже, Послушник и Шнырь", function()
    local s = new("vd_forge")
    s.board[1][2] = enemy("vd_scrapper", 3); s.board[2][1] = enemy("vd_scrapper", 3)
    local hp = s.hero.hp; step(s)
    eq(s.hero.hp, hp - 4)
    s = new("vd_forge"); s.board[1][2] = enemy("vd_acolyte", 1)
    step(s); eq(s.hero.mana, 2, "1 за победу + 1 от послушника")
    s = new("vd_forge"); s.hero.st.vd_servo = 2; s.board[1][2] = enemy("vd_acolyte", 1)
    step(s); eq(s.hero.st.vd_servo, 3, "2 +2 -1")
    s = new("vd_forge"); local g = s.hero.gold; G.addItem(s, "vd_scrap_magnet")
    s.board[1][2] = enemy("vd_grot", 1); step(s); eq(s.hero.gold, g + 6)
  end)

  test("void: Кладка — раздавить даёт трофеи, пропустить — вылупится Роевик", function()
    local s = new("vd_spire")
    s.board[1][2] = G.CARD_KINDS.vd_egg.make(s, G)
    local function swarm(r1, r2)
      local n = 0
      for r = r1, r2 do for c = 1, 3 do if s.board[r][c].id == "vd_swarmling" then n = n + 1 end end end
      return n
    end
    local before = swarm(2, 4)   -- ряды, которые после шага станут 1..3 (новый ряд сверху случайный)
    local t = s.hero.trophies; step(s)
    eq(s.hero.trophies, t + 2)
    eq(swarm(1, 3), before, "раздавленная не вылупляется")
    s = new("vd_spire")
    s.board[1][1] = G.CARD_KINDS.vd_egg.make(s, G)
    step(s)
    local top = G.visibleRows(s)
    n = 0
    for c = 1, 3 do if s.board[top][c].id == "vd_swarmling" then n = n + 1 end end
    eq(n, 1, "Роевик в дальнем ряду")
  end)

  test("void: Носитель откладывает Кладку, Спорошар взрывается от умений", function()
    local s = new("vd_spire")
    s.board[1][2] = enemy("vd_brood_carrier", 1)
    step(s)
    local eggs = 0
    for r = 1, 4 do for c = 1, 3 do if s.board[r][c].kind == "vd_egg" then eggs = eggs + 1 end end end
    eq(eggs, 1)
    s = new("vd_spire")
    s.board[1][2] = enemy("vd_spore_mine", 3)
    local hp = s.hero.hp; step(s); eq(s.hero.hp, hp - 5, "наступить дороже на 2")
    s = new("vd_spire")
    s.board[2][2] = enemy("vd_spore_mine", 1); s.board[2][1] = enemy("vd_husk", 5); s.board[3][2] = enemy("vd_husk", 5)
    G.hitEnemy(s, 2, 2, 3, "power")
    eq(s.board[2][1].v, 3); eq(s.board[3][2].v, 3)
  end)

  test("void: кислота разъедает броню, щиток превращает её в трофей", function()
    local s = new("vd_spire"); s.hero.armor = 5
    s.board[1][2] = { kind = "trace", id = "vd_acid", v = 2 }
    step(s); eq(s.hero.armor, 3)
    s = new("vd_spire"); G.addItem(s, "vd_acid_guard"); s.hero.armor = 5
    local t = s.hero.trophies
    s.board[1][2] = { kind = "trace", id = "vd_acid", v = 2 }
    step(s); eq(s.hero.armor, 5); eq(s.hero.trophies, t + 1)
  end)

  test("void: черты финальных боссов", function()
    local s = new("vd_forge"); s.hero.mana = 1
    local boss = { kind = "boss", id = "vd_forge_lord", v = 10, trait = "vd_drain" }
    G.BOSS_TRAITS.vd_drain.turn(s, boss, 3, G); eq(s.hero.mana, 0); eq(boss.v, 10)
    G.BOSS_TRAITS.vd_drain.turn(s, boss, 3, G); eq(boss.v, 12)
    s = new("vd_cathedral"); s.hero.st.vd_taint = 4
    boss = { kind = "boss", id = "vd_fallen_master", v = 10, trait = "vd_temptation" }
    G.BOSS_TRAITS.vd_temptation.turn(s, boss, 3, G); eq(s.hero.st.vd_taint, 5); eq(boss.v, 11)
    s = new("vd_spire"); s.board[1][1] = { kind = "gold", v = 3 }; s.board[1][2] = { kind = "potion", v = 3 }; s.board[1][3] = { kind = "potion", v = 3 }
    s.board[2][1] = { kind = "potion", v = 3 }; s.board[2][2] = { kind = "potion", v = 3 }; s.board[2][3] = { kind = "potion", v = 3 }
    boss = { kind = "boss", id = "vd_swarm_mind", v = 10, trait = "vd_brood" }
    G.BOSS_TRAITS.vd_brood.turn(s, boss, 3, G)
    eq(s.board[1][1].kind, "vd_egg"); eq(boss.v, 11)
  end)

  test("void: Венец стойкости спасает от смерти один раз", function()
    local s = new(); G.addItem(s, "vd_halo"); s.hero.hp = 3
    G.damageHero(s, 10, "enemy")
    assert(not s.over); eq(s.hero.hp, 1); eq(s.hero.armor, 5)
    s.hero.armor = 0
    G.damageHero(s, 10, "enemy")
    eq(s.over, true)
  end)

  test("void: Знамя и Наплечник ослабляют удары", function()
    local s = new(); G.addItem(s, "vd_last_banner"); s.hero.hp = 10
    G.damageHero(s, 5, "enemy"); eq(s.hero.hp, 7)
    s = new(); G.addItem(s, "vd_pauldron"); eq(s.hero.maxHp, 32)
    local hp = s.hero.hp
    G.damageHero(s, 6, "enemy"); eq(s.hero.hp, hp - 5)
  end)
  test("void: новые монстры есть в своих башнях; Биовор стреляет спорой раз в 3 хода, не больше 2 раз", function()
    local inTower = { vd_cathedral = { "vd_daemonette", "vd_plaguebearer", "vd_sorcerer" },
      vd_forge = { "vd_burna", "vd_flashgit", "vd_infiltrator" }, vd_spire = { "vd_hormagaunt", "vd_zoanthrope", "vd_biovore" } }
    for tower, ids in pairs(inTower) do
      for _, id in ipairs(ids) do
        local found = false
        local pack = require("core.data.seasons.void")
        for _, b in ipairs(pack.levels[tower].biomes) do
          for _, bm in ipairs(pack.biomes) do
            if bm.id == b then for _, e in ipairs(bm.pool) do if e == id then found = true end end end
          end
        end
        eq(G.Enemies.list[id] ~= nil, true, id)
        eq(found, true, id .. " в " .. tower)
      end
    end
    local s = new("vd_spire")
    local bv = enemy("vd_biovore", 4)
    s.board[2][2] = bv
    local def = G.Enemies.list.vd_biovore
    local function mines()
      local n = 0
      for r = 1, #s.board do for c = 1, 3 do local cd = s.board[r][c]; if cd.kind == "enemy" and cd.id == "vd_spore_mine" then n = n + 1 end end end
      return n
    end
    def.onTurn(s, bv, 2, 2, G); def.onTurn(s, bv, 2, 2, G)
    eq(mines(), 0, "два хода — ещё нет")
    def.onTurn(s, bv, 2, 2, G)
    eq(mines(), 1, "третий ход — спора")
    for _ = 1, 9 do def.onTurn(s, bv, 2, 2, G) end
    eq(mines() <= 2, true, "не больше 2")
  end)
end
