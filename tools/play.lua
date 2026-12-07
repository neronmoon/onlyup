-- Текстовый режим для плейтеста (в т.ч. агентом): состояние хранится в файле между вызовами.
-- luajit tools/play.lua new [seed] [hero] [power] | show | L | U | R | 1 | 2 | 3 | p | c N | log
package.path = "./?.lua;" .. package.path
local G = require("core.game")
local S = require("core.serialize")

local SAVE = ".play/state.lua"
local LOG = ".play/log.txt"
os.execute("mkdir -p .play")

local function readf(p) local f = io.open(p, "r"); if not f then return nil end local d = f:read("*a"); f:close(); return d end
local function writef(p, d) local f = assert(io.open(p, "w")); f:write(d); f:close() end
local function appendf(p, d) local f = assert(io.open(p, "a")); f:write(d); f:close() end

local statusRu = { poison = "Яд", stealth = "Скрытн", blind = "Слеп", powerless = "Бессил", guard = "Защ" }
local zoneSym = { front = "↓", fan = "⇊", lunge = "↡", passive = "·" }
local kindRu = { potion = "Зелье", mana = "Мана", shield = "Щит", gold = "Золото", heart = "Сердце", toxin = "Яд-лужа",
  blade = "Клинок", chest = "Сундук", merchant = "Торговец", trophy_chest = "Сунд.трофеев", curse_chest = "Прокл.сундук", path = "·" }

local function cardStr(s, card, visible)
  if not visible then
    if card.kind == "enemy" then return "(враг?)" end
    if card.kind == "path" then return "·" end
    return "(" .. (kindRu[card.kind] or card.kind) .. "?)"
  end
  local blind = s.hero.st.blind > 0
  if card.kind == "enemy" then
    local d = G.Enemies.list[card.id]
    local st = card.status and ("+" .. statusRu[card.status]) or ""
    return d.name .. " " .. (blind and "?" or card.v) .. zoneSym[card.zone] .. st
  elseif card.kind == "boss" then return "БОСС " .. card.name .. " " .. card.v
  elseif card.kind == "item" then
    local d = G.Items.list[card.id]
    return "Предмет:" .. d.name .. (d.cursed and "(прокл)" or "") .. "[" .. d.rarity:sub(1, 1) .. "]"
  elseif card.v then return kindRu[card.kind] .. " " .. card.v
  else return kindRu[card.kind] or card.kind end
end

local function pad(str, n)
  local len = 0
  for _ in str:gmatch("[%z\1-\127\194-\244][\128-\191]*") do len = len + 1 end
  if len >= n then return str end
  return str .. string.rep(" ", n - len)
end

local function evStr(e)
  local t = e.t
  if t == "hurt" then return "урон " .. e.n .. (e.armor and e.armor > 0 and (" (+" .. e.armor .. " в броню)") or "") .. " [" .. tostring(e.src) .. "]"
  elseif t == "heal" then return "+" .. e.n .. " HP"
  elseif t == "gold" then return "+" .. e.n .. " золота"
  elseif t == "mana" then return "+" .. e.n .. " маны"
  elseif t == "armor" then return "броня " .. e.total
  elseif t == "status" then return statusRu[e.status] .. " +" .. e.n
  elseif t == "item" then return "получен предмет " .. G.Items.list[e.item].name
  elseif t == "proc" then return "сработал " .. G.Items.list[e.item].name
  elseif t == "eattack" then return "враг (" .. e.row .. "," .. e.col .. ") атаковал на " .. e.v
  elseif t == "eblocked" then return "враг (" .. e.row .. "," .. e.col .. ") не атаковал: " .. e.why
  elseif t == "ehit" then return "враг (" .. e.row .. "," .. e.col .. ") -" .. e.n
  elseif t == "edie" then return "враг (" .. e.row .. "," .. e.col .. ") убит"
  elseif t == "ebuff" then return "враг (" .. e.row .. "," .. e.col .. ") +" .. e.n
  elseif t == "level" then
    local d = ""
    for _, b in ipairs(G.Enemies.bosses) do if b.name == e.boss then d = " (" .. b.desc .. ")" end end
    return "=== УРОВЕНЬ " .. e.idx .. ": " .. e.biome .. ", босс " .. e.boss .. d .. " ==="
  elseif t == "spawn" then return "босс призвал врага в (" .. e.row .. "," .. e.col .. ")"
  elseif t == "bossdie" then return "БОСС ПОВЕРЖЕН"
  elseif t == "trophy" then return "+" .. e.n .. " трофеев"
  elseif t == "maxhp" then return "+" .. e.n .. " макс.HP"
  elseif t == "power" then return "умение " .. e.id .. " (-" .. e.cost .. " маны)"
  elseif t == "death" then return "СМЕРТЬ"
  elseif t == "win" then return "ПОБЕДА"
  elseif t == "revive" then return "воскрешение с " .. e.hp .. " HP"
  end
end

