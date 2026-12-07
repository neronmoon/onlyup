-- Сериализация состояния в Lua-литерал (сохранения, текстовый режим).
local S = {}

local function ser(v, out, seen, refs)
  local t = type(v)
  if t == "number" or t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "string" then out[#out + 1] = string.format("%q", v)
  elseif t == "table" then
    if seen[v] then error("shared table refs must be pre-handled") end
    seen[v] = true
    out[#out + 1] = "{"
    for k, x in pairs(v) do
      if type(k) == "string" and k:match("^[%a_][%w_]*$") then out[#out + 1] = k .. "=" else
        out[#out + 1] = "["; ser(k, out, {}, refs); out[#out + 1] = "]=" end
      ser(x, out, seen, refs)
      out[#out + 1] = ","
    end
    out[#out + 1] = "}"
    seen[v] = nil
  else out[#out + 1] = "nil" end
end

function S.dump(s)
  local copy = {}
  for k, v in pairs(s) do if k ~= "_ev" then copy[k] = v end end
  -- босс занимает 3 клетки одной таблицей: сохраняем как флаг
  local board = {}
  for r = 1, #s.board do
    board[r] = {}
    local row = s.board[r]
    board[r].narrow = row.narrow
    local shared = row[1] == row[2] and row[2] == row[3]
    for c = 1, #row do board[r][c] = (shared and c > 1) and { __same = 1 } or row[c] end
  end
  copy.board = board
  local out = {}
  ser(copy, out, {}, {})
  return "return " .. table.concat(out)
end

function S.load(str)
  local f = assert((loadstring or load)(str))
  local s = f()
  for r = 1, #s.board do
    for c = 2, #s.board[r] do
      if s.board[r][c].__same then s.board[r][c] = s.board[r][1] end
    end
  end
  return s
end

return S
