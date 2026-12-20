-- Тесты сезона «Школа магии»: luajit tests/run.lua (CG_PACKS=magic — только этот пак)
return function(test, eq, blank, G)
  local function gold(v) return { kind = "gold", v = v or 0 } end
  local function fresh(tower)
    local s = G.new({ seed = 1, tower = tower }); blank(s)
    s.hero.hp, s.hero.maxHp, s.hero.armor, s.hero.mana, s.hero.maxMana = 20, 30, 0, 0, 30
    s.hero.st.mg_haunt = 0
    return s
  end
  local function boss(id, trait, v) local b = { kind = "boss", id = id, v = v or 10, name = id, trait = trait }; return { b, b, b }, b end
  local function enemy(id, v, zone) return { kind = "enemy", id = id, v = v, zone = zone or G.Enemies.list[id].zone, status = G.Enemies.list[id].status } end

  test("magic: season, levels and pools", function()
    local S = G.Seasons
    eq(#S.list.magic.levels, 3)
    for _, lid in ipairs(S.list.magic.levels) do
      local s = G.new({ seed = 3, tower = lid })
      eq(s.season, "magic"); eq(G.floors(s), 10)
      eq(G.Enemies.biomes[s.level.biome].season, "magic")
    end
  end)

  test("magic: forbidden tome gives mana and Haunt; Haunt makes hits +1", function()
    local s = fresh("mg_library")
    s.board[1][2] = G.CARD_KINDS.mg_tome.make(s, G)
    eq(s.board[1][2].v, 3)
    s.board[2][2] = enemy("mg_inkling", 3, "front")
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.mana, 4, "tome mana")
    eq(s.hero.hp, 16, "hit 3 +1 haunt")
    eq(s.hero.st.mg_haunt, 2, "haunt decays by 1 per turn")
    eq(s.flags.mg_tomes, 1)
    -- глубже 5 — Наваждение +3
    s.level.depth = 5
    eq(G.CARD_KINDS.mg_tome.make(s, G).v, 4)
  end)

  test("magic: acolyte and black rune give Haunt; boss hits are stronger too", function()
    local s = fresh("mg_halls")
    s.board[2][2] = enemy("mg_acolyte", 5)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 15)
    eq(s.hero.st.mg_haunt, 1, "from monster: at most 2 turns, then -1")
    -- след Чёрная руна
    s = fresh("mg_halls")
    s.board[1][2] = { kind = "trace", id = "mg_rune", v = 2 }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.st.mg_haunt, 1)
    -- удар босса тоже сильнее
    s = fresh("mg_halls")
    s.hero.st.mg_haunt = 2
    G.damageHero(s, 4, "boss"); eq(s.hero.hp, 15)
    G.damageHero(s, 3, "trap"); eq(s.hero.hp, 12, "traps are not monsters")
  end)

  test("magic: reading glasses block Haunt and give armor; bookmark boosts tomes", function()
    local s = fresh("mg_library")
    G.addItem(s, "mg_glasses"); G.addItem(s, "mg_bookmark")
    s.board[1][2] = { kind = "mg_tome", v = 2 }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.st.mg_haunt, 0)
    eq(s.hero.mana, 6, "4 + bookmark 2")
    eq(s.hero.armor, 2, "glasses 1 + bookmark 1")
    s.hero.st.mg_haunt = 3
    G.damageHero(s, 4, "enemy"); eq(s.hero.armor + s.hero.hp, 2 + 20 - 4, "ward ignores haunt")
  end)

  test("magic: seeds heal when picked, unpicked seed sprouts a bramble ahead", function()
    local s = fresh("mg_greenhouse")
    s.hero.hp = 10
    s.board[2][1] = { kind = "trace", id = "mg_seed", v = 0 }
    s.board[2][3] = { kind = "trace", id = "mg_seed", v = 0 }
    G.act(s, { type = "move", col = 2 })
    eq(#s.flags.mg_seedCols, 2, "seeds in front are remembered")
    G.act(s, { type = "move", col = 1 })
    eq(s.hero.hp, 12, "picked seed heals 2")
    eq(s.board[2][3].kind, "enemy"); eq(s.board[2][3].id, "mg_bramble", "unpicked seed sprouts in the next row")
    assert(s.board[2][1].kind ~= "enemy", "picked seed does not sprout")
    -- побег бьёт прямо, если не уйти
    eq(s.board[2][3].zone, "front")
    -- ножницы
    s = fresh("mg_greenhouse"); s.hero.hp = 10
    G.addItem(s, "mg_shears")
    s.board[1][2] = { kind = "trace", id = "mg_seed", v = 0 }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 14); eq(s.hero.mana, 1)
    -- растения оставляют Семя
    s = fresh("mg_greenhouse")
    s.board[2][2] = enemy("mg_vine", 2)
    G.act(s, { type = "move", col = 2 })
    eq(s.board[1][2].kind, "trace"); eq(s.board[1][2].id, "mg_seed")
  end)

  test("magic: screaming root heals but buffs visible monsters; wax plugs muffle", function()
    local s = fresh("mg_greenhouse"); s.hero.hp = 10
    s.board[1][2] = G.CARD_KINDS.mg_root.make(s, G)
    local heal = s.board[1][2].v
    s.board[3][1] = enemy("mg_toad", 3)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 10 + heal)
    eq(s.board[2][1].v, 4, "scream +1")
    s = fresh("mg_greenhouse"); s.hero.hp = 10
    G.addItem(s, "mg_plugs")
    s.board[1][2] = { kind = "mg_root", v = 5 }
    s.board[3][1] = enemy("mg_toad", 3)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 18, "5 + plugs 3"); eq(s.board[2][1].v, 3, "muffled")
  end)

  test("magic: stairs rotate far rows every 3rd turn; lever rotates now", function()
    local s = fresh("mg_halls")
    eq(s.flags.mg_stair, 0)
    s.board[3] = { gold(1), gold(2), gold(3) }
    s.board[2] = { gold(4), gold(5), gold(6) }
    G.act(s, { type = "move", col = 2 })
    G.act(s, { type = "move", col = 2 })
    eq(s.flags.mg_stair, 2)
    -- третий ход: ряд 3 стал рядом 2 и поворачивается, ряд 1 стоит
    s.board[3] = { gold(7), gold(8), gold(9) }
    G.act(s, { type = "move", col = 2 })
    eq(s.flags.mg_stair, 0)
    eq(s.board[2][1].v, 9); eq(s.board[2][2].v, 7); eq(s.board[2][3].v, 8)
    -- рычаг
    s = fresh("mg_halls")
    s.board[1][2] = G.CARD_KINDS.mg_lever.make(s, G)
    s.board[2] = { gold(1), gold(2), gold(3) }
    G.act(s, { type = "move", col = 2 })
    eq(s.board[1][1].v, 3); eq(s.board[1][2].v, 1); eq(s.board[1][3].v, 2)
    eq(s.flags.mg_stair, 0, "countdown restarts")
    -- ряд с боссом не поворачивается
    s = fresh("mg_halls")
    local row = boss("mg_phantom", "mg_riposte")
    s.board[2] = row
    s.board[1][2] = { kind = "mg_lever", v = 0 }
    G.act(s, { type = "move", col = 2 })
    eq(s.board[1][1].kind, "boss")
  end)

  test("magic: banister and hall map trigger on stairs", function()
    local s = fresh("mg_halls")
    G.addItem(s, "mg_banister"); G.addItem(s, "mg_hallmap")
    s.board[1][2] = { kind = "mg_lever", v = 0 }
    s.board[3][1] = enemy("mg_gargoyle", 5)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.armor, 1)
    eq(s.board[2][2].v, 3, "rotated and hit for 2")
  end)

  test("magic: monster behaviours", function()
    -- Чернильник от умения оставляет зелье маны
    local s = fresh("mg_library")
    s.board[2][1] = enemy("mg_inkling", 3)
    G.hitEnemy(s, 2, 1, 5, "power")
    eq(s.board[2][1].kind, "mana"); eq(s.board[2][1].v, 2)
    -- шагом — нет
    s = fresh("mg_library")
    s.board[1][2] = enemy("mg_inkling", 2)
    G.act(s, { type = "move", col = 2 })
    -- Книжный червь: +2 маны (и +1 за победу)
    s = fresh("mg_library")
    s.board[1][2] = enemy("mg_bookworm", 2)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.mana, 2 + G.KILL_MANA)
    -- Пустые латы: +2 брони
    s = fresh("mg_halls")
    s.board[1][2] = enemy("mg_armor", 3)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.armor, 2); eq(s.hero.hp, 17)
    -- Портрет: +3 золота
    s = fresh("mg_halls"); local g0 = s.hero.gold
    s.board[1][2] = enemy("mg_portrait", 2)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.gold, g0 + 3)
    -- Бледный ученик: бой стоит половину силы, трофеи полные
    s = fresh("mg_halls"); local t0 = s.hero.trophies
    s.board[1][2] = enemy("mg_ghost", 7)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 16); eq(s.hero.trophies, t0 + 7)
    -- Книга-мимик: +1 к макс. здоровью
    s = fresh("mg_library")
    s.board[1][2] = enemy("mg_mimicbook", 2)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.maxHp, 31)
    -- Перо дописывает слабейшему (не больше +2)
    s = fresh("mg_library")
    s.board[3][1] = enemy("mg_quill", 3)
    s.board[3][3] = enemy("mg_gargoyle", 2)
    s.board[4][2] = enemy("mg_gargoyle", 6)
    G.act(s, { type = "move", col = 2 })
    eq(s.board[2][3].v, 3, "weakest +1"); eq(s.board[3][2].v, 6)
    local e = s.board[2][3]
    e.v = e.qbase + 2
    s.turn = 2
    G.act(s, { type = "move", col = 2 })
    eq(e.v, e.qbase + 2, "cap +2")
  end)

  test("magic: wisp swaps with a neighbour card in its row only", function()
    local swapped = false
    for seed = 1, 20 do
      local s = G.new({ seed = seed, tower = "mg_greenhouse" }); blank(s)
      s.hero.hp, s.hero.maxHp = 30, 30
      local w = enemy("mg_wisp", 2)
      s.board[3] = { gold(1), w, enemy("mg_toad", 2) }
      G.act(s, { type = "move", col = 2 })
      local row = s.board[2]
      if row[1] == w then swapped = true; eq(row[2].v, 1); eq(row[2].kind, "gold") end
      assert(row[3].id == "mg_toad", "never swaps with a monster")
    end
    assert(swapped, "wisp moved at least once")
  end)

  test("magic: boss traits", function()
    local s = fresh("mg_library"); s.hero.mana = 5
    s.board[3] = boss("mg_archivist", "mg_hush")
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.mana, 4, "hush")
    -- Дуб-душитель сажает Семя впереди (на чётном ходу)
    s = fresh("mg_greenhouse")
    s.board[4] = boss("mg_strangler", "mg_sow")
    G.act(s, { type = "move", col = 2 })
    local seeds = 0
    for r = 2, 2 do for c = 1, 3 do if s.board[r][c].id == "mg_seed" then seeds = seeds + 1 end end end
    eq(seeds, 1)
    -- Хранитель оживляет книгу
    s = fresh("mg_library")
    s.board[4] = boss("mg_keeper", "mg_pages")
    G.act(s, { type = "move", col = 2 })
    local books = 0
    for c = 1, 3 do if s.board[2][c].id == "mg_book" then books = books + 1 end end
    eq(books, 1)
    -- Царь-корень кричит каждые 3 хода
    s = fresh("mg_greenhouse")
    s.board[4] = boss("mg_rootking", "mg_scream")
    s.board[3][1] = enemy("mg_toad", 3)
    G.act(s, { type = "move", col = 2 })
    eq(s.board[2][1].v, 4)
    -- Тёмный магистр: Наваждение +1 за ход, сила +1 каждые 3 хода
    s = fresh("mg_halls")
    local row, b = boss("mg_darkmaster", "mg_shadow", 18)
    s.board[2] = row
    s.turn = 3
    G.BOSS_TRAITS.mg_shadow.turn(s, b, 2, G)
    eq(s.hero.st.mg_haunt, 1); eq(b.v, 19)
    -- Призрачный дуэлянт: умение ранит героя на 2
    s = fresh("mg_halls")
    s.board[2] = boss("mg_phantom", "mg_riposte")
    G.fire(s, "onPowerUse", {})
    eq(s.hero.hp, 18)
    -- Вожак стаи зовёт волков
    s = fresh("mg_greenhouse")
    s.board[4] = boss("mg_packlord", "summon")
    G.act(s, { type = "move", col = 2 })
    local wolves = 0
    for r = 1, 2 do for c = 1, 3 do if s.board[r][c].id == "mg_wolf" then wolves = wolves + 1 end end end
    eq(wolves, 1)
  end)

  test("magic: set items", function()
    local s = fresh("mg_library")
    G.addItem(s, "mg_wand")
    G.fire(s, "onPowerUse", {}); G.fire(s, "onPowerUse", {})
    eq(s.hero.armor, 3, "wand once per floor")
    -- посох: 3 урона сильнейшему
    s = fresh("mg_library"); G.addItem(s, "mg_staff")
    s.board[2][1] = enemy("mg_gargoyle", 3); s.board[3][3] = enemy("mg_gargoyle", 7)
    G.fire(s, "onPowerUse", {})
    eq(s.board[3][3].v, 4); eq(s.board[2][1].v, 3)
    -- посох бьёт и босса, если он сильнее
    local row, b = boss("mg_keeper", "mg_pages", 12)
    s.board[3] = row
    G.fire(s, "onPowerUse", {})
    eq(b.v, 9)
    -- гримуар
    s = fresh("mg_library"); G.addItem(s, "mg_grimoire")
    G.fire(s, "onPowerUse", {}); G.fire(s, "onPowerUse", {}); eq(s.hero.mana, 0)
    G.fire(s, "onPowerUse", {}); eq(s.hero.mana, G.powerCost(s))
    -- мантия
    s = fresh("mg_library"); G.addItem(s, "mg_robe"); s.hero.mana = 5
    G.damageHero(s, 3, "enemy"); eq(s.hero.hp, 18)
    s.hero.mana = 4
    G.damageHero(s, 3, "enemy"); eq(s.hero.hp, 15)
    -- песочные часы: каждый 5-й ход
    s = fresh("mg_library"); G.addItem(s, "mg_hourglass")
    for _ = 1, 5 do s.board[1][2] = gold(0); G.act(s, { type = "move", col = 2 }) end
    eq(s.hero.armor, 1); eq(s.hero.mana, 1)
    -- флакон
    s = fresh("mg_library"); G.addItem(s, "mg_vial"); s.hero.hp = 10
    s.board[1][2] = { kind = "potion", v = 3 }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.mana, 2)
    -- чернильница
    s = fresh("mg_library"); G.addItem(s, "mg_inkpot")
    G.addStatus(s, "blind", 2); eq(s.hero.mana, 2)
    -- совиное перо
    s = fresh("mg_library"); G.addItem(s, "mg_feather"); local g0 = s.hero.gold
    G.fire(s, "onLevelStart", {}); eq(s.hero.mana, 1); eq(s.hero.gold, g0 + 3)
    -- набор: 2 — мана, 4 — умение дешевле и броня
    s = fresh("mg_library")
    local c0 = G.powerCost(s)
    G.addItem(s, "mg_wand"); G.addItem(s, "mg_feather")
    eq(G.mod(s, "manaBonus"), 1)
    G.addItem(s, "mg_vial"); G.addItem(s, "mg_robe")
    eq(G.powerCost(s), math.max(0, c0 - 1))
  end)

  test("magic: tower items drop only in their tower, season items only in this season", function()
    local seen = {}
    for _, lid in ipairs({ "mg_library", "mg_greenhouse", "mg_halls" }) do
      local s = G.new({ seed = 9, tower = lid })
      for _ = 1, 400 do
        local id = G.rollItem(s, {})
        if id then
          local d = G.Items.list[id]
          if d.level then assert(d.level == lid, id .. " in " .. lid) end
          seen[id] = true
        end
      end
    end
    assert(seen.mg_bookmark and seen.mg_shears and seen.mg_banister, "tower items do drop")
    local s = G.new({ seed = 9 })
    for _ = 1, 300 do local id = G.rollItem(s, {}); assert(not (id and id:match("^mg_")), "dungeon rolled " .. tostring(id)) end
  end)

  test("magic: new monsters — baron hits twice, diary burns mana, niffler steals gold, bludger chases", function()
    local s = fresh("mg_library")
    s.board[1][2] = gold(0); s.board[2][2] = enemy("mg_baron", 4)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 16, "two hits of 2")
    s = fresh("mg_library")
    s.hero.mana = 5
    s.board[1][2] = gold(0); s.board[2][2] = enemy("mg_diary", 3)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 17); eq(s.hero.mana, 4, "diary burns 1 mana")
    s = fresh("mg_greenhouse")
    s.hero.gold = 10
    s.board[1][2] = gold(0); s.board[2][2] = enemy("mg_niffler", 3)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 20, "niffler takes gold instead"); eq(s.hero.gold, 4)
    -- бладжер сдвигается к колонке героя
    s = fresh("mg_halls")
    s.hero.col = 1
    local b = enemy("mg_bludger", 3)
    s.board[3][3] = b; s.board[3][2] = gold(2)
    G.Enemies.list.mg_bludger.onTurn(s, b, 3, 3, G)
    eq(s.board[3][2], b); eq(s.board[3][3].kind, "gold")
    -- акромантул бьёт и наискосок
    eq(G.Enemies.list.mg_spider.zone, "frontleft")
  end)

  test("magic: room items per tower", function()
    local R = require("core.data.room")
    for _, lid in ipairs({ "mg_library", "mg_greenhouse", "mg_halls" }) do eq(#R.poolOf(lid), 8, lid) end
  end)
end
