-- Сервер игры (кроме таблицы лидеров): профиль в облаке, комнаты игроков, список открытых сезонов.
-- Как и client/leaderboard: Lua шлёт команду print("@@net:..."), JS (web/index.html) делает запрос
-- и кладёт ответ файлом net_*.txt в папку сохранений. Большие данные Lua отдаёт тоже файлом (net_push.txt).
-- Работает только в веб-сборке; запись — только из Telegram (сервер проверяет подпись).
local PL = require("client.platform")
local R = require("core.data.room")
local E = require("edition")
local NET = { web = PL.web and E.net, rooms = {}, pulled = false }
local app, PF

local function split(s, sep)
  local t = {}
  for part in (s .. sep):gmatch("(.-)" .. sep) do t[#t + 1] = part end
  return t
end

function NET.init(a, pf)
  app, PF = a, pf
  if not NET.web then NET.pulled = true; return end
  PF.onSave = function() NET.dirty = true end
  PL.js("net:seasons")
  PL.js("net:pull")
  NET.pullT = 0
end

-- профиль с сервера новее (больше забегов, или столько же, но правился позже) — берём его
local function better(remote, mine)
  local rr, mr = remote.runs or 0, mine.runs or 0
  if rr ~= mr then return rr > mr end
  return (remote.t or 0) > (mine.t or 0)
end

local function handle(name, txt)
  local nl = txt:find("\n") or (#txt + 1)
  local head = split(txt:sub(1, nl - 1), "\t")
  local body = txt:sub(nl + 1)
  if head[1] == "SEASONS" then
    local open = {}
    for id in (head[2] or ""):gmatch("[%w_]+") do open[id] = true end
    if next(open) then app.openSeasons = open end
  elseif head[1] == "PROFILE" then
    NET.pulled = true
    if body ~= "" then
      local p = PF.deserialize(body)
      if p and better(p, app.profile) then
        p.settings = app.profile.settings or p.settings
        app.profile = p
        PF.save(p, true)
      elseif p then
        NET.dirty = true     -- у нас новее: отправить
      end
    else
      NET.dirty = true       -- на сервере пусто
    end
  elseif head[1] == "NOPROFILE" then
    NET.pulled = true
  elseif head[1] == "ROOMS" then
    local list = {}
    for ln in body:gmatch("[^\n]+") do
      local f = split(ln, "\t")
      list[#list + 1] = { uid = f[1], name = f[2], n = tonumber(f[3]) or 0 }
    end
    NET.rooms = { list = list }
  elseif head[1] == "ROOMSERR" then
    NET.rooms = { err = true }
  elseif head[1] == "ROOM" then
    local room, tr = R.decode(body)
    if room and NET.onRoom then NET.onRoom(head[3] or "Игрок", room, tr) end
  end
  return true
end

-- раз в 0.3 с: ответы сервера и отложенная отправка профиля
local acc, pushAcc = 0, 0
local FILES = { "net_seasons.txt", "net_profile.txt", "net_rooms.txt", "net_room.txt" }
function NET.update(dt)
  if not NET.web then return false end
  acc = acc + dt
  pushAcc = pushAcc + dt
  if not NET.pulled then
    NET.pullT = (NET.pullT or 0) + dt
    if NET.pullT > 8 then NET.pulled = true end   -- сервер молчит: работаем локально
  end
  if NET.dirty and NET.pulled and pushAcc > 4 then
    pushAcc = 0
    NET.dirty = false
    NET.push()
  end
  if acc < 0.3 then return false end
  acc = 0
  local got = false
  for _, f in ipairs(FILES) do
    if love.filesystem.getInfo(f) then
      local txt = love.filesystem.read(f)
      love.filesystem.remove(f)
      if txt and handle(f, txt) then got = true end
    end
  end
  return got
end

function NET.push()
  if not NET.web then return end
  local p = app.profile
  local room = R.encode(p.room or R.newRoom(), p.trophies)
  local n = R.collected(p.decor)
  -- первая строка: служебные поля, дальше профиль
  love.filesystem.write("net_push.txt", table.concat({ p.t or 0, p.runs or 0, n, room }, "\t") .. "\n" .. PF.serialize(p))
  PL.js("net:push")
end
function NET.pushRoom() NET.dirty = true end

function NET.fetchRooms()
  if not NET.web then
    -- без сервера — примерные комнаты
    NET.rooms = { list = { { uid = "demo1", name = "Аня", n = 18 }, { uid = "demo2", name = "Миша К.", n = 31 }, { uid = "demo3", name = "@deepdiver", n = 9 } } }
    return
  end
  NET.rooms = {}
  PL.js("net:rooms")
end

function NET.getRoom(r)
  if not NET.web or tostring(r.uid):match("^demo") then
    local seed = tonumber(tostring(r.uid):match("%d+")) or 1
    if NET.onRoom then NET.onRoom(r.name, R.demoRoom(seed * 13), { tower = seed % 3 + 1 }) end
    return
  end
  PL.js("net:room:" .. tostring(r.uid):gsub("[^%d]", ""))
end

function NET.randomRoom()
  if not NET.web then return NET.getRoom({ uid = "demo" .. math.random(1, 99), name = "Случайный игрок" }) end
  PL.js("net:room:random")
end

return NET
