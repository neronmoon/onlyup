-- Звук: эффекты синтезируются при запуске (без файлов), музыка — процедурный эмбиент по биомам.
local SND = { vol = { sfx = 0.8, music = 0.45 }, muted = false }
local RATE = 22050
local sin, exp, floor, random, pi = math.sin, math.exp, math.floor, love.math.random, math.pi
local TAU = 2 * pi

---------------------------------------------------------------- синтез
-- слой: wave (sine/square/saw/tri/noise), f0 -> f1 (экспоненциальный сдвиг), vol,
-- a (атака), d (затухание, сек до e^-1), lp (срез фильтра, Гц), notes (арпеджио), step, duty, vib
local function waveAt(w, ph, duty)
  local p = ph % 1
  if w == "sine" then return sin(p * TAU)
  elseif w == "square" then return p < (duty or 0.5) and 0.7 or -0.7
  elseif w == "saw" then return 2 * p - 1
  elseif w == "tri" then return 1 - 4 * math.abs(p - 0.5)
  end
  return 0
end

local function render(spec)
  local dur = spec.dur
  local n = floor(dur * RATE)
  local sd = love.sound.newSoundData(n, RATE, 16, 1)
  local buf = {}
  for i = 0, n - 1 do buf[i] = 0 end
  for _, L in ipairs(spec) do
    local ph, lpv, hold, holdN = 0, 0, 0, 0
    local notes = L.notes or { L.f0 or 440 }
    local step = L.step or dur
    local alpha = L.lp and (1 - exp(-TAU * L.lp / RATE)) or 1
    local delay = floor((L.delay or 0) * RATE)
    for i = delay, n - 1 do
      local t = (i - delay) / RATE
      local ni = math.min(#notes, floor(t / step) + 1)
      local lt = t - (ni - 1) * step           -- время от начала ноты
      if L.notes and ni == #notes then lt = t - (ni - 1) * step end
      local f = notes[ni]
      if L.f1 and not L.notes then f = L.f0 * (L.f1 / L.f0) ^ (t / dur) end
      if L.vib then f = f * (1 + L.vib[2] * sin(TAU * L.vib[1] * t)) end
      ph = ph + f / RATE
      local v
      if L.wave == "noise" then
        -- шум с удержанием: «хруст» при низком f
        holdN = holdN + f / RATE
        if holdN >= 1 or not L.f0 then holdN = holdN % 1; hold = random() * 2 - 1 end
        v = hold
      else
        v = waveAt(L.wave, ph, L.duty)
      end
      local a = L.a or 0.002
      local env = lt < a and (lt / a) or exp(-(lt - a) / (L.d or 0.1))
      v = v * env * (L.vol or 0.5)
      lpv = lpv + alpha * (v - lpv)
      buf[i] = buf[i] + lpv
    end
  end
  local g = spec.gain or 1
  for i = 0, n - 1 do
    local x = buf[i] * g
    -- мягкий лимитер + короткий fade-out против щелчка
    x = x / (1 + math.abs(x))
    if i > n - 200 then x = x * (n - i) / 200 end
    sd:setSample(i, x)
  end
  return sd
end
SND.render = render

local N = { C4 = 261.6, D4 = 293.7, E4 = 329.6, F4 = 349.2, G4 = 392, A4 = 440, B4 = 493.9,
  C5 = 523.3, D5 = 587.3, E5 = 659.3, G5 = 784, A5 = 880, C6 = 1046.5, E6 = 1318.5, G6 = 1568, C7 = 2093 }

local specs = {
  step   = { dur = 0.12, { wave = "noise", f0 = 3000, lp = 1400, d = 0.03, vol = 0.5 }, { wave = "sine", f0 = 140, f1 = 70, d = 0.04, vol = 0.5 } },
  pickup = { dur = 0.2, { wave = "tri", notes = { N.E5, N.A5, N.E6 }, step = 0.045, d = 0.06, vol = 0.45 } },
  hit    = { dur = 0.3, gain = 1.4, { wave = "noise", f0 = 6000, lp = 2600, d = 0.05, vol = 0.9 }, { wave = "square", f0 = 200, f1 = 55, d = 0.07, vol = 0.5, lp = 1800 }, { wave = "sine", f0 = 110, f1 = 40, d = 0.12, vol = 0.9 } },
  bosshit= { dur = 0.6, gain = 1.6, { wave = "noise", f0 = 3000, lp = 1500, d = 0.12, vol = 1 }, { wave = "square", f0 = 140, f1 = 35, d = 0.15, vol = 0.6, lp = 1200 }, { wave = "sine", f0 = 80, f1 = 30, d = 0.25, vol = 1 } },
  hurt   = { dur = 0.3, { wave = "saw", f0 = 260, f1 = 110, d = 0.1, vol = 0.5, lp = 1400 }, { wave = "noise", f0 = 1500, lp = 1000, d = 0.05, vol = 0.4 } },
  shatter= { dur = 0.35, { wave = "noise", f0 = 4000, lp = 7000, d = 0.1, vol = 0.6 }, { wave = "tri", f0 = 900, f1 = 250, d = 0.06, vol = 0.35 }, { wave = "noise", f0 = 900, lp = 2500, d = 0.15, vol = 0.3, delay = 0.03 } },
  coin   = { dur = 0.25, { wave = "square", duty = 0.25, notes = { N.E6, 1760 }, step = 0.055, d = 0.08, vol = 0.3, lp = 6000 } },
  heal   = { dur = 0.45, { wave = "sine", notes = { N.C5, N.E5, N.G5 }, step = 0.06, d = 0.18, vol = 0.45 }, { wave = "tri", notes = { N.C4, N.E4, N.G4 }, step = 0.06, d = 0.2, vol = 0.2 } },
  mana   = { dur = 0.45, { wave = "sine", notes = { N.G5, N.C6, N.E6 }, step = 0.05, d = 0.15, vol = 0.4, vib = { 7, 0.01 } }, { wave = "tri", notes = { N.G4, N.C5, N.E5 }, step = 0.05, d = 0.2, vol = 0.2 } },
  armor  = { dur = 0.35, { wave = "square", f0 = 420, f1 = 380, d = 0.05, vol = 0.35, lp = 3000 }, { wave = "noise", f0 = 9000, lp = 9000, d = 0.02, vol = 0.4 }, { wave = "tri", f0 = 1250, d = 0.12, vol = 0.25 } },
  poison = { dur = 0.35, { wave = "sine", notes = { 320, 240, 360 }, step = 0.07, d = 0.05, vol = 0.45, vib = { 30, 0.08 } } },
  proc   = { dur = 0.12, { wave = "sine", f0 = 1400, d = 0.035, vol = 0.25 }, { wave = "sine", f0 = 2100, d = 0.025, vol = 0.12 } },
  eswing = { dur = 0.2, { wave = "noise", f0 = 4000, lp = 1600, a = 0.04, d = 0.05, vol = 0.45 } },
  bossdie= { dur = 1.2, gain = 1.5, { wave = "noise", f0 = 2000, lp = 900, d = 0.4, vol = 1 }, { wave = "sine", f0 = 70, f1 = 28, d = 0.5, vol = 1 }, { wave = "square", f0 = 130, f1 = 40, d = 0.3, vol = 0.4, lp = 900 } },
  power  = { dur = 0.6, { wave = "saw", f0 = 180, f1 = 900, a = 0.05, d = 0.2, vol = 0.35, lp = 2200 }, { wave = "sine", notes = { N.C6, N.E6, N.G6 }, step = 0.07, d = 0.15, vol = 0.25, delay = 0.12 } },
  chest  = { dur = 0.6, { wave = "noise", f0 = 300, lp = 700, a = 0.05, d = 0.12, vol = 0.4 }, { wave = "tri", notes = { 196, 262, 330, 392 }, step = 0.07, d = 0.2, vol = 0.45, delay = 0.08 } },
  levelup= { dur = 0.9, { wave = "square", duty = 0.5, notes = { N.C5, N.E5, N.G5, N.C6 }, step = 0.09, d = 0.3, vol = 0.3, lp = 4000 }, { wave = "tri", notes = { N.C4, N.E4, N.G4, N.C5 }, step = 0.09, d = 0.35, vol = 0.35 } },
  chime  = { dur = 0.9, { wave = "sine", notes = { N.C6, N.E6, N.G6, N.C7 }, step = 0.07, d = 0.35, vol = 0.35 }, { wave = "tri", notes = { N.C5, N.E5, N.G5, N.C6 }, step = 0.07, d = 0.3, vol = 0.15 } },
  death  = { dur = 1.6, { wave = "saw", notes = { 220, 207.7, 196, 146.8 }, step = 0.28, d = 0.45, vol = 0.45, lp = 1100 }, { wave = "sine", notes = { 110, 103.8, 98, 73.4 }, step = 0.28, d = 0.5, vol = 0.5 } },
  win    = { dur = 1.8, { wave = "square", notes = { N.G4, N.C5, N.E5, N.G5, N.E5, N.G5, N.C6 }, step = 0.12, d = 0.3, vol = 0.3, lp = 4000 }, { wave = "tri", notes = { N.C4, N.E4, N.G4, N.C5, N.G4, N.C5, N.E5 }, step = 0.12, d = 0.4, vol = 0.35 } },
  click  = { dur = 0.06, { wave = "square", f0 = 900, d = 0.015, vol = 0.25, lp = 4000 } },
  tick   = { dur = 0.05, { wave = "sine", f0 = 1600, d = 0.015, vol = 0.18 } },
  deny   = { dur = 0.15, { wave = "square", f0 = 160, f1 = 120, d = 0.06, vol = 0.3, lp = 1200 } },
  spawn  = { dur = 0.4, { wave = "noise", f0 = 800, lp = 600, a = 0.05, d = 0.12, vol = 0.5 }, { wave = "sine", f0 = 90, f1 = 220, d = 0.15, vol = 0.4 } },
  whoosh = { dur = 0.45, { wave = "noise", f0 = 5000, lp = 900, a = 0.15, d = 0.12, vol = 0.45 } },
  blocked= { dur = 0.2, { wave = "tri", f0 = 700, f1 = 900, d = 0.05, vol = 0.3 } },
  buff   = { dur = 0.3, { wave = "saw", f0 = 120, f1 = 180, d = 0.1, vol = 0.35, lp = 900 } },
}

local sources = {}

function SND.init(settings)
  if settings then
    SND.vol.sfx = settings.sfx or SND.vol.sfx
    SND.vol.music = settings.music or SND.vol.music
    SND.muted = settings.muted or false
  end
  for name, spec in pairs(specs) do
    sources[name] = { base = love.audio.newSource(render(spec), "static"), pool = {}, last = 0 }
  end
end

-- p: { pitch, vol, var (разброс высоты) }
function SND.play(name, vol, pitch, var)
  if SND.muted then return end
  local s = sources[name]
  if not s then return end
  local now = love.timer.getTime()
  if now - s.last < 0.025 then return end -- не складывать одинаковые звуки в один кадр
  s.last = now
  local src
  for _, x in ipairs(s.pool) do if not x:isPlaying() then src = x break end end
  if not src then
    if #s.pool >= 6 then src = s.pool[1] src:stop() else src = s.base:clone(); s.pool[#s.pool + 1] = src end
  end
  local v = var == nil and 0.06 or var
  src:setPitch((pitch or 1) * (1 + (random() * 2 - 1) * v))
  src:setVolume((vol or 1) * SND.vol.sfx)
  src:play()
end

---------------------------------------------------------------- музыка
local MG = require("client.musicgen")
local cache, ready = {}, {}
local thread

function SND.renderNamed(name) return render(specs[name]) end
function SND.renderMood(k) return MG.render(MG.MOODS[k] or MG.MOODS.menu) end

local current, currentKey, fading, wantKey

local function switch(key)
  currentKey = key
  local nxt = cache[key]
  if current and current ~= nxt then fading = { src = current, v = current:getVolume() } end
  current = nxt
  current:setVolume(0)
  if not current:isPlaying() then current:play() end
end

-- музыка готовится в фоне; если трек ещё не готов — переключимся, когда будет
-- фоновая музыка отключена (пользователю не понравилась процедурная); включить: SND.musicOn = true
SND.musicOn = false

function SND.music(key)
  if not SND.musicOn then return end
  key = key or "menu"
  wantKey = key
  if currentKey == key then return end
  if cache[key] then switch(key)
  elseif not thread then
    -- синхронно (бенчмарк/без потоков)
    cache[key] = love.audio.newSource(SND.renderMood(key), "static"); cache[key]:setLooping(true)
    switch(key)
  end
end

function SND.startMusicThread()
  if thread or not SND.musicOn then return end
  thread = love.thread.newThread("client/music_thread.lua")
  thread:start()
end

function SND.update(dt)
  if thread then
    local msg = love.thread.getChannel("music_out"):pop()
    while msg do
      local src = love.audio.newSource(msg.data, "static")
      src:setLooping(true)
      cache[msg.key] = src
      if wantKey == msg.key and currentKey ~= msg.key then switch(msg.key) end
      msg = love.thread.getChannel("music_out"):pop()
    end
    local err = thread:getError()
    if err then print("music thread: " .. err); thread = nil end
  end
  if current then
    local v = current:getVolume()
    local want = SND.muted and 0 or SND.vol.music
    if math.abs(v - want) > 0.001 then current:setVolume(v + (want - v) * math.min(1, dt * 1.5)) end
  end
  if fading then
    fading.v = fading.v - dt * 0.6
    if fading.v <= 0 then fading.src:stop(); fading = nil else fading.src:setVolume(fading.v) end
  end
end

function SND.toggle()
  SND.muted = not SND.muted
  return SND.muted
end

return SND
