-- Сила предметов: luajit sim/items.lua runs [id1,id2,a+b,...|all] [copies]  (a+b — вместе)
-- Для каждого предмета: забеги с этим предметом с начала против базового (те же сиды).
package.path = "./?.lua;" .. package.path
local G = require("core.game")
local B = require("sim.bot")
local Items = require("core.data.items")

local runs = tonumber(arg[1]) or 100
local which = arg[2] or "all"
local copies = tonumber(arg[3]) or 1
local hero = os.getenv("CG_HERO") or "wanderer"
local depth = tonumber(os.getenv("CG_DEPTH") or "") or 2

local function play(ids)
  local wins, lvl = 0, 0
  for seed = 1, runs do
    local s = G.new({ seed = seed * 7919, hero = hero })
    math.randomseed(seed)
    -- предмет находится не с первого хода, а на случайном этаже 2–6 (CG_FROM=1 — сразу)
    local at = tonumber(os.getenv("CG_FROM") or "") or (2 + seed % 5)
    local given = false
    local guard = 0
    while not s.over and guard < 2000 do
      guard = guard + 1
      if not given and s.level.idx >= at and not s.pending then
        given = true
        for _, id in ipairs(ids) do for _ = 1, copies do G.addItem(s, id) end end
      end
      G.act(s, B.choose(s, depth))
    end
    if s.won then wins = wins + 1 end
    lvl = lvl + s.level.idx
  end
  return wins / runs, lvl / runs
end

local ids = {}
if which == "all" then for id in pairs(Items.list) do ids[#ids + 1] = id end; table.sort(ids)
elseif which == "base" then ids = {}
else for id in which:gmatch("[^,]+") do ids[#ids + 1] = id end end

if which == "base" then
  local w, l = play({})
  print(string.format("BASE %.3f %.2f", w, l))
else
  for _, id in ipairs(ids) do
    local set = {}
    for part in id:gmatch("[^+]+") do set[#set + 1] = part end -- «a+b» — комбинация
    local w, l = play(set)
    print(string.format("%s %.3f %.2f", id, w, l)); io.stdout:flush()
  end
end
