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

local lg = love.graphics
local app = {
  scene = "menu", scale = 1, ox = 0, oy = 0, dirty = true,
  heroes = { "wanderer", "poisoner", "necromancer", "rogue", "paladin", "pyromancer" }, heroIdx = 1,
  powerIdx = { wanderer = 1, poisoner = 1, necromancer = 1, rogue = 1, paladin = 1, pyromancer = 1 },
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
    elseif a == "--floor" then o.floor = tonumber(args[i + 1]); i = i + 1
    elseif a == "--scene" then o.scene = args[i + 1]; i = i + 1
    elseif a == "--perf" then o.perf = true
    elseif a == "--fast" then o.fast = true
    elseif a == "--skip" then o.skip = tonumber(args[i + 1]); i = i + 1
    elseif a == "--dragtest" then o.dragtest = true
    elseif a == "--menushot" then o.menushot = true
    elseif a == "--tipshot" then o.tipshot = true; o.dragtest = true; o.notdrag = true
    elseif a == "--rewardshot" then o.rewardshot = true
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
  local function glow(cx, cy, rx, ry, col, a)
    lg.setColor(col[1], col[2], col[3], a)
    lg.draw(BG.grad, cx - rx, cy - ry, 0, rx * 2 / BG.N, ry * 2 / BG.N)
  end
  -- цвета свечения: в забеге — от типа этажа (плавный переход), в меню — тёплые
  local want = { { 0.2, 0.15, 0.11 }, { 0.32, 0.22, 0.13 } }
  if app.scene == "run" and app.state and app.state.level then want = G.floorType(app.state).bg end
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
  local mode = app.opts.mode or app.mode or "tower"
  app.state = G.new({ seed = seed, hero = heroId, power = power, asc = mode == "tower" and app.asc or 0,
    mode = mode, upg = (not PF.readonly) and M.runUpg(app.profile) or nil, floor = app.opts.floor,
    locked = (not app.allOpen) and M.lockedItems(app.profile) or nil,
    novice = (not PF.readonly) and (app.profile.runs or 0) < 3 })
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
  local ok, ev = pcall(G.act, s, a)
  if not ok then print("act error: " .. tostring(ev)); return end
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
  PF.readonly = app.opts.bot or app.opts.shots or app.opts.dragtest or app.opts.rewardshot or app.opts.pathshot
  app.allOpen = app.opts.bot or app.opts.shots or app.opts.dragtest
  if app.opts.rewardshot or app.opts.pathshot then app.profile = M.newProfile(); M.ensureDaily(app.profile, PF.today())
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
  SND.startMusicThread()
  -- автоматические режимы (скриншоты, бот) играют без звука
  if PF.readonly or app.opts.menushot then SND.muted = true end
  MU.init(app)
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
  if app.opts.bot or app.opts.shots or app.opts.scene == "run" or app.opts.dragtest then startRun() end
  if app.opts.scene == "menu" then app.scene = "menu" end
end

function love.resize() relayout() end

-- Отрисовка только когда что-то движется: в простое кадры не рисуются.
-- В браузере sleep — это пустой цикл, держащий процессор (на iPhone — нагрев и падение FPS);
-- там темп задаёт сам браузер (requestAnimationFrame), спать не нужно.
local WEB = love.system.getOS() == "Web"
function love.run()
  love.load(love.arg.parseGameArguments(arg), arg)
  love.timer.step()
  return function()
    love.event.pump()
    for name, a, b, c, d, e, f in love.event.poll() do
      if name == "quit" then return a or 0 end
      love.handlers[name](a, b, c, d, e, f)
    end
    local dt = math.min(love.timer.step(), 1 / 20)
    local t0 = love.timer.getTime()
    love.update(dt)
    if app.perf then app.pu = (app.pu or 0) + (love.timer.getTime() - t0) end
    -- кадр анимации спрайтов сменился (8 к/с) — перерисовать
    local af = math.floor(love.timer.getTime() * 8)
    if af ~= app.af then app.af = af; app.dirty = true end
    local need = app.dirty or (BG and BG.moving) or (app.scene == "run" and (V.animating() or V.tutorial or V.info)) or MU.animating() or app.opts.bot or app.opts.shots or app.perf
    if need and lg.isActive() then
      lg.origin()
      lg.clear(0, 0, 0)
      local t1 = love.timer.getTime()
      love.draw()
      if app.perf then app.pd = (app.pd or 0) + (love.timer.getTime() - t1); app.pn = (app.pn or 0) + 1 end
      lg.present()
      app.dirty = false
      app.frames = app.frames + 1
      if app.perf then
        local now = love.timer.getTime()
        if now - (app.perfT or 0) > 2 then
          app.perfT = now
          local st = lg.getStats()
          local n = math.max(1, app.pn or 1)
          print(string.format("PERF fps=%d dc=%d draw=%.1fms upd=%.1fms lua=%.1fMB", love.timer.getFPS(), st.drawcalls, 1000 * (app.pd or 0) / n, 1000 * (app.pu or 0) / n, collectgarbage("count") / 1024))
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
  if app.opts.pathshot then
    app.ps_t = (app.ps_t or 0) + dt
    local seq = { { 0.3, "menu" }, { 0.8, "shot:menu_p.png" }, { 1.0, "path" }, { 1.8, "shot:path.png" }, { 2.4, "ach" }, { 3.0, "shot:ach.png" }, { 3.2, "upg" }, { 3.8, "shot:upg.png" }, { 4.0, "setup1" }, { 4.6, "shot:setup1.png" }, { 4.8, "setup2" }, { 5.4, "shot:setup2.png" }, { 5.6, "menu" }, { 6.0, "shot:menu_c.png" }, { 6.2, "credits" }, { 6.6, "shot:credits.png" }, { 6.9, "quit" } }
    for i, e in ipairs(seq) do
      if app.ps_t > e[1] and not app["ps" .. i] then
        app["ps" .. i] = true
        if e[2] == "quit" then love.event.quit()
        elseif e[2]:sub(1, 5) == "shot:" then lg.captureScreenshot(e[2]:sub(6))
        elseif e[2]:sub(1, 5) == "setup" then app.scene = "setup"; app.setupStep = tonumber(e[2]:sub(6)); app.dirty = true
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
  lg.printf("Уровень " .. s.level.idx .. " из " .. G.LEVELS .. "\nУбито врагов: " .. s.stats.kills .. "\nПредметов: " .. #s.items .. "\nСчёт: " .. G.score(s), 50, 400, A.W - 100, "center")
  local bx, by, bw, bh = A.W / 2 - 120, 530, 240, 60
  MU.cta(bx, by, bw, bh, "Ещё раз", nil, A.fonts.px14)
  app.againRect = { bx, by, bw, bh }
end

local function drawPerf()
  local st = lg.getStats()
  lg.setFont(A.fonts.ui14)
  lg.setColor(0, 0, 0, 0.7)
  lg.rectangle("fill", 6, 64, 240, 86, 6, 6)
  lg.setColor(0.6, 1, 0.6)
  lg.print(string.format("FPS %d   draw calls %d\ntexture mem %.1f MB\nLua mem %.1f MB\nкадров отрисовано %d", love.timer.getFPS(), st.drawcalls, st.texturememory / 1048576, collectgarbage("count") / 1024, app.frames), 14, 70)
end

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
    MU.drawSetup()
  elseif app.scene == "ach" then
    MU.drawAch()
  elseif app.scene == "credits" then
    MU.drawCredits()
  else
    lg.push()
    lg.translate(sx, sy)
    V.drawBoard()
    FX.drawParticles()
    FX.drawFloaters()
    lg.pop()
    V.drawHud()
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
  if app.scene == "menu" or app.scene == "path" or app.scene == "ach" or app.scene == "upg" or app.scene == "setup" or app.scene == "credits" then SND.play("click", 0.7) end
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
    if MU.pressSetup(vx, vy) == "start" then PL.haptic("medium"); startRun() end
    return
  end
  if app.scene == "upg" then
    if MU.pressUpg(vx, vy) then PF.save(app.profile); SND.play("levelup", 0.7); PL.haptic("success") end
    return
  end
  if app.scene == "path" or app.scene == "ach" or app.scene == "credits" then MU.pressBack(vx, vy); return end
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
    if idx and (idx == 0 or G.canAfford(s, s.pending.options[idx])) then act({ type = "choose", idx = idx }) end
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
      if (app.setupStep or 1) > 1 then app.setupStep = app.setupStep - 1 else app.scene = "menu" end
    elseif app.scene == "path" or app.scene == "ach" or app.scene == "upg" or app.scene == "credits" then app.scene = "menu"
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
