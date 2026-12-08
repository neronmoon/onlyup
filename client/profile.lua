-- Профиль и сохранение забега на диске (love.filesystem, каталог сохранений LÖVE).
local Ser = require("core.serialize")
local M = require("core.meta")
local PL = require("client.platform")

local P = {}
local PROFILE, RUN = "profile.lua", "run.lua"

local function dumpTable(t)
  local out = {}
  local function ser(v)
    local ty = type(v)
    if ty == "number" or ty == "boolean" then out[#out + 1] = tostring(v)
    elseif ty == "string" then out[#out + 1] = string.format("%q", v)
    elseif ty == "table" then
      out[#out + 1] = "{"
      for k, x in pairs(v) do
        if type(x) ~= "function" then
          if type(k) == "string" and k:match("^[%a_][%w_]*$") then out[#out + 1] = k .. "=" else
            out[#out + 1] = "["; ser(k); out[#out + 1] = "]=" end
          ser(x); out[#out + 1] = ","
        end
      end
      out[#out + 1] = "}"
    else out[#out + 1] = "nil" end
  end
  ser(t)
  return "return " .. table.concat(out)
end

function P.today() return os.date("%Y-%m-%d") end

function P.load()
  local p = M.newProfile()
  if love.filesystem.getInfo(PROFILE) then
    local ok, data = pcall(function() return assert((loadstring or load)(love.filesystem.read(PROFILE)))() end)
    if ok and type(data) == "table" then
      for k, v in pairs(data) do p[k] = v end
    else
      print("profile load failed: " .. tostring(data))
    end
  end
  M.ensureDaily(p, P.today())
  return p
end

function P.save(p)
  if P.readonly then return end
  love.filesystem.write(PROFILE, dumpTable(p))
  PL.sync()
end

function P.saveRun(s, extra)
  if P.readonly then return end
  local ok, str = pcall(Ser.dump, s)
  if ok then love.filesystem.write(RUN, str) else print("run save failed: " .. tostring(str)) end
  if extra then love.filesystem.write("run_meta.lua", dumpTable(extra)) end
  PL.sync()
end

function P.hasRun() return love.filesystem.getInfo(RUN) ~= nil end

function P.loadRun()
  if not P.hasRun() then return nil end
  local ok, s = pcall(Ser.load, love.filesystem.read(RUN))
  if not ok then print("run load failed: " .. tostring(s)); P.clearRun(); return nil end
  local extra = {}
  if love.filesystem.getInfo("run_meta.lua") then
    local ok2, e = pcall(function() return assert((loadstring or load)(love.filesystem.read("run_meta.lua")))() end)
    if ok2 and type(e) == "table" then extra = e end
  end
  return s, extra
end

function P.clearRun()
  love.filesystem.remove(RUN)
  love.filesystem.remove("run_meta.lua")
  PL.sync()
end

return P