local function show(s, ev)
  local out = {}
  local function p(x) out[#out + 1] = x end
  if ev and #ev > 0 then
    local parts = {}
    for _, e in ipairs(ev) do local x = evStr(e); if x then parts[#parts + 1] = x end end
    if #parts > 0 then p("События: " .. table.concat(parts, "; ")) p("") end
  end
  local L = s.level
  p(string.format("Ур.%d/%d %s | ряд %d/%d | босс %s %d | ход %d",
    L.idx, G.LEVELS, G.Enemies.biomes[L.biome].name, math.max(0, L.rowCursor - G.STORED_ROWS), L.rowsTotal - G.STORED_ROWS, L.boss.name, L.boss.v, s.turn))
  local vr = G.visibleRows(s)
  for r = G.STORED_ROWS, 1, -1 do
    local cells = {}
    for c = 1, G.COLS do cells[c] = pad(cardStr(s, s.board[r][c], r <= vr), 30) end
    p(string.format("%d%s %s|%s|%s", r, r > vr and "?" or " ", cells[1], cells[2], cells[3]))
  end
  local hc = s.hero.col
  local heroRow = { pad("", 30), pad("", 30), pad("", 30) }
  heroRow[hc] = pad("[ГЕРОЙ]", 30)
  p("0  " .. table.concat(heroRow, "|"))
  local h = s.hero
  local sts = {}
  for k, v in pairs(h.st) do if v > 0 then sts[#sts + 1] = statusRu[k] .. " " .. v end end
  p(string.format("HP %d/%d  Броня %d  Мана %d/%d  Золото %d  Трофеи %d  %s", h.hp, h.maxHp, h.armor, h.mana, h.maxMana, h.gold, h.trophies, table.concat(sts, ", ")))
  local pw = G.Heroes.powers[h.power]
  p(string.format("Умение: %s (%d маны) — %s%s", pw.name, G.powerCost(s), pw.desc, G.canUsePower(s) and "  [доступно: p]" or ""))
  local its = {}
  for _, it in ipairs(s.items) do
    local d = G.Items.list[it.id]
    its[#its + 1] = d.name .. (it.n > 1 and ("×" .. it.n) or "") .. ": " .. d.desc
  end
  p("Предметы: " .. (#its > 0 and table.concat(its, " | ") or "нет"))
  if s.over then
    p(s.won and "*** ПОБЕДА ***" or "*** СМЕРТЬ ***")
    p("Счёт: " .. G.score(s))
  elseif s.pending then
    p("ВЫБОР (" .. s.pending.kind .. "):")
    for i, o in ipairs(s.pending.options) do
      local txt
      if o.t == "item" then local d = G.Items.list[o.id]; txt = d.name .. (d.cursed and " (прокл)" or "") .. " [" .. d.rarity .. "]: " .. d.desc
      elseif o.t == "bundle" then txt = "взять оба: " .. (o.ids[1] and G.Items.list[o.ids[1]].name or "-") .. " (прокл) + " .. (o.ids[2] and G.Items.list[o.ids[2]].name or "-")
      elseif o.t == "pay_hp" then txt = "заплатить " .. o.v .. " HP"
      elseif o.label == "full" then txt = "полное лечение"
      else txt = o.t .. " " .. (o.v or "") end
      if o.price then txt = txt .. "  — цена " .. o.price .. " " .. o.cur .. (G.canAfford(s, o) and "" or " (не хватает)") end
      p("  c " .. i .. ": " .. txt)
    end
    if s.pending.canSkip then p("  c 0: пропустить") end
  else
    local mv = {}
    for c = math.max(1, hc - 1), math.min(3, hc + 1) do
      local pv = G.preview(s, { type = "move", col = c })
      local lbl = ({ "L", "U", "R" })[c - hc + 2]
      mv[#mv + 1] = string.format("%s(→кол.%d): %s", lbl, c, pv.dead and "СМЕРТЬ" or (string.format("HP %+d, бр %+d", pv.hp, pv.armor)))
    end
    p("Ходы: " .. table.concat(mv, "  "))
  end
  return table.concat(out, "\n")
end

local cmd = arg[1] or "show"
local s
if cmd == "new" then
  s = G.new({ seed = tonumber(arg[2]) or os.time(), hero = arg[3], power = arg[4] })
  writef(SAVE, S.dump(s))
  writef(LOG, "NEW seed=" .. s.seed .. " hero=" .. s.heroId .. " power=" .. s.hero.power .. "\n")
  print(show(s))
  return
end
local data = readf(SAVE)
if not data then print("нет игры: luajit tools/play.lua new [seed] [hero]") return end
s = S.load(data)
if cmd == "show" then print(show(s)) return end
if cmd == "log" then print(readf(LOG)) return end
local a
local hc = s.hero.col
if cmd == "L" then a = { type = "move", col = hc - 1 }
elseif cmd == "U" then a = { type = "move", col = hc }
elseif cmd == "R" then a = { type = "move", col = hc + 1 }
elseif cmd == "1" or cmd == "2" or cmd == "3" then a = { type = "move", col = tonumber(cmd) }
elseif cmd == "p" then a = { type = "power" }
elseif cmd == "c" then a = { type = "choose", idx = tonumber(arg[2]) or 0 } end
if not a then print("неизвестная команда") return end
local ok, ev = pcall(G.act, s, a)
if not ok then print("ОШИБКА: " .. tostring(ev)) print(show(s)) return end
writef(SAVE, S.dump(s))
appendf(LOG, cmd .. (arg[2] and (" " .. arg[2]) or "") .. "\n")
print(show(s, ev))
