-- Глубины: клиент LÖVE. Ядро — core/, вид — client/.
local G = require("core.game")
local A = require("client.assets")
local T = require("client.tween")
local FX = require("client.fx")
local D = require("client.draw")
local V = require("client.view")
local M = require("core.meta")
local PF = require("client.profile")
local MU = require("client.meta_ui")
local SND = require("client.sfx")
local PL = require("client.platform")
local LB = require("client.leaderboard")
local AN = require("client.analytics")
local SEL = require("client.select")
local RM = require("client.room")
local NET = require("client.net")

local lg = love.graphics
local app = {
  scene = "menu", scale = 1, ox = 0, oy = 0, dirty = true,
  heroes = { "wanderer", "poisoner", "necromancer", "rogue", "paladin", "pyromancer", "executioner", "archer", "cleric", "king", "warlock", "smith" }, heroIdx = 1,
  powerIdx = { wanderer = 1, poisoner = 1, necromancer = 1, rogue = 1, paladin = 1, pyromancer = 1, executioner = 1, archer = 1, cleric = 1, king = 1, warlock = 1, smith = 1 },
  asc = 0, liveAch = {},
  opts = {}, perf = false, mx = nil, my = nil, shots = 0, shotTimer = 0, botTimer = 0, frames = 0,
}

---------------------------------------------------------------- аргументы
local function parseArgs(args)
  local o = {}
  local i = 1
  while i <= #args do
    local a = args[i]
    if a == "--bot" then o.bot = true
    elseif a == "--shots" then o.shots = tonumber(args[i + 1]); i = i + 1
    elseif a == "--every" then o.every = tonumber(args[i + 1]); i = i + 1
    elseif a == "--seed" then o.seed = tonumber(args[i + 1]); i = i + 1
    elseif a == "--hero" then o.hero = args[i + 1]; i = i + 1
    elseif a == "--mode" then o.mode = args[i + 1]; i = i + 1
    elseif a == "--tower" then o.tower = args[i + 1]; i = i + 1
    elseif a == "--diff" then o.diff = tonumber(args[i + 1]); i = i + 1
    elseif a == "--floor" then o.floor = tonumber(args[i + 1]); i = i + 1
    elseif a == "--ritual" then o.ritual = args[i + 1]; i = i + 1
    elseif a == "--scene" then o.scene = args[i + 1]; i = i + 1
    elseif a == "--lbshot" then o.lbshot = true
    elseif a == "--perf" then o.perf = true
  elseif a == "--nodraw" then o.nodraw = true
  elseif a:sub(1, 7) == "--skip=" then o.skip = {}; for k in a:sub(8):gmatch("[^,]+") do o.skip[k] = true end
  elseif a:sub(1, 7) == "--only=" then o.only = {}; for k in a:sub(8):gmatch("[^,]+") do o.only[k] = true end
  elseif a == "--bench" then o.bench = true; o.perf = true
    elseif a == "--fast" then o.fast = true
    elseif a == "--skip" then o.skip = tonumber(args[i + 1]); i = i + 1
    elseif a == "--dragtest" then o.dragtest = true
    elseif a == "--menushot" then o.menushot = true
    elseif a == "--selshot" then o.selshot = true
  elseif a == "--roomshot" then o.roomshot = true
  elseif a == "--stacktest" then o.stacktest = true
  elseif a == "--stacksheet" then o.stacksheet = true
    elseif a == "--cards" then o.cards = args[i + 1] or "all"; i = i + 1
    elseif a == "--seasonshot" then o.seasonshot = args[i + 1]; o.tower = args[i + 1]; o.scene = "run"; i = i + 1
  elseif a == "--icetest" then o.icetest = true
  elseif a == "--sheet" then o.sheet = true
  elseif a == "--infotest" then o.infotest = true
  elseif a == "--textfit" then o.textfit = true
  elseif a == "--invtest" then o.invtest = true
  elseif a == "--transtest" then o.transtest = true
    elseif a == "--tipshot" then o.tipshot = true; o.dragtest = true; o.notdrag = true
    elseif a == "--rewardshot" then o.rewardshot = true
    elseif a == "--god" then o.god = true
    elseif a == "--sndbench" then o.sndbench = true
    elseif a == "--pathshot" then o.pathshot = args[i + 1]; i = i + 1
    elseif a == "--info" then o.info = args[i + 1]; i = i + 1
    elseif a == "--choice" then o.choice = args[i + 1]; i = i + 1
    elseif a == "--dumpicons" then o.dumpicons = true
    end
    i = i + 1
  end
  return o
end

