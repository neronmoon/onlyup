-- Детерминированный ГПСЧ (Park–Miller). Состояние — обычная таблица, клонируется и сериализуется.
local M = {}

function M.new(seed)
  seed = math.floor(seed or 1) % 2147483646
  if seed <= 0 then seed = seed + 2147483646 end
  return { s = seed }
end

function M.next(r)
  r.s = (r.s * 16807) % 2147483647
  return r.s
end

-- [0, 1)
function M.float(r)
  return (M.next(r) - 1) / 2147483646
end

-- целое в [a, b]
function M.int(r, a, b)
  return a + math.floor(M.float(r) * (b - a + 1))
end

function M.chance(r, p)
  return M.float(r) < p
end

function M.pick(r, t)
  return t[M.int(r, 1, #t)]
end

-- list: { {key, weight}, ... }
function M.weighted(r, list)
  local total = 0
  for i = 1, #list do total = total + list[i][2] end
  if total <= 0 then return nil end
  local x = M.float(r) * total
  for i = 1, #list do
    x = x - list[i][2]
    if x < 0 then return list[i][1] end
  end
  return list[#list][1]
end

function M.shuffle(r, t)
  for i = #t, 2, -1 do
    local j = M.int(r, 1, i)
    t[i], t[j] = t[j], t[i]
  end
  return t
end

return M
