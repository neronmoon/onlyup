-- Таблица лидеров. Сервер — Cloudflare Worker (server/leaderboard), запросы делает JS страницы (web/index.html):
-- Lua шлёт команду через print("@@lb:..."), JS кладёт ответ файлом lb_<имя>.txt в папку сохранений, здесь его подбираем.
-- Работает только в веб-сборке; записывать результат можно только из Telegram (сервер проверяет подпись).
local PL = require("client.platform")
local L = { web = PL.web and require("edition").leaderboard, tg = nil, uid = nil, boards = {}, onResult = nil }

local function split(s, sep)
  local t = {}
  for part in (s .. sep):gmatch("(.-)" .. sep) do t[#t + 1] = part end
  return t
end

function L.init()
  if not L.web then return end
  -- запись создаёт и подключает папку сохранений: без неё файлы ответов от JS не видны (новый игрок без сохранений)
  love.filesystem.write("lb_init.txt", "")
  love.filesystem.remove("lb_init.txt")
  PL.js("lb:dir:" .. love.filesystem.getSaveDirectory())
end

-- board: "tower" | "endless"
function L.fetch(board)
  if not L.web then return end
  L.boards[board] = L.boards[board] or {}
  L.boards[board].loading = true
  L.boards[board].err = nil
  PL.js("lb:top:" .. board)
end

-- доска = id уровня (у Подземелья: "tower" | "endless")
function L.boardOf(s) return s.tower or (s.mode == "endless" and "endless" or "tower") end

function L.submit(s)
  if not L.web or L.tg == false then return end
  local b = L.boardOf(s)
  local its = {}
  for _, it in ipairs(s.items or {}) do its[#its + 1] = it.id .. ":" .. it.n end
  PL.js("lb:score:" .. table.concat({ b, s.level.idx, s.score or 0, s.heroId or "", s.asc or 0, s.won and 1 or 0, table.concat(its, ",") }, "|"))
  if L.boards[b] then L.boards[b].stale = true end
end

local function parseTop(lines)
  local h = split(lines[1], "\t")
  local b = { board = h[2], total = tonumber(h[3]) or 0, rows = {}, at = love.timer.getTime() }
  for i = 2, #lines do
    local f = split(lines[i], "\t")
    if f[1] == "R" or f[1] == "ME" then
      local r = { rank = tonumber(f[2]), name = f[3], hero = f[4], floor = tonumber(f[5]) or 0, score = tonumber(f[6]) or 0, won = f[7] == "1", items = {}, asc = tonumber(f[9]) or 0, uid = (f[10] and f[10] ~= "") and f[10] or nil }
      for id, n in (f[8] or ""):gmatch("([%w_]+):(%d+)") do r.items[#r.items + 1] = { id = id, n = tonumber(n) } end
      if f[1] == "R" then b.rows[#b.rows + 1] = r else b.me = r end
    end
  end
  L.boards[b.board] = b
end

local function handle(txt)
  local lines = {}
  for ln in txt:gmatch("[^\n]+") do lines[#lines + 1] = ln end
  if #lines == 0 then return end
  local h = split(lines[1], "\t")
  if h[1] == "ENV" then
    L.tg = h[2] == "1"
    L.uid = tonumber(h[3])
  elseif h[1] == "TOP" then
    parseTop(lines)
  elseif h[1] == "TOPERR" then
    L.boards[h[2]] = L.boards[h[2]] or {}
    L.boards[h[2]].loading = false
    L.boards[h[2]].err = true
  elseif h[1] == "SCORE" and L.onResult then
    L.onResult({ board = h[2], rank = tonumber(h[3]), bestRank = tonumber(h[4]), newBest = h[5] == "1", total = tonumber(h[6]) })
  end
  return true
end

-- раз в 0.25 с проверяет ответы; возвращает true, если что-то пришло (нужно перерисовать)
local acc = 0
local FILES = { "lb_env.txt", "lb_top.txt", "lb_score.txt" }
function L.update(dt)
  if not L.web then return false end
  acc = acc + dt
  if acc < 0.25 then return false end
  acc = 0
  local got = false
  for _, f in ipairs(FILES) do
    if love.filesystem.getInfo(f) then
      local txt = love.filesystem.read(f)
      love.filesystem.remove(f)
      if txt and handle(txt) then got = true end
    end
  end
  return got
end

-- пример данных для скриншотов (--lbshot): экран без сервера
function L.demo()
  local names = { "Виталий Красноперов", "Аня", "@deepdiver", "Миша К.", "Оля", "Kirill", "Саша", "Дима", "Лена", "Петя", "Игорь", "Маша" }
  local heroes = { "knight", "mage", "rogue", "paladin", "necro", "poison" }
  local its = { { id = "fortress", n = 1 }, { id = "bone_ward", n = 2 }, { id = "iron_ring", n = 3 }, { id = "anvil", n = 1 }, { id = "rivets", n = 2 }, { id = "mirror_shield", n = 1 }, { id = "apple", n = 1 }, { id = "whisper", n = 1 }, { id = "piggy", n = 4 } }
  local b = { board = "endless", total = 137, rows = {}, at = love.timer.getTime() }
  for i, nm in ipairs(names) do
    b.rows[i] = { uid = "demo" .. i, rank = i, name = nm, hero = heroes[(i - 1) % #heroes + 1], floor = 31 - i * 2, score = 4200 - i * 290, items = its, asc = (i * 3) % 5 }
  end
  b.me = { rank = 42, name = "Тест", hero = "mage", floor = 6, score = 640, items = { { id = "echo", n = 1 }, { id = "mana_shard", n = 2 } } }
  L.web, L.tg = true, true
  L.boards.endless = b
  local t = { board = "tower", total = 58, rows = {}, at = love.timer.getTime() }
  for i, r in ipairs(b.rows) do t.rows[i] = { rank = i, name = r.name, hero = r.hero, floor = 10, score = 2600 - i * 150, won = i < 6, items = its, asc = math.max(0, 6 - i) } end
  L.boards.tower = t
end

return L
