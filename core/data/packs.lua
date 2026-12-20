-- Сезонные паки (docs/seasons/README.md): каждый сезон — один файл core/data/seasons/<id>.lua.
-- Здесь только список; данные паков вливаются в enemies, items, seasons, room и ядро при загрузке.
-- CG_PACKS=magic,void — загрузить только эти паки (проверка одного пака, пока другие в работе).
local P = {}
P.ids = { "magic", "void", "dragons" }
-- паки только тех сезонов, что есть в этой версии игры (edition.lua)
local inEd = {}
for _, id in ipairs(require("edition").seasons) do inEd[id] = true end
local only
local env = os and os.getenv and os.getenv("CG_PACKS")
if env and env ~= "" then only = {}; for id in env:gmatch("[^,]+") do only[id] = true end end
P.list = {}
for _, id in ipairs(P.ids) do
  if inEd[id] and (not only or only[id]) then
    local ok, pack = pcall(require, "core.data.seasons." .. id)
    if ok and type(pack) == "table" then
      pack.id = pack.id or id
      P.list[#P.list + 1] = pack
    elseif not ok and not tostring(pack):find("module 'core.data.seasons." .. id .. "' not found", 1, true) then
      error(pack, 0)
    end
  end
end
return P
