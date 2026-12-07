-- Генератор эмбиента (работает и в фоновом потоке: только love.sound и love.math).
local RATE = 22050
local sin, exp, floor = math.sin, math.exp, math.floor
local TAU = 2 * math.pi
local MG = {}
-- Тёмный эмбиент: дрон (корень + квинта, плавающий фильтр) и редкие «колокольные» ноты
-- минорного лада с эхом. Цикл бесшовный: частоты кратны длине цикла, эхо циклическое.
MG.MOODS = {
  menu = { root = 55, scale = { 0, 3, 7, 10, 12, 15 }, density = 0.35, seed = 1, bright = 0.6 },
  { root = 55, scale = { 0, 3, 5, 7, 10, 12 }, density = 0.45, seed = 11, bright = 0.7 },       -- Склепы: A минор
  { root = 49, scale = { 0, 2, 3, 7, 8, 12 }, density = 0.55, seed = 22, bright = 0.9 },        -- Пещеры: G, фригийский оттенок
  { root = 46.25, scale = { 0, 3, 6, 7, 10, 12 }, density = 0.6, seed = 33, bright = 0.5 },     -- Кузни: F#, тритон
  { root = 41.2, scale = { 0, 1, 5, 6, 10, 12 }, density = 0.4, seed = 44, bright = 0.4 },      -- Бездна: E, локрийский
}
local MLEN = 24 -- секунд в цикле

local function renderMusic(m)
  local n = MLEN * RATE
  local X = floor(0.5 * RATE) -- хвост для бесшовной склейки
  local out = {}
  local rng = love.math.newRandomGenerator(m.seed)
  local function q(f) return math.floor(f * MLEN + 0.5) / MLEN end -- целое число периодов в цикле
  local f1, f2, f3 = q(m.root), q(m.root * 1.5), q(m.root * 2.003)
  local ph1, ph2, ph3, lp = 0, 0, 0, 0
  for i = 0, n + X - 1 do
    local t = i / RATE
    ph1 = ph1 + f1 / RATE; ph2 = ph2 + f2 / RATE; ph3 = ph3 + f3 / RATE
    local saw = (2 * (ph1 % 1) - 1) * 0.5 + (2 * (ph2 % 1) - 1) * 0.3 + (2 * (ph3 % 1) - 1) * 0.25
    -- фильтр «дышит» 2 раза за цикл
    local cut = 180 + 260 * m.bright * (0.5 + 0.5 * sin(TAU * 2 * t / MLEN))
    lp = lp + (1 - exp(-TAU * cut / RATE)) * (saw - lp)
    local amp = 0.55 + 0.15 * sin(TAU * 3 * t / MLEN)
    out[i] = lp * amp * 0.5
  end
  -- склейка: начало плавно переходит из продолжения конца
  for i = 0, X - 1 do
    local k = i / X
    out[i] = out[i] * k + out[n + i] * (1 - k)
    out[n + i] = nil
  end
  -- колокольные ноты
  local beat = 0.75
  for b = 0, MLEN / beat - 1 do
    if rng:random() < m.density then
      local deg = m.scale[rng:random(1, #m.scale)]
      local f = m.root * 4 * 2 ^ (deg / 12)
      local start = floor(b * beat * RATE)
      local len = floor(2.2 * RATE)
      local vol = 0.12 + rng:random() * 0.1
      for k = 0, len - 1 do
        local idx = (start + k) % n
        local tt = k / RATE
        local env = math.min(1, tt / 0.01) * exp(-tt / 0.6)
        local v = (sin(TAU * f * tt) + 0.35 * sin(TAU * f * 2.01 * tt) + 0.15 * sin(TAU * f * 3.98 * tt)) * env * vol
        out[idx] = out[idx] + v
      end
    end
  end
  -- циклическое эхо (2 прохода, чтобы хвост с конца перешёл в начало)
  local dl = floor(0.37 * RATE)
  local x0 = {}
  for i = 0, n - 1 do x0[i] = out[i] end
  for pass = 1, 2 do
    for i = 0, n - 1 do out[i] = x0[i] + 0.35 * out[(i - dl) % n] end
  end
  local sd = love.sound.newSoundData(n, RATE, 16, 1)
  for i = 0, n - 1 do
    local x = out[i]
    sd:setSample(i, x / (1 + math.abs(x)))
  end
  return sd
end


MG.render = renderMusic
return MG
