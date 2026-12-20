-- Дампер данных игры в JSON для витрины (tools/showcase.py). Запуск из корня: luajit tools/showcase_dump.lua
package.path = "./?.lua;" .. package.path
love = love or { graphics = {}, math = { random = math.random }, timer = { getTime = os.clock } }

local Seasons = require("core.data.seasons")
local E = require("core.data.enemies")
local I = require("core.data.items")
local Room = require("core.data.room")
local S = require("client.sprites")

-- свои пиксельные иконки (px_*): таблица art в client/sprites.lua локальная — достаём её из исходника
local art = {}
do
  local f = io.open("client/sprites.lua"); local src = f:read("*a"); f:close()
  local a = src:find("local art = {", 1, true)
  local b = src:find("\n}\n", a, true)
  local chunk = "local K = { 0.07, 0.05, 0.09 }\n" .. src:sub(a, b + 2) .. "return art"
  local fn = assert(loadstring(chunk))
  art = fn()
  for k, v in pairs(art) do if v.from then v.rows = art[v.from].rows end end
end

local function enc(v, out)
  local t = type(v)
  if t == "table" then
    if next(v) == nil then out[#out + 1] = "[]"; return end
    if #v > 0 then
      out[#out + 1] = "["
      for i, x in ipairs(v) do if i > 1 then out[#out + 1] = "," end; enc(x, out) end
      out[#out + 1] = "]"
    else
      out[#out + 1] = "{"
      local keys = {}
      for k in pairs(v) do if type(k) == "string" or type(k) == "number" then keys[#keys + 1] = tostring(k) end end
      table.sort(keys)
      local first = true
      for _, k in ipairs(keys) do
        local x = v[k]; if x == nil then x = v[tonumber(k)] end
        if type(x) ~= "function" then
          if not first then out[#out + 1] = "," end; first = false
          enc(k, out); out[#out + 1] = ":"; enc(x, out)
        end
      end
      out[#out + 1] = "}"
    end
  elseif t == "string" then
    out[#out + 1] = '"' .. v:gsub('[%c"\\]', function(c)
      if c == "\n" then return "\\n" elseif c == '"' then return '\\"' elseif c == "\\" then return "\\\\" end
      return string.format("\\u%04x", c:byte()) end) .. '"'
  elseif t == "number" or t == "boolean" then out[#out + 1] = tostring(v)
  else out[#out + 1] = "null" end
end

local function spr(v)
  if type(v) == "table" then return { name = v[1], tint = v[2] } end
  if v then return { name = v } end
end
local function clean(t, skip)
  local o = {}
  for k, v in pairs(t) do
    if type(v) ~= "function" and not (skip and skip[k]) then
      if type(v) == "table" then
        local ok = true
        for _, x in pairs(v) do if type(x) == "function" then ok = false end end
        if ok then o[k] = v end
      else o[k] = v end
    end
  end
  return o
end

local out = { seasons = {}, levels = {}, biomes = {}, enemies = {}, bosses = {}, barks = {}, items = {}, sets = {}, room = {}, art = {} }
out.order = Seasons.order
for _, id in ipairs(Seasons.order) do
  local s = Seasons.list[id]
  out.seasons[id] = { name = s.name, about = s.about, levels = s.levels, shrine = s.shrine and s.shrine.name, sprite = s.sprite }
end
for id, L in pairs(Seasons.levels) do
  out.levels[id] = { name = L.name, short = L.short, floors = L.floors or 0, biomes = L.biomes, final = L.final, about = L.about, season = L.season }
end
for _, b in ipairs(E.biomes) do out.biomes[#out.biomes + 1] = { id = b.id, name = b.name, pool = b.pool, bosses = b.bosses, season = b.season } end
for id, e in pairs(E.list) do
  local o = clean(e, { barks = true })
  o.sprite = spr(S.enemy[id])
  out.enemies[id] = o
  if e.barks then out.barks[id] = e.barks end
end
for _, b in ipairs(E.bosses) do
  local o = clean(b, { barks = true })
  local v = S.boss[b.id]
  o.sprite = v and spr(v[2] and v or v[1]) or nil
  out.bosses[#out.bosses + 1] = o
  if b.barks then out.barks[b.id] = b.barks end
end
for id, b in pairs(E.barks) do out.barks[id] = b end
for id, it in pairs(I.list) do
  local o = clean(it)
  o.icon = it.icon or S.item[id]
  out.items[id] = o
end
for id, st in pairs(I.sets) do
  local bs = {}
  for _, b in ipairs(st.bonuses or {}) do bs[#bs + 1] = { need = b.need, desc = b.desc } end
  out.sets[id] = { name = st.name, season = st.season, bonuses = bs }
end
for i, it in ipairs(Room.items) do local o = clean(it); o.order = i; out.room[#out.room + 1] = o end
for name, a in pairs(art) do out.art[name] = { rows = a.rows, pal = a.pal } end
out.kinds = S.kind
out.shrineBy = S.shrineBy

local buf = {}
enc(out, buf)
io.write(table.concat(buf))
