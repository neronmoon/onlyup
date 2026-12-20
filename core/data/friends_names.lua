-- Свои имена и описания для версии для друзей (edition.friends): подменяют поля базовых данных
-- Подземелья. Сейчас пусто: и в friends, и в store — обычные названия. Механики здесь не меняются — только name/desc.
--   enemies = { <id монстра> = { name = ..., desc = ... } }   (core/data/enemies.lua, E.list)
--   bosses  = { <id босса>   = { name = ..., desc = ... } }   (E.bosses)
--   items   = { <id предмета> = { name = ..., desc = ... } }  (core/data/items.lua, I.list)
--   room    = { <id вещи>    = { name = ..., desc = ... } }   (core/data/room.lua, R.items)
local M = { enemies = {}, bosses = {}, items = {}, room = {} }

M.enemies = {}
M.bosses = {}
M.items = {}
M.room = {}

-- применить подмену к таблице определений (только в версии для друзей)
function M.apply(kind, byId)
  local ok, ed = pcall(require, "edition")
  if not ok or not ed.friends then return end
  for id, o in pairs(M[kind]) do
    local def = byId[id]
    if def then for k, v in pairs(o) do def[k] = v end end
  end
end

return M
