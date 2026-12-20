-- Тесты ядра: luajit tests/run.lua
package.path = "./?.lua;" .. package.path
local G = require("core.game")
local RNG = require("core.rng")

local passed, failed = 0, 0
local function test(name, fn)
  local ok, err = pcall(fn)
  if ok then passed = passed + 1 else failed = failed + 1; print("FAIL " .. name .. ": " .. tostring(err)) end
end
local function eq(a, b, msg) if a ~= b then error((msg or "") .. " expected " .. tostring(b) .. " got " .. tostring(a), 2) end end

-- нейтральное поле для сценариев (пустые клетки теперь непроходимы, поэтому — золото 0)
local function filler() return { kind = "gold", v = 0 } end
local function blank(s)
  for r = 1, G.STORED_ROWS do s.board[r] = { filler(), filler(), filler() } end
  s.level.rowsTotal = 999
end

test("pickup cards show the value they will really give", function()
  local s = G.new({ seed = 7 })
  local card = { kind = "shield", v = 5 }
  eq(G.pickValue(s, card), 5)
  G.addItem(s, "rivets")
  eq(G.pickValue(s, card), 7)
  s.hero.armor = 0
  G.addItem(s, "rivets")
  local before = s.hero.armor
  local shown = G.pickValue(s, card)
  G.setArmor(s, card.v + G.mod(s, "shieldBonus"), "shield")
  eq(s.hero.armor, shown)
  assert(before ~= shown)
end)