---------------------------------------------------------------- фон
local BG
local function buildBackground()
  if BG then return end
  -- радиальный градиент и зерно текстурами; рисуются прямо в кадр
  -- (в веб-сборке холсты бывают 16-битными, и плавные градиенты в них идут кольцами)
  local N = 128
  local id = love.image.newImageData(N, N)
  id:mapPixel(function(x, y)
    local dx, dy = (x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1
    local d = math.min(1, math.sqrt(dx * dx + dy * dy))
    return 1, 1, 1, 1 - d
  end)
  local grad = lg.newImage(id)
  grad:setFilter("linear", "linear")
  local G2 = 256
  local gd = love.image.newImageData(G2, G2)
  local rng = love.math.newRandomGenerator(7)
  gd:mapPixel(function()
    local k = rng:random()
    if k < 0.06 then return 1, 0.95, 0.85, 0.035 elseif k < 0.12 then return 0, 0, 0, 0.06 end
    return 0, 0, 0, 0
  end)
  local grain = lg.newImage(gd)
  grain:setWrap("repeat", "repeat")
  grain:setFilter("nearest", "nearest")
  BG = { grad = grad, N = N, grain = grain, quad = lg.newQuad(0, 0, A.W / 1.5, A.H / 1.5, G2, G2) }
end

local function drawBackground()
  lg.setColor(0.045, 0.04, 0.05, 1)
  lg.rectangle("fill", 0, 0, A.W, A.H)
  if app.benchMode == "nobg" then return end
  local function glow(cx, cy, rx, ry, col, a)
    lg.setColor(col[1], col[2], col[3], a)
    lg.draw(BG.grad, cx - rx, cy - ry, 0, rx * 2 / BG.N, ry * 2 / BG.N)
  end
  -- цвета свечения: в забеге — от типа этажа (плавный переход), в меню — тёплые
  local want = { { 0.2, 0.15, 0.11 }, { 0.32, 0.22, 0.13 } }
  if app.scene == "run" and app.state and app.state.level then want = G.floorType(app.state).bg end
  if app.scene == "setup" and app.sel then want = SEL.bg() or want end
  BG.cur = BG.cur or { { unpack(want[1]) }, { unpack(want[2]) } }
  local k = math.min(1, love.timer.getDelta() * 2.5)
  BG.moving = false
  for i = 1, 2 do for j = 1, 3 do
    local dv = want[i][j] - BG.cur[i][j]
    BG.cur[i][j] = BG.cur[i][j] + dv * k
    if math.abs(dv) > 0.004 then BG.moving = true end
  end end
  glow(A.W / 2, 560, 560, 620, BG.cur[1], 0.85)
  glow(A.W / 2, 700, 300, 260, BG.cur[2], 0.35)
  lg.setColor(1, 1, 1, 1)
  lg.draw(BG.grain, BG.quad, 0, 0, 0, 1.5, 1.5)
end

local function relayout()
  local w, h = lg.getDimensions()
  local s = math.min(w / A.W, h / A.H)
  app.scale = s
  app.ox = math.floor((w - A.W * s) / 2)
  app.oy = math.floor((h - A.H * s) / 2)
  A.rebuild(s)
  D.reset()
  buildBackground()
  app.dirty = true
end

local function toVirtual(x, y)
  return (x - app.ox) / app.scale, (y - app.oy) / app.scale
end

---------------------------------------------------------------- игра
local function liveDefs()
  local list = {}
  for _, id in ipairs(app.liveAch) do list[#list + 1] = M.ACH_BY_ID[id] end
  return list
end

local function saveRun()
  if PF.readonly then return end
  PF.saveRun(app.state, { liveAch = app.liveAch })
end

-- конец забега: Слава, достижения, задания -> экран наград
local function finishRun(s)
  s.score = G.score(s)
  local rep = M.recordRun(app.profile, s, PF.today(), liveDefs())
  if not PF.readonly and not app.opts.bot then LB.submit(s) end
  AN.run(s, false)
  app.liveAch = {}
  PF.save(app.profile)
  PF.clearRun()
  app.hasRun = false
  MU.startRewards(rep, s)
end

-- брошенный забег тоже засчитывается (как поражение), чтобы прогресс не терялся
local function recordAbandoned()
  if PF.readonly or not PF.hasRun() then return end
  local s, extra = PF.loadRun()
  if s and not s.over then
    app.liveAch = extra.liveAch or {}
    s.score = G.score(s)
    M.recordRun(app.profile, s, PF.today(), liveDefs())
    AN.run(s, true)
    PF.save(app.profile)
  end
  PF.clearRun()
  app.liveAch = {}
end

local function startRun()
  recordAbandoned()
  V.tutorial = not app.profile.tut and not PF.readonly
  local heroId = app.opts.hero or app.heroes[app.heroIdx]
  local hd = G.Heroes.list[heroId]
  local power = hd.powers[app.powerIdx[heroId] or 1]
  local seed = app.opts.seed or os.time()
  local tower = app.opts.tower or (app.opts.mode and G.Seasons.levelOfMode(app.opts.mode)) or app.tower or "tower"
  local L = G.Seasons.level(tower)
  local diff = app.opts.diff or (L.diffs and math.min(app.diff or 1, M.diffOpen(app.profile, tower))) or 1
  -- ритуал: пепел списывается при старте (в режиме только для чтения — бесплатно для отладки)
  local ritual = app.opts.ritual
  if not ritual and app.ritual and not PF.readonly and M.payRitual(app.profile, app.ritual) then
    ritual = app.ritual
    app.ritual = nil -- ритуал выбирается заново перед каждым забегом
    PF.save(app.profile)
  end
  app.state = G.new({ ritual = ritual, seed = seed, hero = heroId, power = power, tower = tower, diff = diff, upg = (not PF.readonly) and M.runUpg(app.profile) or nil, floor = app.opts.floor,
    locked = (not app.allOpen) and M.lockedItems(app.profile) or nil,
    novice = (not PF.readonly) and M.isNovice(app.profile, heroId) })
  AN.startRun(app.state, (not PF.readonly) and M.isNovice(app.profile, heroId))
  -- SHOT_ITEMS=id,id: выдать герою предметы; SHOT_PICKUPS=shield:5,potion:3: положить припасы в первые клетки
  if PF.readonly and os.getenv("SHOT_ITEMS") then
    for id in os.getenv("SHOT_ITEMS"):gmatch("[^,]+") do G.addItem(app.state, id) end
  end
  if PF.readonly and os.getenv("SHOT_PICKUPS") then
    local i = 0
    for kind, v in os.getenv("SHOT_PICKUPS"):gmatch("(%a+):(%d+)") do
      i = i + 1
      local card = app.state.board[1][i]
      if card then
        local lx = card.lx
        for k in pairs(card) do card[k] = nil end
        card.kind, card.v, card.lx = kind, tonumber(v), lx
      end
    end
  end
  -- SHOT_ENEMIES=id,id: для скриншотов поставить на поле нужных монстров (заменяет первые карты)
  if PF.readonly and os.getenv("SHOT_ENEMIES") then
    local ids, tmpl, slots = {}, nil, {}
    for id in os.getenv("SHOT_ENEMIES"):gmatch("[^,]+") do ids[#ids + 1] = id end
    for r, row in pairs(app.state.board) do
      for c, card in pairs(row) do
        if card.kind == "enemy" and not tmpl then tmpl = card end
        if card.kind ~= "path" then slots[#slots + 1] = { r, c } end
      end
    end
    table.sort(slots, function(a, b) return a[1] == b[1] and a[2] < b[2] or a[1] < b[1] end)
    for i, id in ipairs(ids) do
      local sl = slots[i]
      if sl and tmpl then
        -- меняем карту на месте (та же таблица — на неё уже ссылаются события раздачи)
        local card = app.state.board[sl[1]][sl[2]]
        local copy = {}
        for k, v in pairs(tmpl) do copy[k] = v end
        local lx = card.lx
        for k in pairs(card) do card[k] = nil end
        for k, v in pairs(copy) do card[k] = v end
        card.id, card.lx = id, lx
      end
    end
  end
  V.coachProfile = app.profile
  V.coachSave = function() if not PF.readonly then PF.save(app.profile) end end
  app.liveAch = {}
  MU.rw = nil
  V.start(app.state)
  V.fast = app.opts.fast
  app.scene = "run"
  app.hasRun = not PF.readonly
  saveRun()
  app.dirty = true
end

local function continueRun()
  local s, extra = PF.loadRun()
  if not s then app.hasRun = false; return end
  app.state = s
  V.tutorial = not app.profile.tut and not PF.readonly
  app.liveAch = extra.liveAch or {}
  MU.rw = nil
  V.start(s)
  app.scene = "run"
  app.dirty = true
end

local function act(a)
  local s = app.state
  if a.type == "choose" then AN.choose(s, a.idx) end
  local ok, ev = pcall(G.act, s, a)
  if not ok then print("act error: " .. tostring(ev)); return end
  AN.events(s, ev)
  V.push(ev)
  V.selected = nil
  app.dirty = true
  -- достижения прямо по ходу забега
  local got = M.grantLive(app.profile, s)
  for _, a in ipairs(got) do
    app.liveAch[#app.liveAch + 1] = a.id
    MU.toast("ДОСТИЖЕНИЕ  +" .. a.xp, a.name, "px_trophy")
  end
  if #got > 0 then PF.save(app.profile) end
  if s.over then finishRun(s) else saveRun() end
end

local Bot
local function botStep()
  Bot = Bot or require("sim.bot")
  local s = app.state
  if s.over then return end
  act(Bot.choose(s, 1))
end

---------------------------------------------------------------- LÖVE
function love.load(args)
  app.opts = parseArgs(args or {})
  app.perf = app.opts.perf
  lg.setDefaultFilter("linear", "linear")
  if app.opts.sheet then
    local Spr = require("client.sprites")
    Spr.load()
    local list = dofile(os.getenv("SHEET_LIST"))
    local CW, CH, COLS = 120, 132, 12
    local font = lg.newFont(11)
    local groups, order = {}, {}
    for _, e in ipairs(list) do
      if not groups[e.g] then groups[e.g] = {}; order[#order + 1] = e.g end
      table.insert(groups[e.g], e)
    end
    local page = 0
    for _, g in ipairs(order) do
      local items = groups[g]
      local per = COLS * 6
      for start = 1, #items, per do
        page = page + 1
        local n = math.min(per, #items - start + 1)
        local rows = math.ceil(n / COLS)
        local cv = lg.newCanvas(COLS * CW, rows * CH + 30)
        lg.setCanvas(cv); lg.clear(0.11, 0.09, 0.14, 1)
        lg.setFont(font); lg.setColor(1, 1, 1); lg.print(g, 8, 6)
        for i = 0, n - 1 do
          local e = items[start + i]
          local cx, cy = (i % COLS) * CW, math.floor(i / COLS) * CH + 30
          if Spr.has(e.name) then
            local s = Spr.fit(e.name, 96, 96, 1, 6)
            if e.tint then lg.setColor(e.tint[1], e.tint[2], e.tint[3]) else lg.setColor(1, 1, 1) end
            Spr.draw(e.name, cx + CW / 2, cy + 104, { scale = s, frame = 1 })
          else
            lg.setColor(1, 0.3, 0.3); lg.print("НЕТ " .. e.name, cx + 4, cy + 50)
          end
          lg.setColor(0.85, 0.85, 0.85)
          lg.printf(e.label, cx + 2, cy + 108, CW - 4, "center")
        end
        lg.setCanvas()
        cv:newImageData():encode("png", string.format("sheet_%02d.png", page))
      end
    end
    print("SHEET pages", page)
    love.event.quit()
    return
  end
  -- десктоп: окно 540×960 не влезает в низкий экран ноутбука — уменьшаем с теми же пропорциями
  if not PL.web and not PL.mobile then
    local _, dh = love.window.getDesktopDimensions()
    local w, h = love.window.getMode()
    if dh and dh > 0 and h > dh - 80 then
      local k = (dh - 80) / h
      love.window.updateMode(math.floor(w * k), math.floor(h * k))
    end
  end
  if app.opts.sndbench then
    local t0 = love.timer.getTime()
    SND.init()
    local t1 = love.timer.getTime()
    local function wav(name, sd)
      local n = sd:getSampleCount()
      local parts = {}
      for i = 0, n - 1 do
        local v = math.floor(math.max(-1, math.min(1, sd:getSample(i))) * 32767)
        if v < 0 then v = v + 65536 end
        parts[#parts + 1] = string.char(v % 256, math.floor(v / 256))
      end
      local data = table.concat(parts)
      local function u32(x) return string.char(x % 256, math.floor(x / 256) % 256, math.floor(x / 65536) % 256, math.floor(x / 16777216) % 256) end
      local function u16(x) return string.char(x % 256, math.floor(x / 256) % 256) end
      local rate = sd:getSampleRate()
      local hdr = "RIFF" .. u32(36 + #data) .. "WAVEfmt " .. u32(16) .. u16(1) .. u16(1) .. u32(rate) .. u32(rate * 2) .. u16(2) .. u16(16) .. "data" .. u32(#data)
      love.filesystem.createDirectory("snd")
      love.filesystem.write("snd/" .. name .. ".wav", hdr .. data)
    end
    local times = {}
    for _, k in ipairs({ "menu", 1, 2, 3, 4 }) do
      local a = love.timer.getTime()
      SND.music(k)
      times[#times + 1] = tostring(k) .. "=" .. string.format("%.0fms", (love.timer.getTime() - a) * 1000)
    end
    print(string.format("SFX init %.0f ms; music %s", (t1 - t0) * 1000, table.concat(times, " ")))
    for _, nm in ipairs({ "hit", "coin", "levelup", "chime", "death", "step", "hurt" }) do wav(nm, SND.renderNamed(nm)) end
    wav("music_1", SND.renderMood(1))
    love.event.quit()
    return
  end
  D.S.load()
  PF.readonly = app.opts.stacktest or app.opts.stacksheet or app.opts.cards or app.opts.seasonshot or app.opts.bench or app.opts.transtest or app.opts.invtest or app.opts.infotest or app.opts.textfit or app.opts.icetest or app.opts.roomshot or app.opts.selshot or app.opts.bot or app.opts.shots or app.opts.dragtest or app.opts.rewardshot or app.opts.pathshot
  app.allOpen = app.opts.bot or app.opts.shots or app.opts.dragtest
  if app.opts.rewardshot or app.opts.pathshot then app.profile = M.migrate(M.newProfile()); M.ensureDaily(app.profile, PF.today())
  else app.profile = PF.load(); M.syncUnlocks(app.profile) end
  if app.opts.hero then for i, h in ipairs(app.heroes) do if h == app.opts.hero then app.heroIdx = i end end end
  if app.opts.pathshot then
    M.addXp(app.profile, tonumber(app.opts.pathshot) or 900)
    app.profile.daily.quests[1].n = 12; app.profile.daily.quests[2].done = true
    app.profile.daily.quests[2].n = app.profile.daily.quests[2].goal
    app.profile.ach.first_blood = true; app.profile.ach.boss1 = true; app.profile.maxAsc = 2; app.asc = 1
  end
  app.hasRun = (not PF.readonly) and PF.hasRun()
  app.profile.settings = app.profile.settings or { sfx = 0.8, music = 0.45, muted = false }
  SND.init(app.profile.settings)
  V.snowOn = app.profile.settings.snow ~= false
  SND.startMusicThread()
  -- автоматические режимы (скриншоты, бот) играют без звука
  if PF.readonly or app.opts.menushot then SND.muted = true end
  MU.init(app)
  SEL.init(app, MU); MU.SEL = SEL
RM.init(app, { D = require("client.draw"), PF = PF, NET = NET }); MU.RM = RM
NET.onRoom = function(name, room, tr) RM.openVisit(name, room, tr) end
MU.NET = NET
  LB.init()
  if not PF.readonly then NET.init(app, PF) end
  AN.init(not PF.readonly and not app.opts.bot and not app.opts.shots and not app.opts.lbshot and not app.opts.pathshot and not app.opts.perf)
  LB.onResult = function(r)
    local what = r.board == "endless" and "Бесконечная башня" or "Башня"
    MU.toast(r.newBest and ("Новый рекорд: " .. r.bestRank .. "-е место") or ("Место в таблице: " .. r.bestRank), what, "px_trophy")
    app.dirty = true
  end
  relayout()
  FX.init()
  -- --dumpicons 1: иконки всех предметов в icons/<id>.png (для справочной страницы)
  if app.opts.dumpicons then
    love.filesystem.createDirectory("icons")
    local cv = lg.newCanvas(64, 64)
    for id in pairs(G.Items.list) do
      lg.setCanvas(cv); lg.clear(0, 0, 0, 0); lg.setColor(1, 1, 1, 1)
      D.itemIcon(id, 32, 32, 56)
      lg.setCanvas()
      cv:newImageData():encode("png", "icons/" .. id .. ".png")
    end
    love.event.quit()
    return
  end
  if app.opts.bot or app.opts.shots or app.opts.scene == "run" or app.opts.dragtest or app.opts.icetest or app.opts.infotest or app.opts.textfit or app.opts.invtest then startRun() end
  if app.opts.scene == "menu" then app.scene = "menu" end
end

function love.resize() relayout() end

-- Отрисовка только когда что-то движется: в простое кадры не рисуются.
-- В браузере sleep — это пустой цикл, держащий процессор (на iPhone — нагрев и падение FPS);
-- там темп задаёт сам браузер (requestAnimationFrame), спать не нужно.
local WEB = love.system.getOS() == "Web"
STRANS_T = 0.32
local RANK = { menu = 0, run = 2 }
function startSceneTrans(from, to)
  local w, h = lg.getDimensions()
  if not app.trCv or app.trCv:getWidth() ~= w or app.trCv:getHeight() ~= h then app.trCv = lg.newCanvas(w, h) end
  local cur = app.scene
  app.scene = from
  lg.push("all")
  lg.setCanvas(app.trCv)
  lg.origin()
  lg.clear(0, 0, 0, 1)
  local ok = pcall(love.draw)
  lg.pop()
  app.scene = cur
  if not ok then app.strans = nil; return end
  local rf, rt = RANK[from] or 1, RANK[to] or 1
  app.strans = { cv = app.trCv, t0 = love.timer.getTime(), slide = from ~= "run" and to ~= "run", dir = rt < rf and -1 or 1 }
end
-- ?bench в веб-сборке: по очереди режимы по 4 с, в каждом — к/с игры и время кадра; JS меряет rAF браузера
BENCH = { i = 0, t0 = 0 }
local function bjs(s) if PL.web then PL.js(s) else love.filesystem.append("bench.log", s .. "\n") end end
local BENCH_PH = {
  { id = "empty", label = "пустой кадр", mode = "nodraw", scene = "menu" },
  { id = "menu", label = "меню", scene = "menu" },
  { id = "run", label = "забег", run = "tower" },
  { id = "nobg", label = "забег без фона", mode = "nobg" },
  { id = "half", label = "забег, холст 1/2", mode = "half" },
  { id = "nohud", label = "забег без HUD", mode = "nohud" },
  { id = "noboard", label = "забег без поля", mode = "noboard" },
  { id = "bare", label = "только фон", mode = "bare" },
  { id = "snow", label = "забег со снегом", run = "ny_forest" },
}
function BENCH.frame()
  local B = BENCH
  if app.opts.skip then require("client.draw").skip = app.opts.skip end
  if app.opts.only and not B.filtered then
    B.filtered = true
    for i = #BENCH_PH, 1, -1 do
      local p = BENCH_PH[i]
      if not app.opts.only[p.id] then
        -- забег нужен как сцена для режимов без своего run: переносим run на следующий оставшийся
        if p.run and BENCH_PH[i + 1] and not BENCH_PH[i + 1].run and not BENCH_PH[i + 1].scene then BENCH_PH[i + 1].run = p.run end
        table.remove(BENCH_PH, i)
      end
    end
  end
  local now = love.timer.getTime()
  local ph = BENCH_PH[B.i]
  if ph and now - B.t0 > 0.8 and not B.meas then
    B.meas = { t = now, f = 0, d = app.pdAll or 0, u = app.puAll or 0 }
    bjs("bench:start:" .. ph.id)
  end
  if B.meas then B.meas.f = B.meas.f + 1 end
  if ph and now - B.t0 < 4.8 then return end
  if ph and B.meas then
    local m, dtm = B.meas, now - B.meas.t
    local n = math.max(1, m.f)
    bjs(string.format("bench:end:%s:%s:%.1f:%.2f:%.2f:%d", ph.id, ph.label, m.f / dtm, 1000 * ((app.pdAll or 0) - m.d) / n, 1000 * ((app.puAll or 0) - m.u) / n, app.dc or 0))
  end
  B.i, B.t0, B.meas = B.i + 1, now, nil
  local nx = BENCH_PH[B.i]
  if not nx then app.benchMode = nil; app.opts.bench = false; bjs("bench:done:" .. lg.getPixelWidth() .. "x" .. lg.getPixelHeight() .. ":" .. lg.getDPIScale()); return end
  app.benchMode = nx.mode
  if nx.run then app.opts.tower = nx.run; app.opts.seed = 5; startRun()
  elseif nx.scene then app.scene = nx.scene end
end

function love.run()
  love.load(love.arg.parseGameArguments(arg), arg)
  love.timer.step()
  return function()
    local tf = love.timer.getTime()
    if app.perf then
      if app.lastFrame then app.pgap = (app.pgap or 0) + (tf - app.lastFrame) end
      app.lastFrame = tf
    end
    love.event.pump()
    for name, a, b, c, d, e, f in love.event.poll() do
      if name == "quit" then return a or 0 end
      love.handlers[name](a, b, c, d, e, f)
    end
    local dt = math.min(love.timer.step(), 1 / 20)
    local t0 = love.timer.getTime()
    love.update(dt)
    if app.perf then local du = love.timer.getTime() - t0; app.pu = (app.pu or 0) + du; app.puAll = (app.puAll or 0) + du end
    -- кадр анимации спрайтов сменился (8 к/с) — перерисовать
    local af = math.floor(love.timer.getTime() * 8)
    if af ~= app.af then app.af = af; app.dirty = true end
    local need = app.dirty or (BG and BG.moving) or (app.scene == "run" and (V.animating() or V.tutorial or V.info)) or MU.animating() or (app.scene == "setup" and SEL.animating()) or (app.scene == "run" and V.snow and V.SN.wants()) or (app.scene == "room" and RM.animating()) or app.opts.bot or app.opts.shots or app.perf
    -- экран сменился: снимок старого — он уезжает (меню) или гаснет (вход в забег и выход из него)
    if app.scene ~= app.prevScene then
      if app.prevScene and lg.isActive() and not (app.opts.bot or app.opts.shots or app.opts.bench) then startSceneTrans(app.prevScene, app.scene) end
      app.prevScene = app.scene
    end
    if app.strans then
      if love.timer.getTime() - app.strans.t0 > STRANS_T then app.strans = nil end
      need = true
    end
    if need and lg.isActive() then
      lg.origin()
      lg.clear(0, 0, 0)
      local t1 = love.timer.getTime()
      local tr = app.strans
      local e = tr and (1 - (1 - math.min(1, (love.timer.getTime() - tr.t0) / STRANS_T)) ^ 3)
      if tr and tr.slide then lg.translate(math.floor(tr.dir * lg.getWidth() * (1 - e)), 0) end
      if app.opts.bench then BENCH.frame() end
      if app.opts.nodraw or app.benchMode == "nodraw" then lg.push(); lg.translate(app.ox, app.oy); lg.scale(app.scale); app.drawPerf(); lg.pop()
      elseif app.benchMode == "half" then
        -- вся сцена в холст вдвое меньше по каждой стороне, потом растянуть
        local pw, ph, dpi = lg.getPixelWidth(), lg.getPixelHeight(), lg.getDPIScale()
        if not app.halfCv or app.halfCv:getWidth() ~= math.floor(pw / 2) then app.halfCv = lg.newCanvas(math.floor(pw / 2), math.floor(ph / 2), { dpiscale = 1 }) end
        lg.setCanvas(app.halfCv); lg.clear(0, 0, 0)
        lg.push(); lg.scale(dpi / 2); love.draw(); lg.pop()
        lg.setCanvas(); lg.setScissor()
        lg.setColor(1, 1, 1, 1)
        lg.draw(app.halfCv, 0, 0, 0, 2 / dpi, 2 / dpi)
      else love.draw() end
      if tr then
        lg.origin()
        lg.setScissor()
        if tr.slide then
          lg.setColor(1, 1, 1, 1)
          lg.draw(tr.cv, math.floor(-tr.dir * lg.getWidth() * e), 0)
        else
          lg.setColor(1, 1, 1, 1 - e)
          lg.draw(tr.cv, 0, 0)
        end
        lg.setColor(1, 1, 1, 1)
      end
      if app.perf then local dd = love.timer.getTime() - t1; app.pd = (app.pd or 0) + dd; app.pdAll = (app.pdAll or 0) + dd; app.pn = (app.pn or 0) + 1 end
      local tp = love.timer.getTime()
      if app.perf then
        local st = lg.getStats()
        app.dc, app.cs, app.ss = st.drawcalls, st.canvasswitches, st.shaderswitches
      end
      lg.present()
      if app.perf then app.pp = (app.pp or 0) + (love.timer.getTime() - tp) end
      app.dirty = false
      app.frames = app.frames + 1
      if app.perf then
        local now = love.timer.getTime()
        if now - (app.perfT or 0) > 2 then
          app.perfT = now
          local st = lg.getStats()
          local n = math.max(1, app.pn or 1)
          app.perfDraw, app.perfUpd = 1000 * (app.pd or 0) / n, 1000 * (app.pu or 0) / n
          app.perfPres, app.perfGap = 1000 * (app.pp or 0) / n, 1000 * (app.pgap or 0) / n
          app.pp, app.pgap = 0, 0
          print(string.format("PERF fps=%d dc=%d draw=%.1fms upd=%.1fms lua=%.1fMB", love.timer.getFPS(), st.drawcalls, app.perfDraw, app.perfUpd, collectgarbage("count") / 1024))
          app.pd, app.pu, app.pn = 0, 0, 0
        end
      end
      if not WEB then love.timer.sleep(0.001) end
    elseif not WEB then
      love.timer.sleep(1 / 30)
    end
  end
end

function love.update(dt)
  MU.update(dt)
  if app.scene == "setup" and SEL.update(dt) == "start" then PL.haptic("medium"); startRun() end
  if app.scene == "room" then RM.update(dt) end
  if LB.update(dt) then app.dirty = true end
  if NET.update(dt) then app.dirty = true end
  -- кнопка «Назад» Telegram (и системная на Android) видна вне главного меню; нажатие = Escape
  if PL.web and app.scene ~= app.backScene then
    app.backScene = app.scene
    PL.js("back:" .. (app.scene == "menu" and 0 or 1))
  end
  AN.update(dt, app.scene == "run" and app.state or nil, true)
  SND.update(dt)
  if app.scene ~= "run" then SND.music("menu") end
  if app.drag then V.hero.rot = V.hero.rot * (1 - math.min(1, dt * 8)) end
  if app.scene == "run" and app.state and V.updateCoach() then app.dirty = true end
  -- --choice <kind>: шагнуть на сундук этого типа (для скриншотов выбора)
  if app.opts.choice and not app.choiceDone and app.scene == "run" and app.state and not app.state.pending and not V.busy() then
    app.choiceDone = true
    local s = app.state
    G.openChoice(s, app.opts.choice)
    app.dirty = true
  end
  -- --info hero|item|<kind>: держать открытым экран описания (для скриншотов)
  if app.opts.info and app.scene == "run" and app.state and not app.state.over then
    local w = app.opts.info
    if w == "hero" then V.info = { hero = true }
    elseif w:match("^inv") then
      -- для скриншота: добить инвентарь до N предметов
      local want = tonumber(w:match(":(%d+)")) or 0
      local ids = {}
      for k in pairs(G.Items.list) do ids[#ids + 1] = k end
      table.sort(ids)
      local i = 1
      while #app.state.items < want and ids[i] do
        local has = false
        for _, it in ipairs(app.state.items) do if it.id == ids[i] then has = true end end
        if not has then app.state.items[#app.state.items + 1] = { id = ids[i], n = (#app.state.items % 3 == 0) and 2 or 1 } end
        i = i + 1
      end
      if not w:match("^invbar") then V.info = { inv = true } end
    elseif w == "item" then if app.state.items[1] then V.info = { item = app.state.items[1] } end
    elseif w:match("^bossdead") then
      -- для скриншота: поверженный босс во втором ряду (bossdead:info — с окном описания)
      if not app.bossShot then
        local bd = G.Enemies.bosses[1]
        local b = { kind = "boss", id = bd.id, name = bd.name, v = 0, weak = 2 }
        app.state.board[2] = { b, b, b }
        app.bossShot = true
        V.start(app.state)
        if w:match(":info") then V.info = { card = b, r = 2, c = 2 } end
      end
    elseif not V.info then
      local kind, id, zz = w:match("^([%w_]+):?([%w_]*)@?([%w_]*)$")
      for r = 1, (zz ~= "" and 0 or G.visibleRows(app.state)) do
        for c = 1, G.COLS do
          local cd = app.state.board[r][c]
          if cd.kind == kind and (id == "" or cd.id == id) and not V.info then V.info = { card = cd, r = r, c = c } end
        end
      end
      if not V.info and id ~= "" then
        local cd = { kind = kind, id = id, v = 3 }
        if kind == "enemy" then local d = G.Enemies.list[id]; cd.zone, cd.status = (zz ~= "" and zz or d.zone), d.status end
        if kind == "trace" then cd.v = G.TRACES[id].v end
        if kind == "boss" then cd.name = "Король упырей"; cd.v = 12 end
        V.info = { card = cd }
      end
    end
  end
  if app.opts.rewardshot then
    if app.scene ~= "run" then startRun() end
    -- --god: бессмертный герой (снимок экрана победы)
    if app.opts.god and app.state and not app.godDone then app.godDone = true; app.state.hero.hp = 999; app.state.hero.maxHp = 999 end
    if MU.rw then
      app.rs_t = (app.rs_t or 0) + dt
      for i, tt in ipairs({ 0.9, 2.2, 3.6, 6.0 }) do
        if app.rs_t > tt and not app["rs" .. i] then app["rs" .. i] = true; lg.captureScreenshot("reward_" .. i .. ".png") end
      end
      if app.rs_t > 6.4 then love.event.quit() end
    elseif not V.busy() and app.state and not app.state.over then
      app.botTimer = app.botTimer + dt
      if app.botTimer > 0.05 then app.botTimer = 0; botStep() end
    end
  end
  -- --lbshot: скриншоты таблицы лидеров на примерных данных
  if app.opts.lbshot then
    app.lb_t = (app.lb_t or 0) + dt
    if app.lb_t > 0.2 and not app.lb0 then app.lb0 = true; app.scene = "menu"; app.dirty = true end
    if app.lb_t > 0.4 and not app.lb00 then app.lb00 = true; lg.captureScreenshot("lb_menu.png") end
    if app.lb_t > 0.5 and not app.lb1 then app.lb1 = true; LB.demo(); app.mode = "endless"; MU.openLb("endless") end
    if app.lb_t > 0.6 and not app.lb2 then app.lb2 = true; lg.captureScreenshot("lb_list.png") end
    if app.lb_t > 0.8 and not app.lb3 then app.lb3 = true; app.lbSel = LB.boards.endless.rows[1]; app.lbItem = "fortress"; app.dirty = true end
    if app.lb_t > 1.4 and not app.lb4 then app.lb4 = true; lg.captureScreenshot("lb_build.png") end
    if app.lb_t > 1.5 and not app.lb5 then app.lb5 = true; app.lbItem = nil; MU.openLb("tower"); app.lbSel = LB.boards.tower.rows[2]; app.dirty = true end
    if app.lb_t > 1.9 and not app.lb6 then app.lb6 = true; lg.captureScreenshot("lb_tower.png") end
    if app.lb_t > 2.0 and not app.lb7 then app.lb7 = true; app.lbSel = nil; app.dirty = true end
    if app.lb_t > 2.3 and not app.lb8 then app.lb8 = true; lg.captureScreenshot("lb_tower_list.png") end
    if app.lb_t > 2.5 then love.event.quit() end
  end
  if app.opts.pathshot then
    if app.opts.ritual and not app.ritual then app.ritual = app.opts.ritual end
    app.ps_t = (app.ps_t or 0) + dt
    local seq = { { 0.3, "menu" }, { 0.8, "shot:menu_p.png" }, { 1.0, "path" }, { 1.8, "shot:path.png" }, { 2.4, "ach" }, { 3.0, "shot:ach.png" }, { 3.2, "upg" }, { 3.8, "shot:upg.png" }, { 4.0, "setup1" }, { 4.6, "shot:setup1.png" }, { 4.8, "setup2" }, { 5.4, "shot:setup2.png" }, { 5.6, "menu" }, { 6.0, "shot:menu_c.png" }, { 6.2, "credits" }, { 6.6, "shot:credits.png" }, { 6.9, "quit" } }
    for i, e in ipairs(seq) do
      if app.ps_t > e[1] and not app["ps" .. i] then
        app["ps" .. i] = true
        if e[2] == "quit" then love.event.quit()
        elseif e[2]:sub(1, 5) == "shot:" then lg.captureScreenshot(e[2]:sub(6))
        elseif e[2]:sub(1, 5) == "setup" then SEL.open(); SEL.goStep(tonumber(e[2]:sub(6))); app.dirty = true
        else app.scene = e[2]; app.dirty = true end
      end
    end
  end
  if app.scene == "run" then
    V.update(dt)
    local s = app.state
    if (app.opts.bot or app.opts.shots) and not V.busy() and not app.choiceDone then
      app.botTimer = app.botTimer + dt
      if app.botTimer > 0.25 then
        app.botTimer = 0
        if s.over then
          if app.opts.shots then startRun() end
        else botStep() end
      end
    end
  end
  -- --transtest: переходы меню → выбор → забег
  if app.opts.transtest then
    app.tt = (app.tt or 0) + dt
    local t = app.tt
    local function once(k, at, f) if t > at and not app["tt" .. k] then app["tt" .. k] = true; f() end end
    once(1, 0.8, function() app.profile.runs = 5; app.allOpen = true; SEL.open() end)
    once(2, 0.92, function() lg.captureScreenshot("tr_menu_sel.png") end)
    once(3, 1.6, function() SEL.goStep(#app.sel.steps) end)
    once(4, 2.2, function() startRun() end)
    once(5, 2.33, function() lg.captureScreenshot("tr_sel_run.png") end)
    once(6, 3.2, function() lg.captureScreenshot("tr_run.png") end)
    once(7, 3.5, function() love.event.quit() end)
  end
  -- --invtest: список предметов в окне с полями (как в браузере на телефоне)
  if app.opts.invtest then
    app.iv_t = (app.iv_t or 0) + dt
    if app.iv_t > 0.8 and not app.iv1 then
      app.iv1 = true
      love.window.setMode(640, 900, { resizable = true, highdpi = true })
      if love.resize then love.resize(lg.getWidth(), lg.getHeight()) end
      local s = app.state
      for _, id in ipairs({ "ny_scarf", "ny_trumpet", "ny_candy", "ny_drum", "bandage", "herbs", "whetstone", "thorn_ring", "candle", "conduit" }) do
        if G.Items.list[id] then s.items[#s.items + 1] = { id = id, n = 1 } end
      end
      for _, id in ipairs({ "lucky_coin", "iron_ring", "soft_boots", "focus_lens", "flask_belt" }) do s.items[#s.items + 1] = { id = id, n = 1 } end
      V.info = { inv = true }; V.invScroll = 330
    end
    if app.iv_t > 1.6 and not app.iv2 then app.iv2 = true; lg.captureScreenshot("inv_box.png") end
    if app.iv_t > 1.9 then love.event.quit() end
  end
  -- --textfit: тексты влезают в рамки и не налезают друг на друга (client/textfit.lua)
  if app.opts.textfit and not app.tfDone and (app.tf_t or 0) > 0.5 then
    app.tfDone = true
    require("client.textfit").run(app)
    love.event.quit()
  end
  if app.opts.textfit then app.tf_t = (app.tf_t or 0) + dt end
  -- --infotest: описание каждой карты каждого вида (ловит ошибки в infoSpec)
  if app.opts.infotest and not app.itDone then
    app.itDone = true
    local cards, bad = {}, 0
    for id in pairs(G.TRACES) do cards[#cards + 1] = { kind = "trace", id = id, v = 1 } end
    for id, def in pairs(G.Enemies.list) do cards[#cards + 1] = { kind = "enemy", id = id, v = 3, zone = def.zone or "front", status = def.status } end
    for _, b in ipairs(G.Enemies.bosses) do cards[#cards + 1] = { kind = "boss", id = b.id, name = b.name, v = 10 }; cards[#cards + 1] = { kind = "boss", id = b.id, name = b.name, v = 0 } end
    for _, k in ipairs({ "gold", "potion", "shield", "mana", "heart", "gift", "toxin", "blade", "shrine", "merchant", "ritual_gift", "ritual_omen" }) do cards[#cards + 1] = { kind = k, v = 2 } end
    for k in pairs(G.CARD_KINDS) do cards[#cards + 1] = { kind = k, v = 2 } end
    for id in pairs(G.Items.list) do cards[#cards + 1] = { kind = "item", id = id, v = 0 } end
    for _, c in ipairs(cards) do
      local ok, err = pcall(V.infoSpec, { card = c, r = 1, c = 1 })
      if not ok then bad = bad + 1; print("INFO FAIL", c.kind, c.id, err) end
    end
    for id in pairs(G.Items.list) do
      local ok, err = pcall(V.infoSpec, { item = { id = id, n = 1 } })
      if not ok then bad = bad + 1; print("ITEM FAIL", id, err) end
    end
    print("INFOTEST", #cards, "bad", bad)
    love.event.quit()
  end
  -- --icetest: шаг на наледь (повтор зависания)
  if app.opts.icetest then
    app.it_t = (app.it_t or 0) + dt
    local t = app.it_t
    local function once(k, at, f) if t > at and not app["it" .. k] then app["it" .. k] = true; f() end end
    once(1, 1.0, function()
      local s = app.state
      s.hero.col, s.hero.x = 1, 1
      s.board[1] = { {kind="trace", id="ice", v=0}, {kind="enemy", id="ny_snowkid", v=2, zone="front"}, {kind="potion", v=4} }
      s.board[2] = { {kind="enemy", id="ny_snowball", v=4, zone="passive"}, {kind="enemy", id="ny_snowkid", v=1, zone="front"}, {kind="gold", v=3} }
      s.board[3] = { {kind="enemy", id="ny_frost_rat", v=1, zone="front"}, {kind="none"}, {kind="gift", v=0} }
      V.start(s)
    end)
    once(2, tonumber(os.getenv("ICE_T") or 16), function() print("FPS", love.timer.getFPS()); lg.captureScreenshot("ice_1.png"); act({ type = "move", col = 1 }) end)
    once(3, tonumber(os.getenv("ICE_T") or 16) + 0.25, function() lg.captureScreenshot("ice_2.png") end)
    once(4, tonumber(os.getenv("ICE_T") or 16) + 3, function() print("BUSY", V.busy(), app.state.turn, "FPS", love.timer.getFPS()); lg.captureScreenshot("ice_3.png") end)
    once(5, tonumber(os.getenv("ICE_T") or 16) + 3.3, function() love.event.quit() end)
  end
  -- --cards <сезон|all>: настоящие карты всех монстров и боссов сезона листами -> cards_<сезон>_<стр>_f<кадр>.png
  -- (4 кадра анимации с шагом 0.15 с). CARDS_IDS=id,id — только эти. Для проверки арта и шоукейса.
  if app.opts.cards then
    app.cd_t = (app.cd_t or 0) + dt
    local frame = app.cd_frame or 0
    if app.cd_t > 1 + frame * 0.15 and frame < 4 then
      app.cd_frame = frame + 1
      local Dr, Gm = require("client.draw"), require("core.game")
      local E = Gm.Enemies
      local want = app.opts.cards
      local pre = { magic = "mg_", void = "vd_", dragons = "dr_", newyear = "ny_" }
      local function inSeason(id)
        if want == "all" then return true end
        if pre[want] then return id:sub(1, #pre[want]) == pre[want] end
        for _, p in pairs(pre) do if id:sub(1, #p) == p then return false end end
        return true
      end
      local only
      if os.getenv("CARDS_IDS") then only = {}; for id in os.getenv("CARDS_IDS"):gmatch("[^,]+") do only[id] = true end end
      local mons, boss = {}, {}
      for id in pairs(E.list) do if inSeason(id) and (not only or only[id]) then mons[#mons + 1] = id end end
      for _, b in ipairs(E.bosses) do if inSeason(b.id) and (not only or only[b.id]) then boss[#boss + 1] = b end end
      table.sort(mons)
      Dr.season = (want ~= "all" and want ~= "dungeon") and want or nil
      local CW, CH, GAP, COLS = Dr.CW, Dr.CH, 14, 6
      local cellW, cellH = CW + GAP, CH + GAP
      local bossW = CW * 3 + 2 * (Dr.GAP or 8)
      local perPage = COLS * 4
      local pages = math.max(1, math.ceil(#mons / perPage))
      local page = 0
      local function newPage(rows, wide)
        local cw = wide and (2 * (bossW + GAP) + GAP) or (COLS * cellW + GAP)
        local cv = lg.newCanvas(cw, rows * cellH + GAP)
        lg.setCanvas(cv); lg.clear(0.07, 0.06, 0.09, 1)
        return cv
      end
      for p = 1, pages do
        local slice = {}
        for i = (p - 1) * perPage + 1, math.min(#mons, p * perPage) do slice[#slice + 1] = mons[i] end
        if #slice > 0 then
          page = page + 1
          local cv = newPage(math.ceil(#slice / COLS))
          for i, id in ipairs(slice) do
            local cx = GAP + ((i - 1) % COLS) * cellW + CW / 2
            local cy = GAP + math.floor((i - 1) / COLS) * cellH + CH / 2
            Dr.card({ kind = "enemy", id = id, v = 7, zone = E.list[id].zone, status = E.list[id].status }, { x = cx, y = cy, a = 1 })
          end
          lg.setCanvas()
          cv:newImageData():encode("png", string.format("cards_%s_%02d_f%d.png", os.getenv("CARDS_TAG") or want, page, frame))
        end
      end
      -- CARDS_SINGLE=1: ещё и каждая карта отдельным файлом card_<id>_f<кадр>.png (для шоукейса)
      if os.getenv("CARDS_SINGLE") then
        local function one(c, w, id)
          local cv = lg.newCanvas(w + 2 * GAP, CH + 2 * GAP)
          lg.setCanvas(cv); lg.clear(0, 0, 0, 0)
          Dr.card(c, { x = GAP + w / 2, y = GAP + CH / 2, a = 1 })
          lg.setCanvas()
          cv:newImageData():encode("png", string.format("card_%s_f%d.png", id, frame))
        end
        for _, id in ipairs(mons) do one({ kind = "enemy", id = id, v = 7, zone = E.list[id].zone, status = E.list[id].status }, CW, id) end
        for _, b in ipairs(boss) do one({ kind = "boss", id = b.id, v = 30, name = b.name, trait = b.trait }, bossW, b.id) end
      end
      -- CARDS_KINDS=1: ещё лист со всеми прочими картами (виды карт сезонов, следы, яды, сундуки) — проверка подписей
      if os.getenv("CARDS_KINDS") then
        local G = require("core.game")
        local list = {}
        local seen = {}
        for k in pairs(G.CARD_KINDS or {}) do list[#list + 1] = { kind = k, v = 3 } end
        for id in pairs(G.TRACES or {}) do list[#list + 1] = { kind = "trace", id = id, v = 3 } end
        for k in pairs(require("client.sprites").kind or {}) do if not seen[k] then list[#list + 1] = { kind = k, v = 3 } end end
        table.sort(list, function(x, y) return (x.kind .. (x.id or "")) < (y.kind .. (y.id or "")) end)
        -- карты выбора башни: на них спрайт финального босса (бывает крупный ручной арт)
        for _, sp in ipairs({ "h_mg_darkmaster", "h_mg_rootking", "h_vd_fallen_master", "h_rat", "big_demon" }) do
          list[#list + 1] = { kind = "choice", id = "level:" .. sp, title = "Коридоры Хогвартса", sprite = sp, cat = "find" }
        end
        local rows = math.ceil(#list / COLS)
        local cv = newPage(rows)
        for i, c in ipairs(list) do
          local cx = GAP + ((i - 1) % COLS) * cellW + CW / 2
          local cy = GAP + math.floor((i - 1) / COLS) * cellH + CH / 2
          pcall(Dr.card, c, { x = cx, y = cy, a = 1 })
        end
        lg.setCanvas()
        cv:newImageData():encode("png", string.format("cards_%s_kinds_f%d.png", os.getenv("CARDS_TAG") or want, frame))
      end
      if #boss > 0 then
        page = page + 1
        local cv = newPage(math.ceil(#boss / 2), true)
        for i, b in ipairs(boss) do
          local cx = GAP + ((i - 1) % 2) * (bossW + GAP) + bossW / 2
          local cy = GAP + math.floor((i - 1) / 2) * cellH + CH / 2
          Dr.card({ kind = "boss", id = b.id, v = 30, name = b.name, trait = b.trait }, { x = cx, y = cy, a = 1 })
        end
        lg.setCanvas()
        cv:newImageData():encode("png", string.format("cards_%s_%02d_f%d.png", os.getenv("CARDS_TAG") or want, page, frame))
      end
      if frame == 3 then print("CARDS", want, #mons, "монстров", #boss, "боссов", page, "листов"); love.event.quit() end
    end
    return
  end
  -- --seasonshot <уровень>: забег на этом уровне (--floor N) и Комната с вещами его сезона -> season_run.png, season_room.png
  if app.opts.seasonshot then
    V.coachProfile = nil; V.coach = nil -- без обучающих подсказок на снимке
    app.sx_t = (app.sx_t or 0) + dt
    local t = app.sx_t
    local function once(k, at, f) if t > at and not app["sx" .. k] then app["sx" .. k] = true; f() end end
    local tag = (os.getenv("SHOT_TAG") or "")
    once(1, 2.2, function() lg.captureScreenshot("season_run" .. tag .. ".png") end)
    once(2, 2.4, function()
      local R = require("core.data.room")
      local S = require("core.data.seasons")
      local sid = S.seasonOf(app.opts.seasonshot)
      local room = R.newRoom(); room.size = 3; room.light = 3
      local x = 5
      local function rng(n) x = (x * 48271 + 11) % 2147483647; return x % n + 1 end
      local list = {}
      -- вещи именно этой башни (src = id башни; у Подземелья src = "dungeon")
      local lv = app.opts.seasonshot
      for _, it in ipairs(R.items) do
        if it.src == lv or (it.src == "dungeon" and sid == "dungeon") then list[#list + 1] = it; app.profile.decor[it.id] = 2 end
      end
      for _, it in ipairs(list) do
        for _ = 1, 60 do
          local p = { id = it.id, x = rng(10) - 1, y = rng(10) - 1, rot = 0 }
          if it.kind == "wall" then p.wall = rng(2); p.y = p.wall end
          if R.canPlace(room, it, p.x, p.wall or p.y, p.rot) then
            if it.kind == "wall" then p.y = 0 end
            room.placed[#room.placed + 1] = p
            break
          end
        end
      end
      app.profile.room = room
      RM.open()
    end)
    once(3, 3.2, function() lg.captureScreenshot("season_room" .. tag .. ".png") end)
    once(4, 3.4, function() love.event.quit() end)
  end
  -- --stacksheet: подставки по четыре в комнате, на каждой вещь сверху -> stacksheet_NN.png
  -- SHEET_HOSTS=id,id (по умолчанию все с surface), SHEET_SURF=id:26,id:14 — подобрать высоту без правки данных,
  -- SHEET_TOP=id — что ставить сверху (по умолчанию маленький подарок)
  if app.opts.stacksheet then
    app.ss2_t = (app.ss2_t or 0) + dt
    local R = require("core.data.room")
    if not app.ss2 then
      for id, v in (os.getenv("SHEET_SURF") or ""):gmatch("([%w_]+):(%d+)") do if R.byId[id] then R.byId[id].surface = tonumber(v) end end
      local hosts = {}
      if os.getenv("SHEET_HOSTS") then for id in os.getenv("SHEET_HOSTS"):gmatch("[^,]+") do hosts[#hosts + 1] = id end
      else for _, it in ipairs(R.items) do if it.surface and not it.retired then hosts[#hosts + 1] = it.id end end end
      app.ss2 = { hosts = hosts, page = 0, top = os.getenv("SHEET_TOP") or "ny_box_small" }
    end
    local S = app.ss2
    -- SHEET_SCENE=id:x:y,id:x:y: одна сцена, вещи ставятся по очереди, как пальцем (с подставкой под ними)
    if os.getenv("SHEET_SCENE") and not S.scene then
      S.scene = true
      local room = R.newRoom(); room.size = 1
      for id, x, y in os.getenv("SHEET_SCENE"):gmatch("([%w_]+):(%d+):(%d+)") do
        local p = { id = id, rot = 0 }
        local ok, host = R.canPlace(room, R.byId[id], tonumber(x), tonumber(y), 0)
        print("SCENE", id, x, y, ok, host and host.id or "-")
        if ok then R.moveTo(room, p, tonumber(x), tonumber(y)) end
      end
      app.profile.room = room
      RM.open()
      S.hosts = { "scene" }
      S.page, S.shotAt = 0, app.ss2_t + 0.3
      return
    end
    if not S.shotAt then
      local per = os.getenv("SHEET_ONE") and 1 or 4
      local from = S.page * per + 1
      if not S.hosts[from] then
        S.endAt = S.endAt or app.ss2_t + 0.5
        if app.ss2_t > S.endAt then love.event.quit() end
        return
      end
      local room = R.newRoom(); room.size = 1
      local spots = { { 0, 0 }, { 3, 0 }, { 0, 3 }, { 3, 3 } }
      for k = 0, per - 1 do
        local id = S.hosts[from + k]
        if id then
          local it = R.byId[id]
          local p = { id = id, x = per == 1 and 1 or spots[k + 1][1], y = per == 1 and 1 or spots[k + 1][2], rot = 0 }
          room.placed[#room.placed + 1] = p
          local ti = R.byId[S.top]
          local w, d = R.footprint(it, 0)
          -- вещь сверху на каждую клетку подставки: видно, ровно ли стоит вся плоскость
          for cx = 0, w - 1 do for cy = 0, d - 1 do
            if R.canPlace(room, ti, p.x + cx, p.y + cy, 0) then R.moveTo(room, { id = S.top, rot = 0 }, p.x + cx, p.y + cy) end
          end end
          print("SHEET", S.page + 1, k + 1, id, it.surface)
        end
      end
      app.profile.room = room
      RM.open()
      S.shotAt = app.ss2_t + 0.3
    elseif not S.shot and app.ss2_t > S.shotAt then
      lg.captureScreenshot(string.format("stacksheet_%02d.png", S.page + 1))
      S.shot = true
    elseif S.shot and app.ss2_t > S.shotAt + 0.3 then
      S.page, S.shotAt, S.shot = S.page + 1, nil, nil
    end
  end
  -- --stacktest: перетащить мелочь на каждую подставку, как пальцем; печатает итог и снимает stack_<id>.png
  if app.opts.stacktest then
    app.st_t = (app.st_t or 0) + dt
    local R = require("core.data.room")
    local hosts = {}
    for id in (os.getenv("STACK_HOSTS") or "table_wood,coffee_table,bedside,drawer,tv_stand,ny_table_glass"):gmatch("[^,]+") do hosts[#hosts + 1] = id end
    local small = os.getenv("STACK_ITEM") or "laptop"
    app.st_i = app.st_i or 1
    local id = hosts[app.st_i]
    if not id then love.event.quit(); return end
    if not app.st_go then
      app.st_go = true
      local room = R.newRoom(); room.size = 1
      room.placed = { { id = id, x = 1, y = 1, rot = 0 }, { id = small, x = 4, y = 5, rot = 0 } }
      app.profile.room = room
      RM.open()
      local hi = R.byId[id]
      local w, d = R.footprint(hi, 0)
      -- палец на ноутбуке, тянем так, чтобы его спрайт встал в середину столешницы
      local sx, sy = RM.screenOf(room, 4.5, 5.5)
      local tx, ty = RM.screenOf(room, 1 + w / 2, 1 + d / 2)
      local k = RM.screenOf and (select(2, RM.screenOf(room, 1, 1)) - select(2, RM.screenOf(room, 0, 0))) / 27 or 1
      ty = ty - (hi.surface or 0) * k
      RM.pressed(sx, sy - 10)
      RM.moved(sx + 5, sy - 30)
      RM.moved(tx, ty + 24)
      local dg = RM.drag
      app.st_res = string.format("%s: cell=%s ok=%s", id, dg and dg.cell and (dg.cell.x .. "," .. dg.cell.y) or "nil", tostring(dg and dg.ok))
      app.st_shot = app.st_t + 0.3
    elseif app.st_shot and app.st_t > app.st_shot then
      lg.captureScreenshot("stack_" .. id .. ".png")
      local dg = RM.drag
      RM.released(dg and dg.x or 0, dg and dg.y or 0)
      local lap
      for _, p in ipairs(app.profile.room.placed) do if p.id == small then lap = p end end
      local host = lap and R.hostOf(app.profile.room, lap)
      print("STACK", app.st_res, "-> " .. (lap and (lap.x .. "," .. lap.y) or "?") .. " on " .. (host and host.id or "floor"))
      app.st_i, app.st_go, app.st_shot = app.st_i + 1, nil, nil
    end
  end
  -- --roomshot: Комната с примерной коллекцией, отделка, гости
  if app.opts.roomshot then
    app.rm_t = (app.rm_t or 0) + dt
    local t = app.rm_t
    local function once(k, at, f) if t > at and not app["rm" .. k] then app["rm" .. k] = true; f() end end
    once(1, 0.2, function()
      local R = require("core.data.room")
      app.profile.coins = 900
      for i, it in ipairs(R.items) do if i % 2 == 1 or it.src ~= "dungeon" then app.profile.decor[it.id] = 1 end end
      app.profile.trophies = { tower = 3, ny_forest = 1, ny_workshop = 2 }
      app.profile.room = R.demoRoom(7)
      app.profile.room.size = 1
      local ok = {}
      for _, p in ipairs(app.profile.room.placed) do if (p.x or 0) < 6 and (p.y or 0) < 6 then ok[#ok + 1] = p; app.profile.decor[p.id] = (app.profile.decor[p.id] or 0) + 1 end end
      app.profile.room.placed = ok
      RM.open()
    end)
    once(2, 0.8, function() lg.captureScreenshot("room_1.png") end)
    once(3, 1.0, function() RM.sel = app.profile.room.placed[2]; app.dirty = true end)
    once(4, 1.4, function() lg.captureScreenshot("room_sel.png") end)
    once(5, 1.6, function() RM.sel = nil; RM.tab = "finish"; app.dirty = true end)
    once(6, 2.0, function() lg.captureScreenshot("room_finish.png") end)
    once(7, 2.2, function() local R = require("core.data.room"); app.profile.room = R.demoRoom(3); app.profile.room.size = 3; app.profile.room.light = 3; RM.tab = "items"; app.dirty = true end)
    once(8, 2.8, function() lg.captureScreenshot("room_big.png") end)
    once(9, 3.0, function() local R = require("core.data.room"); RM.openVisit("Аня", R.demoRoom(11), { ny_caves = 3 }) end)
    once(10, 3.5, function() lg.captureScreenshot("room_visit.png") end)
    once(11, 3.7, function() love.event.quit() end)
  end
  -- --selshot: экраны выбора перед забегом (каждый шаг + перетаскивание героя)
  if app.opts.selshot then
    app.ss_t = (app.ss_t or 0) + dt
    local t = app.ss_t
    local function once(k, at, f) if t > at and not app["ss" .. k] then app["ss" .. k] = true; f() end end
    once(1, 0.2, function() app.profile.runs = 5; app.allOpen = true; SEL.open() end)
    for i = 1, 6 do
      once("s" .. i, 0.2 + i * 0.8, function() lg.captureScreenshot("sel_" .. i .. ".png") end)
      once("g" .. i, 0.6 + i * 0.8, function() if app.sel.steps[i + 1] then SEL.goStep(i + 1) end end)
    end
    -- перетаскивание героя на карту и выбор
    once("d", 5.6, function() SEL.goStep(1) end)
    once("d1", 6.1, function() SEL.press(270, 765); SEL.move(330, 600); SEL.move(352, 575) end)
    once("ds", 6.3, function() lg.captureScreenshot("sel_drag.png") end)
    once("dr", 6.4, function() SEL.release(352, 575) end)
    once("tr", 6.7, function() lg.captureScreenshot("sel_trans.png") end)
    once("r1", 7.4, function() SEL.goStep("ritual"); end)
    once("r1s", 7.75, function() lg.captureScreenshot("sel_ritual.png") end)
    once("r2", 7.8, function() SEL.press(400, 565); SEL.move(300, 565); SEL.move(200, 565) end)
    once("r3", 7.9, function() lg.captureScreenshot("sel_swipe.png"); SEL.release(200, 565) end)
    once("r4", 8.0, function() lg.captureScreenshot("sel_swipe2.png") end)
    once("r45", 8.15, function() lg.captureScreenshot("sel_swipe25.png") end)
    once("r5", 8.6, function() lg.captureScreenshot("sel_swipe3.png") end)
    once("q", 8.8, function() love.event.quit() end)
  end
  if app.opts.menushot then
    app.ms_t = (app.ms_t or 0) + dt
    if app.ms_t > 1.0 and not app.ms_done then app.ms_done = true; lg.captureScreenshot("menu.png") end
    if app.ms_t > 1.3 then love.event.quit() end
  end
  if app.opts.tipshot then
    app.tp_t = (app.tp_t or 0) + dt
    local s = app.state
    local tc
    for c = math.max(1, s.hero.col - 1), math.min(3, s.hero.col + 1) do
      if s.board[1][c].kind == "enemy" then tc = c end
    end
    tc = tc or s.hero.col
    if app.tp_t > 2 then app.mx, app.my = V.colX(tc), V.rowY(1); app.dirty = true end
    if app.tp_t > 2.6 and not app.tp_s then app.tp_s = true; lg.captureScreenshot("tip.png") end
    if app.tp_t > 2.9 then love.event.quit() end
  end
  if app.opts.dragtest and not app.opts.notdrag then
    app.dt_t = (app.dt_t or 0) + dt
    local t = app.dt_t
    local function px(vx, vy) return app.ox + vx * app.scale, app.oy + vy * app.scale end
    local hx, hy = V.heroX(), V.rowY(0)
    local acts = G.legal(app.state)
    local tx = V.laneX(G.laneOf(app.state, 1, acts[#acts].col or acts[1].col))
    if t > 2.5 and not app.dt_p then app.dt_p = true; love.mousepressed(px(hx, hy)) end
    if app.dt_p and not app.dt_r and t < 3.3 then
      local k = math.min(1, (t - 2.5) / 0.6)
      love.mousemoved(px(hx + (tx - hx) * k * 0.8, hy + (V.rowY(1) - hy) * k * 0.8))
    end
    if t > 3.0 and not app.dt_s1 then app.dt_s1 = true; lg.captureScreenshot("drag_1.png") end
    if t > 3.3 and not app.dt_r then app.dt_r = true; love.mousereleased(px(V.hero.x, V.hero.y)) end
    if t > 3.42 and not app.dt_s2 then app.dt_s2 = true; lg.captureScreenshot("drag_2.png") end
    if t > 4.5 and not app.dt_s3 then app.dt_s3 = true; lg.captureScreenshot("drag_3.png") end
    if t > 4.8 then love.event.quit() end
  end
  if app.opts.shots then
    app.shotTimer = app.shotTimer + dt
    if app.shotTimer >= (app.opts.every or 0.5) then
      app.shotTimer = 0
      app.shots = app.shots + 1
      if app.shots > (app.opts.skip or 0) then
        lg.captureScreenshot(string.format("shot_%03d.png", app.shots))
      end
      if app.shots >= app.opts.shots + (app.opts.skip or 0) then
        app.quitAt = (app.quitAt or 0) + 1
      end
    end
    if app.quitAt and app.quitAt > 2 then love.event.quit() end
  end
end

local function drawMenu()
  lg.setFont(A.fonts.px40)
  lg.setColor(0, 0, 0, 0.7)
  lg.printf("ГЛУБИНЫ", 4, 124, A.W, "center")
  lg.setColor(1, 0.82, 0.4)
  lg.printf("ГЛУБИНЫ", 0, 120, A.W, "center")
  lg.setFont(A.fonts.ui16b)
  lg.setColor(A.colors.dim)
  lg.printf("карточный спуск в подземелье", 0, 180, A.W, "center")
  app.menuRects = {}
  for i, id in ipairs(app.heroes) do
    local hd = G.Heroes.list[id]
    local x, y, w, h = 40, 250 + (i - 1) * 230, A.W - 80, 200
    local sel = app.heroIdx == i
    V.panel(x, y, w, h, 1)
    if sel then
      lg.setColor(1, 0.85, 0.4, 0.9); lg.setLineWidth(2); lg.rectangle("line", x - 4, y - 4, w + 8, h + 8)
    end
    D.hero({ x = x + 80, y = y + 100, sx = 0.8, sy = 0.8 }, hd.name, id)
    lg.setFont(A.fonts.ui22b)
    lg.setColor(1, 0.9, 0.7)
    lg.print(hd.name, x + 160, y + 14)
    lg.setFont(A.fonts.ui14)
    lg.setColor(A.colors.text)
    local items = {}
    for _, it in ipairs(hd.items) do items[#items + 1] = G.Items.list[it].name end
    lg.print("HP " .. hd.hp .. "   Броня " .. hd.armor, x + 160, y + 46)
    lg.printf("Старт: " .. table.concat(items, ", "), x + 160, y + 68, w - 175)
    -- выбор умения
    local pi = app.powerIdx[id]
    local pid = hd.powers[pi]
    local p = G.Heroes.powers[pid]
    local bx, by, bw, bh = x + 160, y + 118, w - 180, 66
    lg.setColor(0.2, 0.15, 0.3)
    lg.rectangle("fill", bx, by, bw, bh)
    lg.setFont(A.fonts.ui16b)
    lg.setColor(0.85, 0.75, 1)
    lg.print("Умение: " .. p.name .. " (" .. p.cost .. ")  ›", bx + 10, by + 6)
    lg.setFont(A.fonts.ui14)
    lg.setColor(A.colors.text)
    lg.printf(p.desc, bx + 10, by + 30, bw - 20)
    app.menuRects[#app.menuRects + 1] = { x = x, y = y, w = w, h = h, hero = i, power = { bx, by, bw, bh } }
  end
  local bx, by, bw, bh = A.W / 2 - 130, 760, 260, 70
  lg.setColor(0.75, 0.5, 0.15)
  lg.rectangle("fill", bx, by, bw, bh)
  lg.setColor(1, 0.9, 0.6)
  lg.setLineWidth(2)
  lg.rectangle("line", bx + 1, by + 1, bw - 2, bh - 2)
  lg.setFont(A.fonts.px20)
  lg.setColor(1, 1, 1)
  lg.printf("ВПЕРЁД", bx, by + 25, bw, "center")
  app.startRect = { bx, by, bw, bh }
end

local function drawOverOverlay()
  local s = app.state
  if not s.over or V.busy() then return end
  lg.setColor(0, 0, 0, 0.7)
  lg.rectangle("fill", 0, 0, A.W, A.H)
  V.panel(50, 300, A.W - 100, 320, 1)
  lg.setFont(A.fonts.px28)
  if s.won then lg.setColor(1, 0.85, 0.4) else lg.setColor(1, 0.35, 0.3) end
  lg.printf(s.won and "Победа" or "Вы пали", 50, 340, A.W - 100, "center")
  lg.setFont(A.fonts.ui16b)
  lg.setColor(A.colors.text)
  lg.printf("Уровень " .. s.level.idx .. " из " .. (G.floors(s) or "∞") .. "\nУбито врагов: " .. s.stats.kills .. "\nПредметов: " .. #s.items .. "\nСчёт: " .. G.score(s), 50, 400, A.W - 100, "center")
  local bx, by, bw, bh = A.W / 2 - 120, 530, 240, 60
  MU.cta(bx, by, bw, bh, "Ещё раз", nil, A.fonts.px14)
  app.againRect = { bx, by, bw, bh }
end

local drawPerf
function drawPerf_impl()
  local st = lg.getStats()
  lg.setFont(A.fonts.ui14)
  lg.setColor(0, 0, 0, 0.7)
  lg.rectangle("fill", 6, 64, 330, 170, 6, 6)
  lg.setColor(0.6, 1, 0.6)
  local snow = V.snow and (V.SN.low and "облегчённый" or "полный") or "нет"
  lg.print(string.format("FPS %d   draw calls %d\nкадр: отрисовка %.1f мс, логика %.1f мс\npresent %.1f мс, между кадрами %.1f мс\nхолст %d×%d (dpi %.2f)\ntexture mem %.1f MB, Lua %.1f MB\nкадров %d, снег: %s", love.timer.getFPS(), st.drawcalls, app.perfDraw or 0, app.perfUpd or 0, app.perfPres or 0, app.perfGap or 0, lg.getPixelWidth(), lg.getPixelHeight(), lg.getDPIScale(), st.texturememory / 1048576, collectgarbage("count") / 1024, app.frames, snow), 14, 70)
end
drawPerf = drawPerf_impl
app.drawPerf = drawPerf_impl

function love.draw()
  lg.push()
  lg.translate(app.ox, app.oy)
  lg.scale(app.scale)
  lg.setScissor(app.ox, app.oy, A.W * app.scale, A.H * app.scale)
  local sx, sy = FX.offset()
  lg.setColor(1, 1, 1)
  drawBackground()
  if app.scene == "menu" then
    MU.drawMenu()
  elseif app.scene == "path" then
    MU.drawPath()
  elseif app.scene == "upg" then
    MU.drawUpg()
  elseif app.scene == "setup" then
    SEL.draw()
  elseif app.scene == "ach" then
    MU.drawAch()
  elseif app.scene == "credits" then
    MU.drawCredits()
  elseif app.scene == "lb" then
    MU.drawLb()
  elseif app.scene == "room" then
    RM.draw()
  else
    if V.snow then V.SN.drawBack() end
    lg.push()
    lg.translate(sx, sy)
    local bm = app.benchMode
    if bm ~= "noboard" and bm ~= "bare" then V.drawBoard() end
    FX.drawParticles()
    FX.drawFloaters()
    V.BK.draw()
    lg.pop()
    if V.snow then V.SN.drawFront() end
    if bm ~= "nohud" and bm ~= "bare" then V.drawHud(); FX.drawFloaters("hud") end
    V.drawTutorial()
    V.drawCoach()
    V.drawTooltips(app.mx, app.my)
    V.drawBanner()
    V.drawModal()
    V.drawInfo()
    FX.drawOverlay(A.W, A.H)
    if app.state.over and not V.busy() then
      if MU.rw then MU.drawRewards() else drawOverOverlay() end
      lg.push(); lg.translate(sx, sy); FX.drawParticles(); lg.pop()
    end
  end
  MU.drawToasts()
  if app.perf then drawPerf() end
  lg.setScissor()
  lg.pop()
end

local function inRect(x, y, r) return r and x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] end

-- На телефоне браузер после касания присылает ещё и «мышиные» события той же точки:
-- одно касание пришло бы дважды (открыть описание и тут же закрыть). Пока недавно было
-- касание, события настоящей мыши пропускаем.
local function ghost(istouch)
  local now = love.timer.getTime()
  if istouch then app.lastTouch = now; return false end
  return app.lastTouch ~= nil and now - app.lastTouch < 1.0
end

function love.wheelmoved(dx, dy)
  if V.info and V.info.inv then
    V.invScroll = math.max(0, math.min(V.invMaxScroll(), V.invScroll - dy * 40))
    app.dirty = true
  end
end

function love.mousemoved(x, y, dx, dy, istouch)
  if ghost(istouch) then return end
  local vx, vy = toVirtual(x, y)
  -- прокрутка списка предметов пальцем
  if app.invDrag then
    local d = vy - app.invDrag.y
    if math.abs(d) > 8 then app.invDrag.moved = true end
    V.invScroll = math.max(0, math.min(V.invMaxScroll(), app.invDrag.s - d))
    app.dirty = true
    return
  end
  app.mx, app.my = vx, vy
  if app.scene == "menu" then MU.moveMenu(vx, vy) end
  if app.scene == "setup" then SEL.move(vx, vy) end
  if app.scene == "room" then RM.moved(vx, vy); return end
  if app.scene == "run" and app.drag then
    local d = app.drag
    V.hero.x, V.hero.y = vx - d.ox, vy - d.oy
    V.hero.rot = math.max(-0.18, math.min(0.18, V.hero.rot + (vx - d.lx) * 0.004))
    d.lx = vx
    V.hover = V.moveTargetAt(V.hero.x, V.hero.y, true)
  end
  app.dirty = true
end

function love.mousepressed(x, y, button, istouch)
  if ghost(istouch) then return end
  local vx, vy = toVirtual(x, y)
  app.mx, app.my = vx, vy
  app.dirty = true
  if app.scene == "menu" or app.scene == "path" or app.scene == "ach" or app.scene == "upg" or app.scene == "setup" or app.scene == "credits" or app.scene == "lb" then SND.play("click", 0.7) end
  if app.scene == "menu" then
    if MU.inRect(vx, vy, app.soundRect) then
      app.profile.settings.muted = SND.toggle()
      PF.save(app.profile)
      return
    end
    local r = MU.pressMenu(vx, vy)
    if r == "start" then startRun() elseif r == "continue" then continueRun() end
    return
  end
  if app.scene == "setup" then
    if SEL.press(vx, vy) == "start" then PL.haptic("medium"); startRun() end
    return
  end
  if app.scene == "room" then RM.pressed(vx, vy); return end
  if app.scene == "upg" then
    if MU.pressUpg(vx, vy) then PF.save(app.profile); SND.play("levelup", 0.7); PL.haptic("success") end
    return
  end
  if app.scene == "path" or app.scene == "ach" or app.scene == "credits" then MU.pressBack(vx, vy); return end
  if app.scene == "lb" then MU.pressLb(vx, vy); return end
  local s = app.state
  if s.over then
    if V.busy() then V.speed = 3; return end
    if MU.rw then
      local r = MU.pressRewards(vx, vy)
      if r == "again" then startRun() elseif r == "menu" then app.scene = "menu" end
    elseif inRect(vx, vy, app.againRect) then app.scene = "menu" end
    return
  end
  -- экран описания карты закрывается любым нажатием
  if V.info then
    -- список предметов: нажатие может начать прокрутку, закрываем на отпускании
    if V.info.inv then app.invDrag = { y = vy, s = V.invScroll, moved = false }; return end
    -- защита от двойного события одного касания
    if love.timer.getTime() - (V.infoT or 0) > 0.3 then V.info = nil end
    return
  end
  if inRect(vx, vy, V.menuBtn) and not app.drag then app.scene = "menu"; return end
  if V.busy() then V.speed = 3; return end
  if s.pending then
    local idx = V.optionAt(vx, vy)
    if idx == -1 then
      if G.canReroll(s) then act({ type = "reroll" }) end
    elseif idx and (idx == 0 or G.canAfford(s, s.pending.options[idx])) then act({ type = "choose", idx = idx }) end
    return
  end
  if V.hitPower(vx, vy) then
    if G.canUsePower(s) then act({ type = "power" }) end
    return
  end
  -- ход только перетаскиванием героя
  if V.hitHero(vx, vy) then
    T.cancel(V.hero)
    app.drag = { ox = vx - V.hero.x, oy = vy - V.hero.y, lx = vx, sx = vx, sy = vy }
    V.dragging = true
    T.to(V.hero, 0.12, { sx = 1.08, sy = 1.08 }, "outBack")
    return
  end
  -- нажатие на карту или предмет — экран с описанием
  local it = V.itemAt(vx, vy)
  if it then V.info = { inv = true }; V.infoT = love.timer.getTime(); return end
  local card, r, c = V.cardAt(vx, vy)
  if card and card.kind ~= "path" and card.kind ~= "none" then V.info = { card = card, r = r, c = c }; V.infoT = love.timer.getTime() end
end

local function endDrag(vx, vy)
  if not app.drag then return end
  local tap = math.abs(vx - app.drag.sx) < 12 and math.abs(vy - app.drag.sy) < 12
  app.drag = nil
  V.dragging = false
  local col = V.moveTargetAt(V.hero.x, V.hero.y, true)
  V.hover = nil
  T.to(V.hero, 0.1, { sx = 1, sy = 1, rot = 0 }, "outQuad")
  if col and not app.state.pending and not app.state.over then
    act({ type = "move", col = col })
    if V.tutorial then
      V.tutorial = false
      app.profile.tut = true
      PF.save(app.profile)
      AN.step("tutorial")
    end
  else
    -- мимо: пружиной назад; просто нажал на героя — рассказ о нём
    T.to(V.hero, 0.35, { x = V.heroX(), y = V.rowY(0) }, "outElastic")
    if tap and not app.state.pending and not app.state.over then V.info = { hero = true }; V.infoT = love.timer.getTime() end
  end
  app.dirty = true
end

function love.mousereleased(x, y, button, istouch)
  if ghost(istouch) then return end
  local vx, vy = toVirtual(x, y)
  if app.invDrag then
    local moved = app.invDrag.moved
    app.invDrag = nil
    if not moved and love.timer.getTime() - (V.infoT or 0) > 0.3 then V.info = nil; V.invScroll = 0 end
    app.dirty = true
    return
  end
  if app.scene == "menu" then
    if MU.releaseMenu(vx, vy) then SND.play("click", 0.6, 1.2); PL.haptic("select") end
    app.dirty = true
    return
  end
  if app.scene == "setup" then SEL.release(vx, vy); app.dirty = true; return end
  if app.scene == "room" then RM.released(vx, vy); return end
  endDrag(vx, vy)
end

function love.keypressed(k)
  if k == "f1" then app.perf = not app.perf; app.dirty = true end
  if k == "m" then app.profile.settings.muted = SND.toggle(); PF.save(app.profile); app.dirty = true end
  if app.scene == "menu" and (k == "left" or k == "right") then
    app.heroIdx = math.max(1, math.min(#app.heroes, app.heroIdx + (k == "left" and -1 or 1)))
    app.dirty = true
  end
  if k == "escape" and app.scene == "run" and V.info then V.info = nil; app.dirty = true; return end
  if k == "escape" then
    if app.scene == "run" then
      if app.state.over then MU.rw = nil end
      app.scene = "menu"
    elseif app.scene == "setup" then
      SEL.back()
    elseif app.scene == "room" then
      RM.escape()
    elseif app.scene == "lb" and app.lbSel then app.lbSel = nil
    elseif app.scene == "path" or app.scene == "ach" or app.scene == "upg" or app.scene == "credits" or app.scene == "lb" then app.scene = "menu"
    elseif love.system.getOS() ~= "Web" then love.event.quit() end
    app.dirty = true
  end
  if app.scene == "run" and not V.busy() and not app.state.pending then
    local s = app.state
    -- стрелки: самая левая / ближайшая / самая правая доступная карта
    local cols = {}
    for c = 1, G.COLS do if G.canMove(s, c) then cols[#cols + 1] = c end end
    local hx = G.heroLane(s)
    local mid, md = cols[1], 9
    for _, c in ipairs(cols) do local d = math.abs(G.laneOf(s, 1, c) - hx); if d < md then mid, md = c, d end end
    if k == "left" or k == "a" then act({ type = "move", col = cols[1] })
    elseif k == "up" or k == "w" then act({ type = "move", col = mid })
    elseif k == "right" or k == "d" then act({ type = "move", col = cols[#cols] })
    elseif k == "space" and G.canUsePower(s) then act({ type = "power" }) end
  end
end

function love.focus() app.dirty = true end
function love.visible() app.dirty = true end

-- ошибки дублируем в консоль (агенту видно без окна); в режиме скриншотов сразу выходим
local defaultErr = love.errorhandler
function love.errorhandler(msg)
  local tb = debug.traceback(tostring(msg), 3)
  print("LUA ERROR: " .. tb)
  if app.opts and (app.opts.shots or app.opts.bot or app.opts.dragtest) then return function() return 1 end end
  return defaultErr(msg)
end
