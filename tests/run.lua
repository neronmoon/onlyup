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
  G.addItem(s, "throwing_knife"); G.addItem(s, "flint")
  eq(G.mod(s, "bladeBonus"), 1, "2-piece")
  G.addItem(s, "hungry_blade"); G.addItem(s, "hunter_bow")
  eq(G.mod(s, "bladeRepeat"), 1, "4-piece")
end)

test("twin rune repeats power, blood seal pays with hp", function()
  local s = G.new({ seed = 3 }); blank(s)
  s.items = {}
  local boss = { kind = "boss", id = "rat_king", v = 20, name = "B" }
  s.board[2] = { boss, boss, boss }
  s.hero.power = "spark"; s.hero.mana = 4
  G.addItem(s, "twin_rune")
  G.act(s, { type = "power" })
  eq(boss.v, 16, "spark twice")
  G.addItem(s, "blood_seal")
  s.hero.mana = 0; s.hero.hp = 14; s.hero.maxHp = 14
  eq(G.canUsePower(s), true)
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

test("win unlocks next ascension", function()
  local p = M.newProfile()
  local s = G.new({ seed = 2 }); s.over, s.won = true, true
  local rep = M.recordRun(p, s, nil)
  eq(p.maxAsc, 1); eq(rep.ascUnlocked, 1)
end)

test("necromancer powers", function()
  local s = G.new({ seed = 1, hero = "necromancer", power = "raise_dead" }); blank(s)
  s.hero.mana = 10; s.hero.armor = 0
  s.board[2][1] = { kind = "enemy", id = "rat", v = 3, zone = "front" }
  s.board[2][3] = { kind = "enemy", id = "rat", v = 5, zone = "front" }
  G.act(s, { type = "power" })
  local d = s.board[2][1]; assert(d.kind ~= "path" and d.kind ~= "enemy"); eq(s.hero.armor, 5)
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
    for _, id in ipairs(b.pool) do assert(not seen[id], id .. " in two biomes"); seen[id] = true; assert(G.Enemies.list[id]) end
    assert(b.bg and b.name)
  end
end)

print(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
