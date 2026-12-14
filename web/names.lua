-- Имена героев и предметов для страниц справочника/аналитики: luajit web/names.lua > web/dist/names.js
package.path = "./?.lua;" .. package.path
local Items = require("core.data.items")
local Heroes = require("core.data.heroes")
local function esc(s) return '"' .. tostring(s):gsub('[%c"\\]', " ") .. '"' end
local out = {}
for id, d in pairs(Items.list) do out[#out + 1] = esc(id) .. ":" .. esc(d.name) end
local hs = {}
for id, d in pairs(Heroes.list) do hs[#hs + 1] = esc(id) .. ":" .. esc(d.name) end
print("window.NAMES={items:{" .. table.concat(out, ",") .. "},heroes:{" .. table.concat(hs, ",") .. "}};")
