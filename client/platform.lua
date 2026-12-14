-- Платформа: веб (love.js в Telegram / браузере) или нативно. Мост в JS — через print("@@...").
local P = {}
local os_ = love.system.getOS()
P.web = os_ == "Web"
P.mobile = os_ == "Android" or os_ == "iOS"

function P.js(cmd) if P.web then print("@@" .. cmd) end end

-- сбросить сохранения на диск браузера (IndexedDB); Telegram не даёт событий закрытия
function P.sync() P.js("sync") end

-- вибрация: light, medium, heavy, select, success, warning, error
local DUR = { light = 0.012, select = 0.008, medium = 0.025, heavy = 0.045, success = 0.035, warning = 0.03, error = 0.07 }
local last = {}
P.vibro = true
function P.haptic(kind)
  if not P.vibro then return end
  local now = love.timer.getTime()
  if last[kind] and now - last[kind] < 0.07 then return end
  last[kind] = now
  if P.web then P.js("haptic:" .. kind)
  elseif P.mobile then love.system.vibrate(DUR[kind] or 0.02) end
end

-- поделиться: в Telegram — окно выбора чата, в браузере — системное «Поделиться» или буфер обмена,
-- нативно — буфер обмена. Возвращает true, если текст скопирован (показать «Скопировано»).
function P.share(text)
  if P.web then
    P.js("share:" .. text:gsub("\n", "\\n"))
    return false
  end
  love.system.setClipboardText(text)
  return true
end

return P
