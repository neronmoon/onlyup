-- Аналитика: события уходят в JS страницы (web/index.html), а оттуда на сервер (server/leaderboard/src/analytics.js).
-- Только веб-сборка; бот, скриншоты и режим «только чтение» ничего не шлют.
local PL = require("client.platform")
local AN = { on = false, sid = nil, ping = 0 }

local function esc(s)
  return '"' .. tostring(s):gsub('[%c"\\]', function(c)
    if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" end
    return " "
  end) .. '"'
end
local function enc(t)
  local out = {}
  for k, v in pairs(t) do
    local tv = type(v)
    local val = tv == "number" and tostring(v) or tv == "boolean" and tostring(v) or esc(v)
    out[#out + 1] = esc(k) .. ":" .. val
  end
  return "{" .. table.concat(out, ",") .. "}"
end

local function send(kind, t)
  if not AN.on then return end
  t = t or {}
  t.kind, t.sid = kind, AN.sid
  PL.js("an:" .. enc(t))
end

function AN.init(enabled)
  AN.on = PL.web and enabled and require("edition").analytics
  if not AN.on then return end
  AN.sid = string.format("s%x%04x", os.time(), love.math.random(0, 65535))
  send("session", {})
end

function AN.step(name) send("step", { step = name }) end

-- начало забега: счётчик чистого времени игры и список выборов предметов живут в самом забеге (сохраняются с ним)
function AN.startRun(s, novice)
  s.an = { play = 0, picks = {}, novice = novice and true or false }
  AN.step("run_start")
  if s.mode == "endless" then AN.step("endless") end
  if s.season and s.season ~= "dungeon" then AN.step("season_" .. s.season) end
end

-- перед выбором в сундуке: какие предметы предлагали и что взяли (idx 0 — пропуск)
function AN.choose(s, idx)
  local p = s.pending
  if not p or not s.an then return end
  local ids, taken = {}, ""
  for i, o in ipairs(p.options or {}) do
    local id = o.t == "item" and o.id or o.item
    if id then
      ids[#ids + 1] = id
      if i == idx then taken = id end
    end
  end
  if #ids > 0 and #s.an.picks < 60 then s.an.picks[#s.an.picks + 1] = table.concat(ids, ".") .. ">" .. taken end
end

-- источник последнего урона по герою (для причины смерти): враг, ловушка, яд, предмет-проклятие
function AN.events(s, ev)
  if not s.an then return end
  for i = 1, #ev do
    local e = ev[i]
    if e.t == "hurt" and (e.n or 0) > 0 then s.an.src = e.src end
  end
end

-- конец забега (abandoned — брошен и засчитан при старте следующего)
function AN.run(s, abandoned)
  if not AN.on then return end
  local its = {}
  for _, it in ipairs(s.items or {}) do its[#its + 1] = it.id .. ":" .. it.n end
  local cause = ""
  if not s.won and not abandoned then
    local src = s.an and s.an.src
    if src == nil or src == "enemy" or src == "step" then cause = (s.lastHit and (s.lastHit.name or s.lastHit.id)) or "враг"
    else cause = src end
  end
  local an = s.an or {}
  send("run", {
    hero = s.heroId or "", power = (s.hero and s.hero.power and (s.hero.power.id or s.hero.power)) or "",
    mode = s.mode or "tower", asc = s.asc or 0, tower = s.tower or "", diff = s.diff or 1, floor = s.level and s.level.idx or 1,
    won = s.won and true or false, abandoned = abandoned and true or false, cause = cause,
    turns = s.turn or 0, play = math.floor(an.play or 0), score = s.score or 0,
    kills = s.stats and s.stats.kills or 0, items = table.concat(its, ","), picks = table.concat(an.picks or {}, ","),
    novice = an.novice and true or false,
  })
  local f = s.level and s.level.idx or 1
  if f >= 3 then AN.step("floor3") end
  if f >= 6 then AN.step("floor6") end
  if s.won then AN.step("win") end
end

-- время в забеге (только пока окно активно) и пинг раз в 2 минуты — для длины сессии
function AN.update(dt, s, active)
  if not AN.on then return end
  if s and s.an and not s.over and active then s.an.play = (s.an.play or 0) + math.min(dt, 1) end
  if active then
    AN.ping = AN.ping + dt
    if AN.ping > 120 then AN.ping = 0; send("ping", {}) end
  end
end

return AN
