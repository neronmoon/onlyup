local M = {}

-- Глубокая копия с сохранением общих ссылок (босс занимает 3 клетки одной таблицей).
function M.deepcopy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local c = {}
  seen[v] = c
  for k, x in pairs(v) do c[M.deepcopy(k, seen)] = M.deepcopy(x, seen) end
  return c
end

function M.clamp(x, a, b)
  if x < a then return a elseif x > b then return b end
  return x
end

return M
