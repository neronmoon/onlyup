-- Симуляция прогрессии: новичок (бот глубины 1) с нуля открывает путь наград.
-- luajit sim/progress.lua [runs] [depth]
package.path = "./?.lua;" .. package.path
local G = require("core.game")
local B = require("sim.bot")
local M = require("core.meta")
local N = tonumber(arg[1]) or 60
local depth = tonumber(arg[2]) or 1
local trials = 20
local reach = {}       -- уровень профиля -> сумма забегов до него
local wins, runsTotal, xpTotal = 0, 0, 0
for t = 1, trials do
  local p = M.newProfile()
  local heroes = { "wanderer" }
  for i = 1, N do
    if M.heroUnlocked(p, "poisoner") and #heroes == 1 then heroes[2] = "poisoner" end
    if M.heroUnlocked(p, "necromancer") and #heroes == 2 then heroes[3] = "necromancer" end
    local hero = heroes[(i % #heroes) + 1]
    local s = G.new({ seed = t * 1000 + i, hero = hero, locked = M.lockedItems(p) })
    local guard = 0
    while not s.over and guard < 2000 do guard = guard + 1; G.act(s, B.choose(s, depth)) end
    s.score = G.score(s)
    local day = "d" .. math.floor(i / 4) -- ~4 забега в день
    local before = p.level
    local rep = M.recordRun(p, s, day)
    runsTotal = runsTotal + 1; xpTotal = xpTotal + rep.xp
    if s.won then wins = wins + 1 end
    for l = before + 1, p.level do reach[l] = (reach[l] or 0) + i end
  end
end
print(string.format("runs/trial %d, winrate %.1f%%, avg xp/run %.0f", N, 100 * wins / runsTotal, xpTotal / runsTotal))
for l = 2, M.TRACK_MAX do
  if reach[l] then
    local r = M.TRACK[l]
    local what = r and (r.item or r.hero) or ""
    print(string.format("  lvl %2d (%-16s) ~run %.1f", l, what, reach[l] / trials))
  end
end
