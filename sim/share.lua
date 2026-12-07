package.path = "./?.lua;" .. package.path
local G = require("core.game")
local B = require("sim.bot")
local n, e = 0, 0
for seed = 1, 40 do
  local s = G.new({ seed = seed })
  local guard = 0
  while not s.over and guard < 400 do
    guard = guard + 1
    for c = 1, 3 do local k = s.board[1][c].kind; if k ~= "path" and k ~= "boss" and k ~= "none" then n = n + 1; if k == "enemy" then e = e + 1 end end end
    G.act(s, B.choose(s, 1))
  end
end
print(string.format("enemy share in row ahead: %.0f%%", 100 * e / n))