test("no duplicate cards in a row", function()
  local function check(s)
    for r = 1, G.STORED_ROWS do
      local seen = {}
      for c = 1, G.COLS do
        local card = s.board[r][c]
        if G.walkable(card) and card.kind ~= "boss" and card.kind ~= "shrine" and card.kind ~= "trace" and card.kind ~= "toxin" and card.id ~= "rat" then -- следы боя и призыв крыс не в счёт
          local k = G.sameKey(card)
          if seen[k] then error("dup " .. k .. " in row " .. r) end
          seen[k] = true
        end
      end
    end
  end
  for seed = 1, 60 do
    local s = G.new({ seed = seed })
    local rng = RNG.new(seed)
    for _ = 1, 120 do
      if s.over then break end
      if not s.pending then check(s) end
      local l = G.legal(s)
      if #l == 0 then break end
      G.act(s, l[RNG.int(rng, 1, #l)])
    end
  end
end)

test("boss takes effect damage and can be finished by effects", function()
  local s = G.new({ seed = 1 }); blank(s)
  local boss = { kind = "boss", id = "rat_king", v = 10, name = "B" }
  s.board[2] = { boss, boss, boss }
  G.damageAdjacent(s, 2, 2, "test")
  eq(boss.v, 8, "adjacent hits boss once")
  G.damageVisibleEnemies(s, 3, "test")
  eq(boss.v, 5, "visible damage hits boss once")
  G.damageVisibleEnemies(s, 99, "test")
  eq(boss.v, 0, "effects bring boss to 0")
  G.damageVisibleEnemies(s, 5, "test")
  eq(boss.v, 0, "no negative boss power")
end)

test("every item works in random games", function()
  local ids = {}
  for id in pairs(G.Items.list) do ids[#ids + 1] = id end
  table.sort(ids)
  for i, id in ipairs(ids) do
    local s = G.new({ seed = 100 + i })
    G.addItem(s, id); G.addItem(s, id)
    local rng = RNG.new(i)
    for _ = 1, 60 do
      if s.over then break end
      local l = G.legal(s)
      if #l == 0 then break end
      local ok, err = pcall(G.act, s, l[RNG.int(rng, 1, #l)])
      if not ok then error(id .. ": " .. tostring(err)) end
    end
  end
end)

test("sets activate at 2 and 4 items", function()
  local s = G.new({ seed = 2 })
  s.items = {}
  eq(G.mod(s, "bladeBonus"), 0)
  G.addItem(s, "throwing_knife"); G.addItem(s, "hunter_bow")
  eq(G.mod(s, "bladeBonus"), 1, "2-piece")
  G.addItem(s, "hungry_blade"); G.addItem(s, "frost_amulet")
  eq(G.mod(s, "bladeRepeat"), 1, "4-piece")
end)

test("twin rune repeats power, blood seal pays with hp", function()
  local s = G.new({ seed = 3 }); blank(s)
  s.items = {}
  local boss = { kind = "boss", id = "rat_king", v = 20, name = "B" }
  s.board[2] = { boss, boss, boss }
  s.hero.power = "spark"; s.hero.mana = 6 -- руна близнецов: умение дороже на 2
  G.addItem(s, "twin_rune")
  G.act(s, { type = "power" })
  eq(boss.v, 16, "spark twice")
  G.addItem(s, "blood_seal")
  s.hero.mana = 0; s.hero.hp = 14; s.hero.maxHp = 14
  eq(G.canUsePower(s), true)
end)

test("novice bonus per hero", function()
  local M = require("core.meta")
  local p = M.newProfile()
  eq(M.isNovice(p, "poisoner"), true)
  for i = 1, 3 do M.recordRun(p, G.new({ seed = i, hero = "wanderer" }), "d0") end
  eq(M.isNovice(p, "wanderer"), false, "wanderer after 3 runs")
  eq(M.isNovice(p, "poisoner"), true, "poisoner still novice")
end)

test("spawned blades and shuffles never go past the boss", function()
  for seed = 1, 40 do
    local s = G.new({ seed = seed }); blank(s)
    local boss = { kind = "boss", id = "rat_king", v = 10, name = "B" }
    s.board[2] = { boss, boss, boss }
    s.board[3] = { G.PATH(), G.PATH(), G.PATH() }
    s.board[4] = { G.PATH(), G.PATH(), G.PATH() }
    s.level.rowsTotal = s.level.rowCursor - G.STORED_ROWS + 2 -- босс во 2-м ряду
    for _ = 1, 5 do G.spawnBlade(s) end
    G.shuffleVisible(s)
    for r = 3, G.STORED_ROWS do
      for c = 1, G.COLS do eq(s.board[r][c].kind, "path", "row " .. r .. " col " .. c .. " behind boss") end
    end
  end
end)

test("effect kill counts as victory", function()
  local s = G.new({ seed = 5 }); blank(s); s.items = {}
  G.addItem(s, "piggy")
  local g0 = s.hero.gold
  s.board[2][2] = { kind = "enemy", id = "rat", v = 2, zone = "front" }
  G.hitEnemy(s, 2, 2, 5, "blade")
  eq(s.hero.gold, g0 + 1, "piggy from blade kill")
end)

test("every non-cursed item belongs to a set and set order lists all sets", function()
  local order = {}
  for _, id in ipairs(G.Items.setOrder) do order[id] = true end
  for id in pairs(G.Items.sets) do assert(order[id], "set missing in setOrder: " .. id) end
  for id, d in pairs(G.Items.list) do
    if not d.cursed then assert(d.set and G.Items.sets[d.set], "no set: " .. id) end
  end
end)

test("lantern converts blindness into mana, bone broker pays with trophies", function()
  local s = G.new({ seed = 6 }); blank(s); s.items = {}
  G.addItem(s, "lantern"); s.hero.mana = 0
  G.addStatus(s, "blind", 2)
  eq(s.hero.st.blind, 0); eq(s.hero.mana, 2)
  G.addItem(s, "bone_broker"); s.hero.gold = 3; s.hero.trophies = 10
  assert(G.canAfford(s, { price = 8, cur = "gold" }))
end)

test("rarity tiers all present", function()
  local c = {}
  for _, d in pairs(G.Items.list) do if not d.cursed then c[d.rarity] = (c[d.rarity] or 0) + 1 end end
  for _, r in ipairs({ "common", "rare", "epic", "legendary" }) do if not c[r] or c[r] < 5 then error("few " .. r) end end
end)

test("rng deterministic", function()
  local a, b = RNG.new(42), RNG.new(42)
  for i = 1, 100 do eq(RNG.int(a, 1, 1000), RNG.int(b, 1, 1000)) end
end)

test("same seed same game", function()
  local s1, s2 = G.new({ seed = 5 }), G.new({ seed = 5 })
  for i = 1, 30 do
    if s1.over then break end
    local a = G.legal(s1)[1]
    G.act(s1, a); G.act(s2, a)
  end
  eq(s1.hero.hp, s2.hero.hp); eq(s1.hero.gold, s2.hero.gold); eq(s1.turn, s2.turn)
end)

test("step on enemy: armor first, trophies", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.armor = 10, 2
  s.board[1][2] = { kind = "enemy", id = "rat", v = 5, zone = "front" }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.armor, 0); eq(s.hero.hp, 7); eq(s.hero.trophies, 5)
end)

test("enemy in front attacks at end of turn and vanishes", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.armor = 10, 0
  s.board[2][2] = { kind = "enemy", id = "rat", v = 3, zone = "front" }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.hp, 7)
  assert(s.board[1][2].kind ~= "path", "attacker is replaced, no hole")
end)

test("front enemy does not hit diagonal, fan does", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.armor = 10, 0
  s.board[2][1] = { kind = "enemy", id = "rat", v = 3, zone = "front" }
  s.board[2][3] = { kind = "enemy", id = "bat", v = 2, zone = "fan" }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.hp, 8)
  eq(s.board[1][1].kind, "enemy")
end)

test("enemies two rows ahead never attack (no hits through cards or gaps)", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.armor = 10, 0
  s.board[2][2] = { kind = "merchant" }
  s.board[3][2] = { kind = "enemy", id = "spearman", v = 4, zone = "fan" }
  G.act(s, { type = "move", col = 1 })
  eq(s.hero.hp, 10)
end)

test("stealth blocks attack", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.armor = 10, 0
  s.hero.st.stealth = 2
  s.board[2][2] = { kind = "enemy", id = "rat", v = 3, zone = "front" }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.hp, 10)
  eq(s.board[1][2].kind, "enemy")
end)

test("poison never kills", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp = 2; s.hero.st.poison = 10
  for i = 1, 5 do blank(s); G.act(s, { type = "move", col = 2 }) end
  eq(s.hero.hp, 1); eq(s.over, false)
end)

test("shield replaces armor; anvil stacks", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.armor = 6
  s.board[1][2] = { kind = "shield", v = 3 }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.armor, 3)
  G.addItem(s, "anvil")
  s.board[1][2] = { kind = "shield", v = 3 }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.armor, 6)
end)

test("power spark damages visible enemies", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.mana = 5
  s.board[1][1] = { kind = "enemy", id = "rat", v = 2, zone = "front" }
  s.board[3][3] = { kind = "enemy", id = "rat", v = 5, zone = "front" }
  s.board[4][3] = { kind = "enemy", id = "rat", v = 5, zone = "front" } -- туман, не видно
  G.act(s, { type = "power" })
  local d = s.board[1][1]; assert(d.kind ~= "path" and d.kind ~= "enemy", "killed enemy leaves loot"); eq(s.board[3][3].v, 3); eq(s.board[4][3].v, 5); eq(s.hero.mana, 1)
end)

test("chest opens choice and continues turn", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.board[1][2] = { kind = "chest" }
  G.act(s, { type = "move", col = 2 })
  assert(s.pending and #s.pending.options == 3)
  local t = s.turn
  G.act(s, { type = "choose", idx = 1 })
  eq(s.pending, nil); eq(s.turn, t + 1)
end)

test("boss kill -> reward -> next level", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp = 30
  local boss = { kind = "boss", id = "x", v = 9, name = "X" }
  s.board[1] = { boss, boss, boss }
  G.act(s, { type = "move", col = 1 })
  assert(s.pending and s.pending.kind == "boss_reward")
  G.act(s, { type = "choose", idx = 0 })
  eq(s.level.idx, 2)
end)

test("second wind revives once", function()
  local s = G.new({ seed = 1 }); blank(s)
  G.addItem(s, "second_wind")
  s.hero.hp, s.hero.armor = 3, 0
  s.board[1][2] = { kind = "enemy", id = "rat", v = 9, zone = "front" }
  G.act(s, { type = "move", col = 2 })
  eq(s.over, false); assert(s.hero.hp > 0)
end)

test("no holes ever: whole runs", function()
  for seed = 1, 200 do
    local s = G.new({ seed = seed, hero = ({ "wanderer", "poisoner", "necromancer" })[seed % 3 + 1] })
    local guard = 0
    while not s.over and guard < 400 do
      guard = guard + 1
      local acts = G.legal(s)
      if not s.pending then
        local L = s.level
        for r = 1, G.STORED_ROWS do
          if L.rowCursor - G.STORED_ROWS + r < L.rowsTotal then
            for c = 1, G.COLS do
              if s.board[r][c].kind == "path" then error("seed " .. seed .. " turn " .. s.turn .. ": hole at " .. r .. "," .. c) end
            end
          end
        end
        local n, hx = 0, G.heroLane(s)
        for _, a in ipairs(acts) do if a.type == "move" then n = n + 1 end end
        local reach = 0
        for c = 1, G.COLS do if math.abs(c - hx) <= 1 and s.board[1][c].kind ~= "none" then reach = reach + 1 end end
        eq(n, reach, "all neighbours walkable")
        assert(n >= 1, "always a move")
      end
      G.act(s, acts[(seed + guard) % #acts + 1])
    end
  end
end)

test("gap rows: one empty slot at any position, never walkable", function()
  local found, at = 0, {}
  for seed = 1, 60 do
    local s = G.new({ seed = seed })
    for i = 1, 40 do
      if s.over then break end
      if not s.pending then
        local gaps = 0
        for c = 1, G.COLS do if s.board[1][c].kind == "none" then gaps = gaps + 1; at[c] = true; assert(not G.canMove(s, c)) end end
        assert(gaps <= 1, "at most one gap")
        if gaps == 1 then found = found + 1 end
      end
      G.act(s, G.legal(s)[1])
    end
  end
  assert(found > 20 and at[1] and at[2] and at[3], "gaps appear everywhere: " .. found)
end)

test("preview does not mutate", function()
  local s = G.new({ seed = 3 })
  local hp, rng = s.hero.hp, s.rng.s
  G.preview(s, { type = "move", col = 1 })
  eq(s.hero.hp, hp); eq(s.rng.s, rng)
end)

test("full random games terminate", function()
  for seed = 1, 50 do
    local s = G.new({ seed = seed })
    local r = RNG.new(seed)
    local n = 0
    while not s.over and n < 3000 do
      local acts = G.legal(s)
      G.act(s, acts[RNG.int(r, 1, #acts)])
      n = n + 1
    end
    assert(s.over, "game did not end, seed " .. seed)
  end
end)

local M = require("core.meta")

test("locked items never roll", function()
  local p = M.newProfile()
  local locked = M.lockedItems(p)
  local s = G.new({ seed = 9, locked = locked })
  for i = 1, 300 do
    local id = G.rollItem(s, {})
    assert(not (id and locked[id]), "rolled locked " .. tostring(id))
  end
end)

test("xp levels unlock track rewards", function()
  local p = M.newProfile()
  local ups = M.addXp(p, 2000)
  assert(#ups >= 4)
  assert(M.heroUnlocked(p, "poisoner"))
  assert(p.unlocked.soft_boots)
end)

test("recordRun: achievements, quests, xp", function()
  local p = M.newProfile()
  local s = G.new({ seed = 2 })
  s.stats.kills = 12; s.stats.bosses = 1; s.over = true
  local rep = M.recordRun(p, s, "2026-12-07")
  assert(p.ach.first_blood and p.ach.boss1)
  assert(rep.xp > 0 and p.runs == 1)
  local rep2 = M.recordRun(p, s, "2026-12-07")
  for _, a in ipairs(rep2.ach) do assert(a.id ~= "first_blood", "achievement granted twice") end
end)

test("daily quests deterministic and distinct", function()
  local a, b = M.questsFor("2026-12-07"), M.questsFor("2026-12-07")
  eq(a[1].id, b[1].id); eq(a[3].id, b[3].id)
  assert(a[1].id ~= a[2].id and a[2].id ~= a[3].id and a[1].id ~= a[3].id)
end)

test("ascension rules apply", function()
  local s0 = G.new({ seed = 4 })
  local s8 = G.new({ seed = 4, asc = 8 })
  eq(s8.hero.maxHp, s0.hero.maxHp - 2)
  eq(s8.level.boss.v, s0.level.boss.v + 2)
  assert(G.itemCount(s8, "rusty_chain") == 1)
end)

test("win unlocks next difficulty of the level", function()
  local p = M.newProfile()
  local s = G.new({ seed = 2 }); s.over, s.won = true, true
  local rep = M.recordRun(p, s, nil)
  eq(M.diffOpen(p, "tower"), 2); eq(rep.diffUnlocked, 2)
  assert(rep.coins > 0 and p.coins == rep.coins)
  local h = G.new({ seed = 2, diff = 2 }); h.over, h.won = true, true
  eq(h.asc, 4)
  M.recordRun(p, h, nil)
  eq(M.diffOpen(p, "tower"), 3)
  -- бесконечная без сложностей
  local e = G.new({ seed = 2, tower = "endless" }); e.over = true
  M.recordRun(p, e, nil)
  eq(M.diffOpen(p, "endless"), 1)
end)

test("difficulties map to ascension; levels and old modes", function()
  eq(G.new({ seed = 1, diff = 3 }).asc, 8)
  eq(G.new({ seed = 1, asc = 5 }).diff, 2)
  local e = G.new({ seed = 1, mode = "endless" })
  eq(e.tower, "endless"); eq(G.endless(e), true); eq(e.season, "dungeon")
  local t = G.new({ seed = 1, tower = "tower" })
  eq(G.floors(t), 10); eq(t.mode, "tower")
  -- старое сохранение без s.tower
  t.tower = nil; t.mode = "endless"; eq(G.endless(t), true)
end)

test("old profile migrates to level records", function()
  local p = M.newProfile(); p.towers = nil
  p.bestLevel, p.bestEndless, p.maxAsc, p.wins = 7, 15, 5, 3
  M.migrate(p)
  eq(p.towers.tower.best, 7); eq(p.towers.endless.best, 15); eq(p.towers.tower.open, 3)
  local q = M.newProfile(); q.towers = nil; q.maxAsc = 1; M.migrate(q); eq(q.towers.tower.open, 2)
end)

test("seasonal items only in their season", function()
  local Items = G.Items
  Items.list.__test_ny = { name = "t", rarity = "common", season = "newyear", desc = "" }
  local s = G.new({ seed = 1 })
  for i = 1, 300 do assert(G.rollItem(s, { _exact = "common" }) ~= "__test_ny") end
  Items.list.__test_ny = nil
end)

test("necromancer powers", function()
  local s = G.new({ seed = 1, hero = "necromancer", power = "raise_dead" }); blank(s)
  s.hero.mana = 10; s.hero.armor = 0
  s.board[2][1] = { kind = "enemy", id = "rat", v = 3, zone = "front" }
  s.board[2][3] = { kind = "enemy", id = "rat", v = 5, zone = "front" }
  G.act(s, { type = "power" })
  local d = s.board[2][1]; assert(d.kind ~= "path" and d.kind ~= "enemy")
  eq(s.hero.armor, 6) -- 3 + 2 от умения, +1 от Колчана: падение от умения — тоже победа
end)

test("run save/load roundtrip keeps playing", function()
  local Ser = require("core.serialize")
  local s = G.new({ seed = 7, locked = M.lockedItems(M.newProfile()), asc = 2 })
  for i = 1, 15 do if s.over then break end; G.act(s, G.legal(s)[1]) end
  local s2 = Ser.load(Ser.dump(s))
  eq(s2.hero.hp, s.hero.hp); eq(s2.asc, 2); assert(s2.locked.pact)
  for i = 1, 30 do
    if s.over then break end
    local a = G.legal(s)[1]
    G.act(s, a); G.act(s2, a)
  end
  eq(s2.hero.hp, s.hero.hp); eq(s2.turn, s.turn)
end)

test("tower: floors 3,6,9 are shrines, 10 is final boss", function()
  local s = G.new({ seed = 1 })
  assert(G.isShrine(s, 3) and G.isShrine(s, 6) and G.isShrine(s, 9))
  assert(not G.isShrine(s, 10) and G.isFinal(s, 10) and not G.isShrine(s, 4))
  local e = G.new({ seed = 1, mode = "endless" })
  assert(G.isShrine(e, 12) and not G.isFinal(e, 10))
end)

test("shrine row -> 3 blessings, no skip, applies", function()
  local s = G.new({ seed = 2 }); blank(s)
  local sh = { kind = "shrine" }
  s.board[1] = { sh, sh, sh }
  G.act(s, { type = "move", col = 2 })
  assert(s.pending and s.pending.kind == "shrine" and #s.pending.options == 3 and not s.pending.canSkip)
  local idx = s.level.idx
  local mhp = s.hero.maxHp
  local o = s.pending.options[1]
  G.act(s, { type = "choose", idx = 1 })
  eq(s.level.idx, idx + 1)
  if o.id == "vigor" then eq(s.hero.maxHp, mhp + 3) end
end)

test("boss gives ash; extra choice upgrade; start upgrades", function()
  local s = G.new({ seed = 1, upg = { vit = 2, armor = 1, gold = 1, choice = 1 } })
  local base = G.new({ seed = 1 })
  eq(s.hero.maxHp, base.hero.maxHp + 2); eq(s.hero.armor, base.hero.armor + 1); eq(s.hero.gold, 5)
  blank(s); s.hero.hp = 40
  local boss = { kind = "boss", id = "x", v = 3, name = "X" }
  s.board[1] = { boss, boss, boss }
  G.act(s, { type = "move", col = 2 })
  assert(s.ash > 0, "ash")
  eq(#s.pending.options, 4)
end)

test("endless never wins; ash goes to profile; buying upgrades", function()
  local s = G.new({ seed = 3, mode = "endless" })
  for i = 1, 12 do
    blank(s); s.hero.hp = 999
    if s.level.shrine then local sh = { kind = "shrine" }; s.board[1] = { sh, sh, sh }
    else local b = { kind = "boss", id = "x", v = 1, name = "X" }; s.board[1] = { b, b, b } end
    G.act(s, { type = "move", col = 2 })
    G.act(s, { type = "choose", idx = s.pending.canSkip and 0 or 1 })
  end
  eq(s.over, false); eq(s.level.idx, 13)
  local p = M.newProfile()
  s.over = true
  local rep = M.recordRun(p, s, nil)
  eq(p.ash, s.ash); eq(p.bestEndless, 13); assert(rep.ash > 0)
  p.ash = 10
  assert(M.buyUpgrade(p, "vit")); eq(M.upgLevel(p, "vit"), 1); eq(p.ash, 7)
  assert(not M.buyUpgrade(p, "choice"))
end)

test("attacker leaves its trace; passive enemies never strike first", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.armor = 20, 0
  s.board[2][2] = { kind = "enemy", id = "slime", v = 3, zone = "front", status = "poison" }
  G.act(s, { type = "move", col = 2 })
  assert(s.hero.hp <= 17, "slime hit")
  eq(s.board[1][2].kind, "toxin"); eq(s.board[1][2].v, 2)
  s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.armor = 20, 0
  s.board[2][2] = { kind = "enemy", id = "imp", v = 3, zone = "fan" }
  G.act(s, { type = "move", col = 2 })
  eq(s.board[1][2].kind, "trace"); eq(s.board[1][2].id, "fire")
  local hp = s.hero.hp
  blank(s); s.board[1][2] = G.traceFor(s, { id = "imp" })
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.hp, hp - 3)
  s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.armor = 20, 0
  s.board[2][2] = { kind = "enemy", id = "skeleton", v = 5, zone = "passive" }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.hp, 20); eq(s.board[1][2].kind, "enemy")
end)

test("each floor type has its own enemies", function()
  local seen = {}
  for _, b in ipairs(G.Enemies.biomes) do
    -- в Подземелье у каждого типа этажа свои монстры; сезонные этажи берут из общего пула сезона
    for _, id in ipairs(b.pool) do
      if not b.season then assert(not seen[id], id .. " in two biomes"); seen[id] = true end
      assert(G.Enemies.list[id], id)
    end
    assert(b.bg and b.name)
  end
end)

test("merchant reroll costs gold and grows", function()
  local s = G.new({ seed = 3, hero = "wanderer" }); blank(s)
  s.hero.gold = 30
  s.board[1][2] = { kind = "merchant" }
  G.act(s, { type = "move", col = 2 })
  eq(s.pending.kind, "merchant")
  local c1 = G.rerollCost(s)
  assert(c1 and c1 > 0)
  local before = s.pending.options[1].id
  G.act(s, { type = "reroll" })
  eq(s.hero.gold, 30 - c1)
  assert(s.pending.options[1].id ~= before, "new item")
  eq(G.rerollCost(s), c1 + 2)
  s.hero.gold = 0
  eq(G.canReroll(s), false)
end)

test("rituals: gift, omen, free rerolls", function()
  local s = G.new({ seed = 5, hero = "wanderer", ritual = "gift" })
  eq(s.pending.kind, "ritual_gift"); eq(#s.pending.options, 3); eq(s.pending.canSkip, false)
  local cursed = false
  for _, it in ipairs(s.items) do if G.Items.list[it.id].cursed then cursed = true end end
  assert(cursed, "gift comes with a curse")
  local id = s.pending.options[2].id
  local turn = s.turn
  G.act(s, { type = "choose", idx = 2 })
  eq(s.pending, nil); eq(s.turn, turn, "no turn spent")
  local has = false
  for _, it in ipairs(s.items) do if it.id == id then has = true end end
  assert(has, "gift item taken")
  s = G.new({ seed = 5, hero = "wanderer", ritual = "omen" })
  eq(s.pending.options[1].t, "omen")
  local set = s.pending.options[1].set
  G.act(s, { type = "choose", idx = 1 })
  eq(s.flags.omenSet, set)
  s = G.new({ seed = 5, hero = "wanderer", ritual = "reroll" }); blank(s)
  s.hero.gold = 0
  s.board[1][2] = { kind = "chest" }
  G.act(s, { type = "move", col = 2 })
  eq(G.rerollCost(s), 0)
  G.act(s, { type = "reroll" })
  eq(s.flags.freeRerolls, G.RITUAL_REROLLS - 1)
  local M = require("core.meta")
  local p = M.newProfile(); p.ash = 7
  eq(M.payRitual(p, "gift"), true); eq(p.ash, 2); eq(M.payRitual(p, "reroll"), false)
  -- у каждого ритуала есть и бонус, и цена
  for _, r in ipairs(M.RITUALS) do assert(r.plus and r.minus, r.id) end
  local g = G.new({ seed = 5, hero = "wanderer", ritual = "glass" })
  eq(g.hero.maxHp, G.new({ seed = 5, hero = "wanderer" }).hero.maxHp - G.PACT.glass_hp)
end)

test("new year: levels, biomes, final boss, gifts", function()
  local S = G.Seasons
  for _, lid in ipairs(S.list.newyear.levels) do
    local L = S.level(lid)
    for _, b in ipairs(L.biomes) do assert(G.Enemies.biomeIdx[b], b) end
    local found = false
    for _, b in ipairs(G.Enemies.bosses) do if b.id == L.final then found = true end end
    assert(found, L.final)
    local s = G.new({ seed = 3, tower = lid })
    eq(s.season, "newyear"); eq(G.floors(s), 10)
    eq(G.Enemies.biomes[s.level.biome].season, "newyear")
  end
  -- подарок: польза или мимик, детерминированно по зерну
  local s = G.new({ seed = 5, tower = "ny_forest" }); blank(s)
  s.hero.hp, s.hero.maxHp, s.hero.armor = 40, 40, 0
  local kinds = {}
  for i = 1, 60 do local g = G.openGift(s); kinds[g.kind] = true end
  assert(kinds.enemy and kinds.gold and kinds.potion, "gift contents vary")
  s.board[1][2] = { kind = "gift" }
  G.act(s, { type = "move", col = 2 })
  eq(s.turn, 1)
end)

test("new year: chill halves potions, toys hit twice, ice slides", function()
  local s = G.new({ seed = 1, tower = "ny_forest" }); blank(s)
  s.hero.hp, s.hero.maxHp = 10, 40
  G.addStatus(s, "chill", 2)
  s.board[1][2] = { kind = "potion", v = 8 }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.hp, 14)
  -- игрушка 4: два удара по 2, броня 1 гасит по 1 с каждого? броня тратится
  s = G.new({ seed = 1, tower = "ny_workshop" }); blank(s)
  s.hero.hp, s.hero.armor = 20, 0
  s.board[2][2] = { kind = "enemy", id = "ny_soldier", v = 4, zone = "front" }
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.hp, 16)
  -- наледь: шаг на неё — и ещё один шаг прямо
  s = G.new({ seed = 1, tower = "ny_caves" }); blank(s)
  s.board[1][2] = { kind = "trace", id = "ice", v = 0 }
  s.board[2][2] = { kind = "gold", v = 5 }
  local g0, t0 = s.hero.gold, s.turn
  G.act(s, { type = "move", col = 2 })
  eq(s.hero.gold, g0 + 5); eq(s.turn, t0 + 2)
end)

test("mirror monsters reflect power damage to the hero", function()
  local s = G.new({ seed = 1 }); blank(s)
  s.hero.hp, s.hero.maxHp, s.hero.armor = 20, 20, 1
  s.board[2][1] = { kind = "enemy", id = "mirror_golem", v = 5, zone = "passive" }
  s.board[2][3] = { kind = "enemy", id = "golem", v = 5, zone = "passive" }
  -- урон умения: монстр слабеет, герой получает столько же (броня гасит первой)
  G.hitEnemy(s, 2, 1, 2, "power")
  eq(s.board[2][1].v, 3); eq(s.hero.armor, 0); eq(s.hero.hp, 19)
  -- обычный монстр не отражает
  G.hitEnemy(s, 2, 3, 2, "power")
  eq(s.hero.hp, 19)
  -- отражается не больше, чем монстр принял
  G.hitEnemy(s, 2, 1, 10, "power")
  eq(s.board[2][1].kind, "path"); eq(s.hero.hp, 16)
  -- клинки и предметы не отражаются
  s.board[2][1] = { kind = "enemy", id = "mirror_golem", v = 5, zone = "passive" }
  G.hitEnemy(s, 2, 1, 2, "blade"); G.hitEnemy(s, 2, 1, 1, "item")
  eq(s.board[2][1].v, 2); eq(s.hero.hp, 16)
  -- подкуп убирает монстра без отражения
  s.hero.power, s.hero.mana, s.hero.gold = "bribe", 10, 20
  s.board[2][3] = filler()
  G.act(s, { type = "power" })
  eq(s.hero.gold, 18, "bribe paid"); eq(s.hero.hp, 16, "bribe reflects nothing")
  -- каждый зеркальный монстр — в пулах своих этажей
  local inPool = {}
  for _, b in ipairs(G.Enemies.biomes) do for _, id in ipairs(b.pool) do inPool[id] = true end end
  for id, d in pairs(G.Enemies.list) do if d.mirror then assert(inPool[id], id) end end
end)

test("dungeon never rolls gifts or new year monsters", function()
  for seed = 1, 20 do
    local s = G.new({ seed = seed })
    for r = 1, #s.board do for c = 1, G.COLS do
      local cd = s.board[r][c]
      assert(cd.kind ~= "gift")
      if cd.kind == "enemy" then assert(not cd.id:match("^ny_"), cd.id) end
    end end
  end
end)

test("room: placement, carpets, small on tables, walls", function()
  local R = require("core.data.room")
  local room = R.newRoom()
  local tbl = R.byId.table_wood
  assert(R.canPlace(room, tbl, 0, 0, 0))
  room.placed[#room.placed + 1] = { id = "table_wood", x = 0, y = 0, rot = 0 }
  assert(not R.canPlace(room, R.byId.bed_single, 0, 0, 0), "bed does not fit on a table")
  local ok, host = R.canPlace(room, R.byId.coffee, 1, 1, 0)
  assert(ok and host == room.placed[1], "cup on table")
  room.placed[#room.placed + 1] = { id = "coffee", x = 1, y = 1, rot = 0 }
  eq(R.hostOf(room, room.placed[2]), room.placed[1])
  assert(not R.canPlace(room, R.byId.books, 1, 1, 0), "two smalls on one cell")
  assert(R.canPlace(room, R.byId.carpet_round, 0, 0, 0), "carpet under table")
  assert(not R.canPlace(room, R.byId.bed_wood, 4, 4, 0), "out of 6x6")
  assert(R.canPlace(room, R.byId.mirror, 2, 1, 0))
  room.placed[#room.placed + 1] = { id = "mirror", x = 2, y = 0, wall = 1, rot = 0 }
  assert(not R.canPlace(room, R.byId.mirror, 2, 1, 0), "same wall slot")
  assert(R.canPlace(room, R.byId.mirror, 2, 2, 0), "other wall")
end)

test("room: things stack on each other and move together", function()
  local R = require("core.data.room")
  local room = R.newRoom()
  local function put(id, x, y)
    local ok, host = R.canPlace(room, R.byId[id], x, y, 0)
    assert(ok, id .. " at " .. x .. "," .. y)
    local p = { id = id, rot = 0 }
    R.moveTo(room, p, x, y)
    return p, host
  end
  local bed = put("bed_wood", 0, 0)
  local plaid, h1 = put("ny_blanket_red", 1, 1)
  eq(h1, bed); eq(R.hostOf(room, plaid), bed)
  local tbl = put("table_wood", 3, 3)
  local laptop, h2 = put("laptop", 4, 4)
  eq(h2, tbl)
  -- три этажа: подарок на подарке на коробке
  local box = put("box", 5, 0)
  local g1 = put("ny_box_small", 5, 0)
  local g2 = put("ny_box_blue_small", 5, 0)
  eq(R.hostOf(room, g2), g1); eq(R.hostOf(room, g1), box)
  eq(R.liftOf(room, g2), R.byId.box.surface + R.byId.ny_box_small.surface)
  -- на ноутбук (нет верха) ничего не ставится
  assert(not R.canPlace(room, R.byId.coffee, 4, 4, 0), "nothing on a laptop")
  -- стол переезжает с ноутбуком
  assert(R.canPlace(room, R.byId.table_wood, 4, 0, 0, tbl) == false, "table onto the box column")
  assert(R.canPlace(room, R.byId.table_wood, 2, 4, 0, tbl), "table moves left")
  R.moveTo(room, tbl, 2, 4)
  eq(laptop.x, 3); eq(laptop.y, 5); eq(R.hostOf(room, laptop), tbl)
  -- коробку со стопкой можно перенести на стол целиком
  assert(R.canPlace(room, R.byId.box, 2, 4, 0, box), "box onto table")
  R.moveTo(room, box, 2, 4)
  eq(R.hostOf(room, box), tbl); eq(R.hostOf(room, g2), g1); eq(g2.x, 2)
  eq(#R.stackOf(room, tbl), 5)
  -- старые сохранения: мелочь раньше стола в списке — после normalize стоит на нём
  local old = { size = 1, placed = { { id = "coffee", x = 1, y = 1, rot = 0 }, { id = "table_wood", x = 0, y = 0, rot = 0 } } }
  R.normalize(old)
  eq(R.hostOf(old, old.placed[2]).id, "table_wood")
  local r2 = R.decode(R.encode(room, {}))
  eq(R.hostOf(r2, r2.placed[#r2.placed]).id, "ny_box_small")
end)

test("room: encode/decode keeps layout, finish and origin", function()
  local R = require("core.data.room")
  local room = R.demoRoom(4)
  room.placed[1].o = { l = "ny_caves", d = 3, day = "2026-12-24" }
  local s = R.encode(room, { ny_caves = 3 })
  local r2, tr = R.decode(s)
  eq(#r2.placed, #room.placed); eq(r2.floor, room.floor); eq(tr.ny_caves, 3)
  eq(r2.placed[1].o.l, "ny_caves"); eq(r2.placed[1].o.day, "2026-12-24")
  eq(R.encode(r2, tr), s)
  assert(R.decode("garbage") == nil)
  local lines = R.originText(r2.placed[1].o, G.Seasons, G.Enemies)
  eq(lines[1], "Новогодний · Ледяные пещеры")
end)

test("room loot: final boss win gives an item of that level, with origin", function()
  local M = require("core.meta")
  local R = require("core.data.room")
  local p = M.newProfile(); M.migrate(p)
  local s = G.new({ seed = 2, tower = "ny_workshop", diff = 2 })
  s.won, s.over = true, true
  local rep = M.recordRun(p, s, nil)
  eq(#rep.decor, 1)
  local it = R.byId[rep.decor[1].id]
  eq(it.src, "ny_workshop")
  eq(p.decor[it.id], 1)
  eq(p.drops[it.id][1].l, "ny_workshop"); eq(p.drops[it.id][1].d, 2)
  eq(p.trophies.ny_workshop, 2)
  -- поражение в обычной башне — без вещи
  local s2 = G.new({ seed = 3 }); s2.over = true
  eq(#M.recordRun(p, s2, nil).decor, 0)
  -- все вещи пула собраны — повтор превращается в монеты
  for _, x in ipairs(R.poolOf("ny_workshop")) do p.decor[x.id] = 1 end
  local c0 = p.coins
  local rep3 = M.recordRun(p, s, nil)
  assert(rep3.decor[1].dup and p.coins > c0 + rep3.coins - 1)
end)

-- сезонные паки: целостность данных и прохождение ботом каждой башни на каждой сложности
local B = require("sim.bot")
for _, pack in ipairs(G.Packs.list) do
  test("pack " .. pack.id .. ": data integrity", function()
    local S, E, I, R = G.Seasons, G.Enemies, G.Items, require("core.data.room")
    local sd = S.list[pack.id]
    assert(sd and #sd.levels >= 3, "season with 3+ levels")
    local bossById = {}
    for _, b in ipairs(E.bosses) do bossById[b.id] = b end
    for _, lid in ipairs(sd.levels) do
      local L = S.level(lid)
      assert(L.season == pack.id and L.floors == 10, lid)
      assert(#L.biomes == 4, lid .. ": 4 biomes")
      for _, bid in ipairs(L.biomes) do
        local b = E.biomes[E.biomeIdx[bid] or 0]
        assert(b, "biome " .. bid)
        for _, eid in ipairs(b.pool) do assert(E.list[eid], bid .. ": enemy " .. eid) end
        for _, bo in ipairs(b.bosses) do assert(bossById[bo], bid .. ": boss " .. bo) end
      end
      assert(bossById[L.final] and bossById[L.final].final, lid .. ": final boss " .. tostring(L.final))
      for k in pairs(L.cards or {}) do assert(G.CARD_KINDS[k], lid .. ": card " .. k) end
      local nroom = #R.poolOf(lid)
      assert(nroom >= 5, lid .. ": room items " .. nroom)
    end
    for id, e in pairs(E.list) do
      if e.season == pack.id then
        if e.leaves and e.leaves ~= "puddle" then assert(G.TRACES[e.leaves], id .. ": trace " .. e.leaves) end
        if e.status then assert(G.STATUSES[e.status] or ({ poison = 1, blind = 1, powerless = 1, chill = 1 })[e.status], id .. ": status " .. e.status) end
      end
    end
    for _, b in ipairs(E.bosses) do
      if b.season == pack.id then
        assert(({ summon = 1, pierce = 1, venom = 1, grow = 1, melt = 1, chill = 1 })[b.trait] or G.BOSS_TRAITS[b.trait], b.id .. ": trait " .. tostring(b.trait))
        if b.minion then assert(E.list[b.minion], b.id .. ": minion") end
      end
    end
    for id, it in pairs(I.list) do
      if it.season == pack.id then
        assert(it.name and it.desc and it.icon and it.rarity, id .. ": item fields")
        if it.set then assert(I.sets[it.set], id .. ": set " .. it.set) end
      end
    end
  end)
  -- свои тесты пака: tests/seasons/<id>.lua — function(test, eq, blank, G)
  local f = io.open("tests/seasons/" .. pack.id .. ".lua")
  if f then f:close(); dofile("tests/seasons/" .. pack.id .. ".lua")(test, eq, blank, G) end
  test("pack " .. pack.id .. ": every level playable by bot on every difficulty", function()
    for _, lid in ipairs(G.Seasons.list[pack.id].levels) do
      for diff = 1, 3 do
        for seed = 1, 3 do
          math.randomseed(seed)
          local s = G.new({ seed = seed * 101 + diff, tower = lid, diff = diff, hero = ({ "wanderer", "pyromancer", "rogue" })[seed] })
          local guard = 0
          while not s.over and guard < 3000 do
            guard = guard + 1
            local a = (guard % 3 == 0) and G.legal(s)[1] or B.choose(s, 1)
            if not a then break end
            G.act(s, a)
          end
          assert(s.over or guard >= 3000, lid .. " diff " .. diff .. " seed " .. seed .. ": stuck at floor " .. s.level.idx)
        end
      end
    end
  end)
end

print(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
