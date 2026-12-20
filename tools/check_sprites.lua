-- Все ли спрайты сезонного пака есть в атласах: luajit tools/check_sprites.lua <id>
package.path = "./?.lua;" .. package.path
love = nil
local id = arg[1]
local pack = require("core.data.seasons." .. id)
local okc, cp = pcall(require, "client.seasons." .. id)
if not okc then cp = {} end
local have = {}
local function load(file, room)
  local f = io.open(file); if not f then return false end
  for line in f:lines() do
    local n = line:match("^(%S+)")
    if n then
      local base = n:match("^(.-)_anim_f%d+$") or n
      have[base] = true
    end
  end
  f:close(); return true
end
local function loadBase(file) -- общие атласы игры (0x72, иконки)
  local f = io.open(file); if not f then return end
  for line in f:lines() do
    local n = line:match("^(%S+)")
    if n then have[n:match("^(.-)_idle_anim_f%d+$") or n:match("^(.-)_anim_f%d+$") or n:match("^(.-)_f%d+$") or n] = true; have[n] = true end
  end
  f:close()
end
loadBase("assets/0x72/tile_list.txt")
for r = 0, 13 do for c = 0, 15 do have["it_" .. r .. "_" .. c] = true end end
for r = 0, 7 do for c = 0, 7 do have["sk_" .. r .. "_" .. c] = true end end
local hasAtlas = load("assets/seasons/" .. id .. "/atlas.txt")
local hasRoom = load("assets/seasons/" .. id .. "/room.txt")
local missing = {}
local function need(name, what)
  if type(name) == "table" then name = name[1] end
  if not name then missing[#missing + 1] = what .. ": спрайт не указан"; return end
  if not have[name] then missing[#missing + 1] = what .. ": " .. tostring(name) end
end
for eid in pairs(pack.enemies or {}) do need((cp.enemy or {})[eid], "монстр " .. eid) end
for _, b in ipairs(pack.bosses or {}) do need((cp.boss or {})[b.id], "босс " .. b.id) end
for tid in pairs(pack.traces or {}) do need((cp.trace or {})[tid], "след " .. tid) end
for k in pairs(pack.cards or {}) do need((cp.kind or {})[k], "карта " .. k) end
for iid, it in pairs(pack.items or {}) do need(it.icon, "предмет " .. iid) end
need(cp.shrine, "святилище")
if pack.season then need(pack.season.sprite, "карточка сезона") end
for _, it in ipairs(pack.room or {}) do
  if not (have[it.id .. "_l"] or have[it.id .. "_r"]) then missing[#missing + 1] = "вещь Комнаты " .. it.id .. " (нужны " .. it.id .. "_l / _r в room.txt)" end
end
print("атлас: " .. (hasAtlas and "есть" or "НЕТ") .. ", комната: " .. (hasRoom and "есть" or "НЕТ"))
if #missing == 0 then print("SPRITES OK") else
  table.sort(missing)
  print("НЕТ СПРАЙТОВ (" .. #missing .. "):"); for _, m in ipairs(missing) do print("  " .. m) end
  os.exit(1)
end
