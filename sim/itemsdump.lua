-- Выгрузка предметов и наборов для справочника docs/items.html (TSV, переводы строк как \n)
package.path = "./?.lua;" .. package.path
local Items = require("core.data.items")
local function esc(s) return (tostring(s or ""):gsub("\t", " "):gsub("\n", "\\n")) end
local ids = {}
for id in pairs(Items.list) do ids[#ids + 1] = id end
table.sort(ids)
for _, id in ipairs(ids) do
  local d = Items.list[id]
  print(table.concat({ "I", id, esc(d.name), d.cursed and "cursed" or d.rarity, d.set or "", d.unique and "1" or "", esc(d.desc) }, "\t"))
end
for sid, set in pairs(Items.sets) do
  for _, b in ipairs(set.bonuses) do print(table.concat({ "S", sid, esc(set.name), b.need, esc(b.desc) }, "\t")) end
end
