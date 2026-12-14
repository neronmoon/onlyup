-- Симулятор баланса: luajit sim/run.lua [runs] [hero] [depth] [power]
package.path = "./?.lua;" .. package.path
local G = require("core.game")
local B = require("sim.bot")

local runs = tonumber(arg[1]) or 200
local hero = arg[2] or "wanderer"
local depth = tonumber(arg[3]) or 2
local power = arg[4]

local t0 = os.clock()
local wins, levelSum, turns, scores = 0, 0, 0, 0
local diedAt = {}
local deathCause = {}
for seed = 1, runs do
  math.randomseed(seed)
  -- CG_UPG=max — все улучшения за пепел куплены; CG_MODE=endless
  local upg = os.getenv("CG_UPG") == "max" and { vit = 5, armor = 3, mana = 3, gold = 3, potion = 2, choice = 1 } or nil
  local s = G.new({ seed = seed * 7919, hero = hero, power = power, upg = upg, mode = os.getenv("CG_MODE"), tower = os.getenv("CG_TOWER"), diff = tonumber(os.getenv("CG_DIFF") or ""),
    ritual = os.getenv("CG_RITUAL") })
  local guard = 0
  local lastHurt
  while not s.over and guard < 2000 do
    guard = guard + 1
    local a = B.choose(s, depth)
    local ev = G.act(s, a)
    for i = 1, #ev do if ev[i].t == "hurt" then lastHurt = ev[i].src end end
  end
  if s.won then wins = wins + 1
  else
    diedAt[s.level.idx] = (diedAt[s.level.idx] or 0) + 1
    deathCause[lastHurt or "?"] = (deathCause[lastHurt or "?"] or 0) + 1
  end
  levelSum = levelSum + s.level.idx
  turns = turns + s.turn
  scores = scores + G.score(s)
end
local dt = os.clock() - t0
print(string.format("hero=%s power=%s depth=%d runs=%d  winrate=%.1f%%  avgLevel=%.2f  avgTurns=%.0f  avgScore=%.0f  time=%.2fs (%.1f ms/run)",
  hero, power or "default", depth, runs, 100 * wins / runs, levelSum / runs, turns / runs, scores / runs, dt, 1000 * dt / runs))
local line = "deaths by level:"
for l = 1, (G.Seasons.level(os.getenv("CG_TOWER")).floors or 30) do line = line .. string.format(" L%d=%d", l, diedAt[l] or 0) end
print(line)
local c = "death cause:"
for k, v in pairs(deathCause) do c = c .. " " .. k .. "=" .. v end
print(c)
