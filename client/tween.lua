-- Минимальные твины без аллокаций в кадре (только при старте твина).
local T = { list = {}, n = 0 }

local E = {}
E.linear = function(t) return t end
E.inQuad = function(t) return t * t end
E.outQuad = function(t) return 1 - (1 - t) * (1 - t) end
E.inOutQuad = function(t) if t < 0.5 then return 2 * t * t end return 1 - (-2 * t + 2) ^ 2 / 2 end
E.outCubic = function(t) return 1 - (1 - t) ^ 3 end
E.inCubic = function(t) return t * t * t end
E.outBack = function(t) local c1 = 1.70158; local c3 = c1 + 1; return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2 end
E.inBack = function(t) local c1 = 1.70158; local c3 = c1 + 1; return c3 * t * t * t - c1 * t * t end
E.outElastic = function(t)
  if t == 0 or t == 1 then return t end
  return 2 ^ (-10 * t) * math.sin((t * 10 - 0.75) * (2 * math.pi) / 3) + 1
end
E.outSine = function(t) return math.sin(t * math.pi / 2) end
T.ease = E

-- props: {x=..., y=...}; delay в секундах
function T.to(obj, dur, props, ease, delay, onDone)
  local tw = { obj = obj, dur = math.max(dur, 1e-4), props = props, ease = E[ease or "outQuad"] or E.outQuad,
               delay = delay or 0, t = 0, from = nil, onDone = onDone }
  T.n = T.n + 1
  T.list[T.n] = tw
  return tw
end

function T.cancel(obj)
  for i = T.n, 1, -1 do
    if T.list[i].obj == obj then
      T.list[i] = T.list[T.n]; T.list[T.n] = nil; T.n = T.n - 1
    end
  end
end

function T.update(dt)
  local i = 1
  while i <= T.n do
    local tw = T.list[i]
    local done = false
    if tw.delay > 0 then
      tw.delay = tw.delay - dt
    else
      if not tw.from then
        tw.from = {}
        for k in pairs(tw.props) do tw.from[k] = tw.obj[k] or 0 end
        -- новый твин перехватывает свойства у уже идущих твинов того же объекта
        for j = 1, T.n do
          local o = T.list[j]
          if o ~= tw and o.obj == tw.obj and o.from then
            for k in pairs(tw.props) do o.props[k] = nil end
          end
        end
      end
      tw.t = tw.t + dt
      local p = math.min(1, tw.t / tw.dur)
      local e = tw.ease(p)
      for k, v in pairs(tw.props) do
        tw.obj[k] = tw.from[k] + (v - tw.from[k]) * e
      end
      done = p >= 1
    end
    if done then
      T.list[i] = T.list[T.n]; T.list[T.n] = nil; T.n = T.n - 1
      if tw.onDone then tw.onDone(tw.obj) end
    else
      i = i + 1
    end
  end
end

function T.active() return T.n > 0 end

return T
