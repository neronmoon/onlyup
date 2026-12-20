-- Тесты сезона «Всадники драконов» (core/data/seasons/dragons.lua)
return function(test, eq, blank, G)
  local function filler() return { kind = "gold", v = 0 } end
  local function mk(tower)
    local s = G.new({ seed = 3, tower = tower or "dr_cliff" }); blank(s)
    s.items = {}
    s.hero.hp, s.hero.maxHp, s.hero.armor, s.hero.mana, s.hero.maxMana = 30, 30, 0, 0, 10
    return s
  end
  local function clear(s) for r = 1, G.STORED_ROWS do s.board[r] = { filler(), filler(), filler() } end end
  local function find(s, pred)
    for r = 1, G.STORED_ROWS do for c = 1, 3 do if pred(s.board[r][c]) then return r, c, s.board[r][c] end end end
  end

  test("dragons: rival escapes, returns stronger after 3 turns, once; reward for the returned one", function()
    local s = mk("dr_cliff")
    s.board[2][2] = { kind = "enemy", id = "dr_bully", v = 4, zone = "front" }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 26, "bully hit")
    eq(s.board[1][2].kind, "trace"); eq(s.board[1][2].id, "dr_glove")
    eq(#s.flags.dr_grudge, 1); eq(s.flags.dr_escaped, 1)
    clear(s); G.act(s, { type = "move", col = 2 })
    assert(not find(s, function(x) return x.dr_back end), "not yet")
    clear(s); G.act(s, { type = "move", col = 2 })
    local r, c, back = find(s, function(x) return x.dr_back end)
    assert(back, "rival returned")
    eq(r, G.visibleRows(s)); eq(back.id, "dr_bully"); eq(back.v, 6); eq(back.zone, "front")
    eq(#s.flags.dr_grudge, 0)
    -- победа над вернувшимся: трофеи за силу + 3
    clear(s); s.board[1][1] = back
    local t0 = s.hero.trophies
    G.act(s, { type = "move", col = 1 })
    eq(s.hero.trophies, t0 + 6 + 3)
    -- вернувшийся, ударив снова, больше не возвращается
    clear(s); s.hero.col, s.hero.x = 2, 2
    s.board[2][2] = { kind = "enemy", id = "dr_bully", v = 3, zone = "front", dr_back = true }
    G.act(s, { type = "move", col = 2 })
    eq(#s.flags.dr_grudge, 0); eq(s.flags.dr_escaped, 2)
  end)

  test("dragons: grudge book stops returns and pays 2 trophies; challenge glove", function()
    local s = mk("dr_cliff")
    G.addItem(s, "dr_grudge_book")
    s.board[2][2] = { kind = "enemy", id = "dr_lancer", v = 3, zone = "fan" }
    local t0 = s.hero.trophies
    G.act(s, { type = "move", col = 2 })
    eq(#(s.flags.dr_grudge or {}), 0); eq(s.hero.trophies, t0 + 2)
    s = mk("dr_cliff"); G.addItem(s, "dr_challenge_glove")
    s.board[1][2] = { kind = "enemy", id = "dr_bully", v = 2, zone = "front", dr_back = true }
    local g0 = s.hero.gold
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.armor, 2); eq(s.hero.gold, g0 + 4)
  end)

  test("dragons: ledge gives gold and a trophy, wind takes armor; goggles turn wind into a trophy", function()
    local s = mk("dr_cliff"); s.hero.armor = 5
    s.board[1][2] = { kind = "dr_ledge", v = 4 }
    local g0, t0 = s.hero.gold, s.hero.trophies
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.gold, g0 + 4); eq(s.hero.trophies, t0 + 1); eq(s.hero.armor, 3)
    s = mk("dr_cliff"); s.hero.armor = 5; G.addItem(s, "dr_goggles")
    s.board[1][2] = { kind = "trace", id = "dr_gust", v = 2 }
    t0 = s.hero.trophies
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.armor, 5); eq(s.hero.trophies, t0 + 1)
  end)

  test("dragons: shieldbearer gives armor, commandant grows per escaped rival up to +4", function()
    local s = mk("dr_cliff")
    s.board[1][2] = { kind = "enemy", id = "dr_shieldbearer", v = 3, zone = "passive" }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.armor, 2)
    s = mk("dr_cliff"); s.flags.dr_escaped = 2
    local boss = { kind = "boss", id = "dr_commandant", v = 15, trait = "dr_grudge" }
    G.BOSS_TRAITS.dr_grudge.turn(s, boss, 3, G); eq(boss.v, 17)
    G.BOSS_TRAITS.dr_grudge.turn(s, boss, 3, G); eq(boss.v, 17, "once")
    s.flags.dr_escaped = 9; boss = { kind = "boss", id = "dr_commandant", v = 15, trait = "dr_grudge" }
    G.BOSS_TRAITS.dr_grudge.turn(s, boss, 3, G); eq(boss.v, 19, "cap +4")
  end)

  test("dragons: wild dragon trial hurts, grants gifts up to 3, then max hp; saddle halves, jerky heals", function()
    local s = mk("dr_vale")
    s.board[1][2] = { kind = "dr_wild", v = 5 }
    G.act(s, { type = "move", col = 2 })
    local kin = G.itemCount(s, "dr_gift_kin") > 0 and 4 or 0
    eq(s.hero.hp, 25 + kin)
    local gifts = 0
    for _, it in ipairs(s.items) do if it.id:find("^dr_gift_") then gifts = gifts + 1 end end
    eq(gifts, 1)
    for _ = 1, 2 do clear(s); s.board[1][s.hero.col] = { kind = "dr_wild", v = 1 }; G.act(s, { type = "move", col = s.hero.col }) end
    gifts = 0
    for _, it in ipairs(s.items) do if it.id:find("^dr_gift_") then gifts = gifts + 1 end end
    eq(gifts, 3)
    local m0 = s.hero.maxHp
    clear(s); s.board[1][s.hero.col] = { kind = "dr_wild", v = 1 }; G.act(s, { type = "move", col = s.hero.col })
    eq(s.hero.maxHp, m0 + 2, "4th trial: +2 max hp")
    -- Седло: вдвое слабее; Вяленое мясо: +3 после испытания
    s = mk("dr_vale"); s.hero.hp = 20; G.addItem(s, "dr_saddle")
    s.board[1][2] = { kind = "dr_wild", v = 6 }
    G.act(s, { type = "move", col = 2 })
    kin = G.itemCount(s, "dr_gift_kin") > 0 and 4 or 0
    eq(s.hero.hp, 20 - 3 + kin, "saddle")
    s = mk("dr_vale"); s.hero.hp = 20; G.addItem(s, "dr_jerky")
    s.board[1][2] = { kind = "dr_wild", v = 6 }
    G.act(s, { type = "move", col = 2 })
    -- Дар родства + мясо = два предмета набора «Кровь»: лечение +1
    kin = G.itemCount(s, "dr_gift_kin") > 0 and (4 + 1) or 0
    eq(s.hero.hp, 20 - 6 + 3 + kin, "jerky")
  end)

  test("dragons: no more than 2 wild dragons per floor", function()
    local s = mk("dr_vale")
    local def = G.CARD_KINDS.dr_wild
    s.board[2][1] = { kind = "dr_wild", v = 3 }; s.board[3][3] = { kind = "dr_wild", v = 3 }
    for _ = 1, 20 do eq(def.make(s, G).kind, "gold") end
    clear(s); s.flags.dr_wildAt = s.level.idx; s.flags.dr_wildN = 1
    eq(def.make(s, G).kind, "dr_wild")
    s.flags.dr_wildN = 2
    eq(def.make(s, G).kind, "gold")
    s.flags.dr_wildAt = s.level.idx - 1
    eq(def.make(s, G).kind, "dr_wild", "new floor")
  end)

  test("dragons: hermit is cheaper per gift, elder weaker by 2 per gift, stormdrake blows armor", function()
    local s = mk("dr_vale")
    G.addItem(s, "dr_gift_wind"); G.addItem(s, "dr_gift_sight")
    s.board[1][2] = { kind = "enemy", id = "dr_hermit", v = 7, zone = "passive" }
    local m0 = s.hero.maxHp
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 30 - 5 + 1); eq(s.hero.maxHp, m0 + 1)
    local boss = { kind = "boss", id = "dr_elder", v = 18, trait = "dr_respect" }
    G.BOSS_TRAITS.dr_respect.turn(s, boss, 3, G); eq(boss.v, 14)
    G.BOSS_TRAITS.dr_respect.turn(s, boss, 3, G); eq(boss.v, 14, "once")
    s.hero.armor = 3; s.turn = 4
    boss = { kind = "boss", id = "dr_stormdrake", v = 8, trait = "dr_gale" }
    G.BOSS_TRAITS.dr_gale.turn(s, boss, 3, G); eq(boss.v, 9); eq(s.hero.armor, 2)
    s.turn = 5
    G.BOSS_TRAITS.dr_gale.turn(s, boss, 3, G); eq(boss.v, 9, "only every 2nd turn")
  end)

  test("dragons: gifts work", function()
    local s = mk("dr_vale")
    G.addItem(s, "dr_gift_stone")
    s.board[2][2] = { kind = "enemy", id = "dr_whelp", v = 4, zone = "front" }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 27, "stone: -1")
    s = mk("dr_vale"); local v0 = G.visibleRows(s)
    G.addItem(s, "dr_gift_wind"); eq(G.visibleRows(s), v0 + 1)
    s = mk("dr_vale"); local m0 = s.hero.maxHp
    G.addItem(s, "dr_gift_kin"); eq(s.hero.maxHp, m0 + 4)
    s.hero.hp = 20
    s.board[1][2] = { kind = "enemy", id = "dr_gargoyle", v = 5, zone = "passive" }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 17)
    s = mk("dr_vale"); G.addItem(s, "dr_gift_flame"); s.turn = 3
    s.board[3][1] = { kind = "enemy", id = "dr_gargoyle", v = 9, zone = "passive" }
    s.board[3][3] = { kind = "enemy", id = "dr_vulture", v = 2, zone = "passive" }
    G.act(s, { type = "move", col = 2 })   -- конец хода 3
    local _, _, g = find(s, function(x) return x.id == "dr_gargoyle" end)
    eq(g.v, 6)
  end)

  test("dragons: drainer feeds spawn (cap +3) and takes it down when it falls; rune knife", function()
    local s = mk("dr_border")
    local husk = { kind = "enemy", id = "dr_husk", v = 2, zone = "front" }
    local root = { kind = "enemy", id = "dr_blightroot", v = 2, zone = "passive" }
    local dr = { kind = "enemy", id = "dr_drainer", v = 3, zone = "passive" }
    s.board[3][1] = husk; s.board[3][3] = root; s.board[2][2] = dr
    local def = G.Enemies.list.dr_drainer
    for t = 0, 9 do s.turn = t; def.onTurn(s, dr, 2, 2, G) end
    eq(husk.v, 5, "fed up to +3"); eq(root.v, 2, "root is not spawn")
    -- победа над Иссушителем: порождения падают
    s = mk("dr_border"); G.addItem(s, "dr_rune_knife")
    s.board[1][2] = { kind = "enemy", id = "dr_drainer", v = 3, zone = "passive" }
    local h1 = { kind = "enemy", id = "dr_husk", v = 5, zone = "front" }
    local h2 = { kind = "enemy", id = "dr_bonewyrm", v = 7, zone = "fan" }
    s.board[2][1] = h1; s.board[3][3] = h2
    s.board[3][1] = { kind = "enemy", id = "dr_gargoyle", v = 4, zone = "passive" }
    local k0 = s.stats.kills
    G.act(s, { type = "move", col = 2 })
    eq(s.stats.kills, k0 + 3)
    assert(not find(s, function(x) return x == h1 or x == h2 end), "spawn gone")
    assert(find(s, function(x) return x.id == "dr_gargoyle" end), "others stay")
    eq(s.hero.armor, 3); eq(s.hero.mana, 1 + 2)
  end)

  test("dragons: ward stone hits only dark monsters, clears blight, else gives armor", function()
    local s = mk("dr_border")
    G.addStatus(s, "dr_blight", 3)
    s.board[1][2] = { kind = "dr_ward" }
    local hk = { kind = "enemy", id = "dr_husk", v = 2, zone = "passive" }
    s.board[2][1] = hk
    s.board[2][3] = { kind = "enemy", id = "dr_gargoyle", v = 5, zone = "passive" }
    s.board[3][2] = { kind = "enemy", id = "dr_blightroot", v = 10, zone = "passive" }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.st.dr_blight, 0)
    eq(s.board[1][3].v, 5, "gargoyle untouched"); eq(s.board[2][2].v, 8, "root hit by 2")
    assert(not find(s, function(x) return x == hk end), "husk dead")
    eq(s.hero.armor, 0)
    s = mk("dr_border")
    s.board[1][2] = { kind = "dr_ward" }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.armor, 2)
    -- Осколок: камень бьёт на 2 сильнее
    s = mk("dr_border"); G.addItem(s, "dr_ward_shard")
    s.board[1][2] = { kind = "dr_ward" }
    s.board[3][2] = { kind = "enemy", id = "dr_blightroot", v = 10, zone = "passive" }
    G.act(s, { type = "move", col = 2 })
    eq(s.board[2][2].v, 6)
  end)

  test("dragons: blight drains mana, then hp (not below 1); shard blocks it", function()
    local s = mk("dr_border")
    s.hero.mana = 1
    G.addStatus(s, "dr_blight", 3)
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.mana, 0); eq(s.hero.st.dr_blight, 2)
    clear(s); G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 29); eq(s.hero.st.dr_blight, 1)
    clear(s); G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 28); eq(s.hero.st.dr_blight, 0)
    clear(s); G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 28)
    s = mk("dr_border"); s.hero.hp = 1; G.addStatus(s, "dr_blight", 2)
    G.act(s, { type = "move", col = 2 }); eq(s.hero.hp, 1); eq(s.over, false)
    -- Мёртвая земля: Иссушение +2
    s = mk("dr_border"); s.hero.mana = 5
    s.board[1][2] = { kind = "trace", id = "dr_ash", v = 2 }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.st.dr_blight, 1); eq(s.hero.mana, 4)
    s = mk("dr_border"); G.addItem(s, "dr_ward_shard")
    G.addStatus(s, "dr_blight", 2)
    eq(s.hero.st.dr_blight, 0); eq(s.hero.armor, 1)
  end)

  test("dragons: renegade drains mana, blightlord grows while spawn is visible (cap +6)", function()
    local s = mk("dr_border"); s.hero.mana = 2
    local boss = { kind = "boss", id = "dr_renegade", v = 8, trait = "dr_drain" }
    for _ = 1, 3 do G.BOSS_TRAITS.dr_drain.turn(s, boss, 3, G) end
    eq(s.hero.mana, 0); eq(boss.v, 10)
    boss = { kind = "boss", id = "dr_blightlord", v = 15, trait = "dr_harvest" }
    G.BOSS_TRAITS.dr_harvest.turn(s, boss, 3, G); eq(boss.v, 15, "no spawn")
    s.board[2][1] = { kind = "enemy", id = "dr_ashhound", v = 3, zone = "front" }
    for _ = 1, 10 do G.BOSS_TRAITS.dr_harvest.turn(s, boss, 3, G) end
    eq(boss.v, 21)
  end)

  test("dragons: war horn and wing shadow; scale coat; mentor blade", function()
    local s = mk("dr_cliff"); G.addItem(s, "dr_war_horn")
    s.hero.hp = 12
    s.board[2][2] = { kind = "enemy", id = "dr_bully", v = 4, zone = "front" }
    s.board[3][1] = { kind = "enemy", id = "dr_gargoyle", v = 6, zone = "passive" }
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.hp, 8)
    eq(s.hero.st.dr_wing, 2, "3, minus one tick")
    local _, _, g = find(s, function(x) return x.id == "dr_gargoyle" end)
    eq(g.v, 2)
    -- Тень крыла: удар −2
    clear(s); s.board[2][s.hero.col] = { kind = "enemy", id = "dr_vulture", v = 5, zone = "front" }
    G.act(s, { type = "move", col = s.hero.col })
    eq(s.hero.hp, 5)
    s = mk("dr_cliff"); G.addItem(s, "dr_scale_coat")
    s.board[2][2] = { kind = "enemy", id = "dr_bully", v = 6, zone = "front" }
    G.act(s, { type = "move", col = 2 }); eq(s.hero.hp, 26)
    s = mk("dr_cliff"); G.addItem(s, "dr_mentor_blade")
    s.board[1][2] = { kind = "enemy", id = "dr_gargoyle", v = 7, zone = "passive" }
    G.act(s, { type = "move", col = 2 }); eq(s.hero.hp, 26)
  end)

  test("dragons: rider set and bond mark", function()
    local s = mk("dr_vale")
    G.addItem(s, "dr_goggles"); G.addItem(s, "dr_jacket")
    s.board[1][2] = { kind = "enemy", id = "dr_gargoyle", v = 5, zone = "passive" }
    local a0 = s.hero.armor
    G.act(s, { type = "move", col = 2 })
    eq(s.hero.armor, 1, "jacket armor absorbed, set bonus: +1 for a 5+ kill")
    s = mk("dr_vale"); G.addItem(s, "dr_bond_mark"); G.addItem(s, "dr_gift_stone")
    G.fire(s, "onLevelStart", {})
    eq(s.hero.mana, 2); eq(s.hero.armor, 1)
  end)

  test("dragons: towers have own items only there; gifts never drop by themselves", function()
    for _, lid in ipairs({ "dr_cliff", "dr_vale", "dr_border" }) do
      local s = G.new({ seed = 9, tower = lid })
      for _ = 1, 400 do
        local id = G.rollItem(s)
        if id then
          local d = G.Items.list[id]
          assert(d.pool ~= false, "pool=false dropped: " .. id)
          assert(not d.level or d.level == lid, id .. " in " .. lid)
        end
      end
    end
  end)
end
