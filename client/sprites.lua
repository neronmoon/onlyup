-- Спрайты: атлас 0x72 DungeonTileset II (CC0) + несколько своих пиксельных иконок.
-- S.draw(name, x, y, o) рисует спрайт так, что (x, y) — середина «ног» (низ bbox).
local S = {}
local lg = love.graphics

local defs = {}      -- name -> { img, quads = {...}, fw, fh, bx, by, bw, bh }
S.defs = defs

-- игровые сущности -> спрайты пака
S.enemy = {
  rat = "tiny_zombie", skeleton = "skelet", slime = "swampy", bat = "doc", goblin = "goblin",
  spider = "slug", cultist = "necromancer", spearman = "masked_orc", totem = "orc_shaman",
  golem = "orc_warrior", imp = "chort", witch = "muddy", wraith = "ice_zombie",
  zombie = "zombie", shroom = "pumpkin_dude", faceless = "wogol",
  thief = "dwarf_m", lizard = "lizard_m", slugling = "tiny_slug", fiend = "imp", dark_elf = "elf_m", fallen = "angel",
  -- Новогодний сезон: althaj «Winter RPG enemies», Admurin «Monster Pack 85», Colorsqueaks «Pixel Snowman»; *_s — 0x72, перекрашенные в зимнюю палитру (web/… atlas.py)
  ny_snowkid = "ny_snowkid", ny_elf = "ny_elf", ny_mimic = "ny_present", ny_popsicle = "ny_popsicle",
  ny_ginger = "ny_ginger", ny_slime = "ny_slime", ny_krampling = "ny_krampling", ny_snowball = "ny_snowball",
  ny_ice_zombie = "ny_ice_zombie_s", ny_frost_rat = "ny_frost_rat_s", ny_ice_skel = "ny_ice_skel_s", ny_frost_imp = "ny_frost_imp_s",
  ny_shaman = "ny_shaman_s", ny_soldier = "ny_soldier_s", ny_bear = "ny_bear_s", ny_golem = "ny_golem_s",
  -- зеркальные (отражают урон умений): спрайты пака, перекрашенные в стекло/серебро
  crystal_slime = { "swampy", { 0.6, 0.9, 1 } }, mirror_golem = { "orc_warrior", { 0.78, 0.88, 1 } },
  mirror_shade = { "wogol", { 0.75, 0.9, 1 } }, ny_crystal = { "ny_snowball", { 0.7, 0.9, 1 } },
}
-- следы врагов (G.TRACES); sk_* — иконки пака pbarry «Skill Icons» (assets/icons)
S.trace = { bones = "skull", spores = "sk_0_2", fog = "sk_1_5", trap = "floor_spikes", fire = "sk_2_1", seal = "sk_5_0", rubble = "weapon_spear" }
-- иконки умений и значок «нападает сам»
S.power = { spark = "sk_1_3", whirl = "sk_2_2", stance = "sk_1_6", miasma = "sk_0_1", raise_dead = "sk_3_1", harvest = "sk_3_7", drink_venom = "sk_0_5",
  fireball = "sk_2_5", inferno = "sk_2_4", prayer = "sk_6_4", holy_shield = "sk_5_5", smite = "sk_6_5", shadow_step = "sk_3_5", pickpocket = "sk_4_2",
  execute = "sk_4_6", roar = "sk_6_7", aimed_shot = "sk_4_5", volley = "sk_4_4", cleanse = "sk_6_3", consecrate = "sk_5_7",
  bribe = "sk_6_6", guard_pay = "sk_5_6", blood_bolt = "sk_2_7", hex = "sk_3_4", forge = "sk_7_0", temper = "sk_5_3" }
S.aggro = "sk_4_0"
S.boss = {
  rat_king = { "big_zombie" }, colossus = { "ogre" }, brood = { "ogre", { 0.6, 1, 0.55 } },
  devourer = { "big_demon" }, forgelord = { "big_zombie", { 1, 0.62, 0.4 } },
  abyss_lord = { "big_demon", { 0.72, 0.5, 1 } },
  ny_yeti = { "ny_yeti_s" }, ny_leshy = { "ny_leshy_s" }, ny_frost_troll = { "ny_frost_troll_s" }, ny_ice_giant = { "ny_ice_giant_s" },
  ny_nutcracker = { "ny_nutcracker_s" }, ny_ginger_giant = { "ny_ginger_giant_s" }, ny_blizzard_king = { "ny_blizzard_king_s" },
  ny_ice_lord = { "ny_ice_lord_s" }, ny_krampus = { "ny_krampus_s" },
  -- заглушки до ручного арта (assets/hand/src/h_<id>)
  lich = { "big_demon", { 0.55, 0.8, 1 } },
  ny_wolf = { "ny_yeti_s", { 0.62, 0.62, 0.7 } }, ny_baba_yaga = { "ny_leshy_s", { 0.95, 0.72, 0.6 } },
  ny_vodyanoy = { "ny_frost_troll_s", { 0.5, 0.85, 0.7 } }, ny_kikimora = { "ny_leshy_s", { 0.6, 0.95, 0.55 } },
  ny_ice_spider = { "ny_ice_giant_s", { 0.7, 0.9, 1 } }, ny_ice_worm = { "ny_frost_troll_s", { 0.8, 0.9, 1 } },
  ny_snow_queen = { "ny_ice_lord_s", { 0.85, 0.9, 1 } }, ny_ice_wyrm = { "ny_ice_giant_s", { 0.6, 0.8, 1 } },
  ny_mouse_king = { "ny_nutcracker_s", { 0.72, 0.66, 0.6 } }, ny_jack_box = { "ny_ginger_giant_s", { 1, 0.6, 0.6 } },
  ny_yule_cat = { "ny_krampus_s", { 0.6, 0.6, 0.72 } }, ny_perchta = { "ny_blizzard_king_s", { 0.9, 0.8, 1 } },
}
S.hero = { wanderer = "knight_m", poisoner = "lizard_f", necromancer = "wizzard_m", rogue = "elf_f", paladin = "knight_f", pyromancer = "wizzard_f",
  executioner = "hero_exec", archer = "hero_archer", cleric = "hero_bishop", king = "hero_king", warlock = "hero_mage", smith = "hero_smith" }
S.kind = {
  potion = "flask_big_red", mana = "flask_big_blue", toxin = "flask_big_green", gold = "coin",
  heart = "ui_heart_full", blade = "weapon_knight_sword", shield = "px_shield", chest = "chest_full_open",
  trophy_chest = "chest_full_open", curse_chest = "chest_mimic_open", merchant = "dwarf_f", shrine = "portal",
}
S.trace.frost = "ak_snowflake"; S.trace.ice = "sk_1_2"
S.kind.gift = "ak_gift"
-- святилище по сезону
S.shrineBy = { newyear = "ak_tree" }
S.item = {
  apple = "px_apple", rivets = "px_shield", soft_boots = "px_boots", candle = "px_candle",
  whetstone = "weapon_knife", antidote_root = "flask_green", lucky_coin = "coin", thick_skin = "ui_heart_full",
  herbs = "flask_red", venom_tithe = "flask_big_green", anvil = "weapon_big_hammer", dusk_cloak = "px_cloak",
  echo = "weapon_green_magic_staff", chain_lightning = "weapon_red_magic_staff", dragon_liver = "ui_heart_full",
  blood_trophy = "skull", acid_blood = "flask_big_yellow", sin_price = "weapon_red_gem_sword",
  black_candle = "px_black_candle", snake_heart = "px_snake_heart", living_armor = "px_gold_shield",
  endless_circle = "px_ring", meteor = "bomb", second_wind = "angel", pact = "weapon_lavish_sword",
  rusty_chain = "weapon_rusty_sword", fog_eye = "px_eye", whisper = "skull", hive = "tiny_slug",
  holey_pocket = "px_bag", bone_ward = "skull",
}

-- сезонные паки: client/seasons/<id>.lua — какие спрайты у монстров, боссов, следов, своих карт и святилища
for _, pack in ipairs(require("core.data.packs").list) do
  local ok, cp = pcall(require, "client.seasons." .. pack.id)
  if ok and type(cp) == "table" then
    for k, v in pairs(cp.enemy or {}) do S.enemy[k] = v end
    for k, v in pairs(cp.boss or {}) do S.boss[k] = type(v) == "table" and v or { v } end
    for k, v in pairs(cp.trace or {}) do S.trace[k] = v end
    for k, v in pairs(cp.kind or {}) do S.kind[k] = v end
    for k, v in pairs(cp.item or {}) do S.item[k] = v end
    if cp.shrine then S.shrineBy[pack.id] = cp.shrine end
  elseif not ok and not tostring(cp):find("not found", 1, true) then
    error(cp, 0)
  end
end

-- свои иконки: строки пикселей + палитра
local K = { 0.07, 0.05, 0.09 }
local art = {
  px_shield = { pal = { k = K, w = { 0.9, 0.92, 1 }, s = { 0.62, 0.66, 0.75 }, d = { 0.36, 0.39, 0.5 }, y = { 0.95, 0.75, 0.25 } }, rows = {
    "kkkkkkkkkkkk", "kwwsssssssdk", "kwsssyysssdk", "kwssyyyyssdk", "kwsssyysssdk", "kwsssyysssdk",
    "kwssssssssdk", ".kwssssssdk.", "..kwssssdk..", "...kwssdk...", "....kssk....", ".....kk....." } },
  px_gem = { pal = { k = K, w = { 1, 1, 1 }, g = { 0.78, 0.78, 0.78 }, d = { 0.45, 0.45, 0.45 } }, rows = {
    "...kkkkkk...", "..kwwggggk..", ".kwwggggggk.", "kkkkkkkkkkkk", "kwgggggggddk", ".kwggggggdk.",
    "..kwgggddk..", "...kwggdk...", "....kgdk....", ".....kk....." } },
  px_apple = { pal = { k = K, b = { 0.45, 0.3, 0.15 }, l = { 0.4, 0.75, 0.3 }, r = { 0.8, 0.18, 0.2 }, w = { 1, 0.7, 0.65 }, d = { 0.5, 0.08, 0.12 } }, rows = {
    ".....kk.....", "....kbk.ll..", "..kkkbkkll..", ".krrrrrrrrk.", "krwwrrrrrrdk", "krwrrrrrrrdk",
    "krrrrrrrrrdk", "krrrrrrrrrdk", ".krrrrrrrdk.", ".krrrrrrddk.", "..kkrrrdkk..", "....kkkk...." } },
  px_candle = { pal = { k = K, o = { 1, 0.55, 0.15 }, y = { 1, 0.95, 0.5 }, w = { 0.95, 0.92, 0.82 }, c = { 0.72, 0.68, 0.6 }, b = { 0.78, 0.6, 0.25 } }, rows = {
    "...o....", "..oyo...", "..oyo...", "...o....", "...k....", "..kwwk..", "..kwck..", "..kwck..",
    "..kwck..", "..kwck..", ".kbbbbk.", "kbbbbbbk", ".kkkkkk." } },
  px_black_candle = { pal = { k = K, o = { 0.7, 0.3, 1 }, y = { 0.9, 0.7, 1 }, w = { 0.3, 0.25, 0.35 }, c = { 0.17, 0.12, 0.2 }, b = { 0.4, 0.35, 0.3 } }, from = "px_candle" },
  px_boots = { pal = { k = K, b = { 0.55, 0.35, 0.2 }, w = { 0.72, 0.5, 0.3 }, d = { 0.28, 0.18, 0.1 } }, rows = {
    "..kkkk......", "..kwbk......", "..kwbk......", "..kwbk......", "..kwbk......", "..kwbbkk....",
    "..kwbbbbkk..", "..kwbbbbbbk.", "..kdddddddk.", "..kkkkkkkkk." } },
  px_cloak = { pal = { k = K, p = { 0.32, 0.24, 0.48 }, d = { 0.18, 0.12, 0.28 }, y = { 1, 0.85, 0.3 } }, rows = {
    "....kkkk....", "...kppppk...", "..kppkkppk..", "..kpkkkkpk..", "..kpkyykpk..", ".kppkkkkppk.",
    ".kpppkkpppk.", ".kppppppppk.", "kpdppppppdpk", "kpdppppppdpk", "kpdppppppdpk", "kkkkkkkkkkkk" } },
  px_ring = { pal = { k = K, g = { 0.65, 0.3, 0.95 }, w = { 0.95, 0.85, 1 }, y = { 0.95, 0.78, 0.3 } }, rows = {
    "....kkkk....", "...kgwggk...", "...kggggk...", "....kggk....", "...kkyykk...", "..kyykkyyk..",
    ".kyk....kyk.", ".kyk....kyk.", ".kyk....kyk.", "..kyykkyyk..", "...kkkkkk..." } },
  px_eye = { pal = { k = K, w = { 0.9, 0.85, 0.75 }, p = { 0.7, 0.3, 0.9 } }, rows = {
    "...kkkkkk...", "..kwwwwwwk..", ".kwwkppkwwk.", "kwwkpkkpkwwk", "kwwkpkkpkwwk", ".kwwkppkwwk.",
    "..kwwwwwwk..", "...kkkkkk..." } },
  px_bag = { pal = { k = K, b = { 0.55, 0.4, 0.25 }, d = { 0.33, 0.22, 0.13 }, y = { 0.95, 0.78, 0.3 } }, rows = {
    "...k....k...", "....kkkk....", "....kyyk....", "...kbbbbk...", "..kbbbbbbk..", ".kbbbbbbbbk.",
    "kbbbbbbbbbdk", "kbbbyyybbbdk", "kbbbbbkbbbdk", ".kbbbbbbbdk.", "..kkkkkkkk.." } },
  px_snake_heart = { pal = { k = K, r = { 0.35, 0.75, 0.3 }, w = { 0.75, 1, 0.6 }, d = { 0.15, 0.4, 0.15 } }, rows = {
    ".kkk..kkk.", "krwrkkrrdk", "kwrrrrrrdk", "krrrrrrrdk", ".krrrrrdk.", "..krrrdk..", "...krdk...", "....kk...." } },
  px_lock = { pal = { k = K, y = { 0.85, 0.7, 0.35 }, w = { 1, 0.92, 0.6 }, d = { 0.5, 0.38, 0.15 }, g = { 0.55, 0.55, 0.6 } }, rows = {
    "...kkkk...", "..kggggk..", ".kgk..kgk.", ".kgk..kgk.", "kkkkkkkkkk", "kwyyyyyydk", "kyyykkyydk",
    "kyyykkyydk", "kyyyykyydk", "kddddddddk", "kkkkkkkkkk" } },
  px_trophy = { pal = { k = K, y = { 0.95, 0.75, 0.25 }, w = { 1, 0.95, 0.7 }, d = { 0.6, 0.42, 0.12 } }, rows = {
    "kkkkkkkkkk", "kwyyyyyydk", "kwyyyyyydk", ".kyyyyydk.", "..kyyydk..", "...kydk...", "....kk....",
    "...kyyk...", "..kyyydk..", "..kkkkkk.." } },
  px_gold_shield = { pal = { k = K, w = { 1, 0.95, 0.7 }, s = { 0.92, 0.7, 0.25 }, d = { 0.6, 0.4, 0.12 }, y = { 0.8, 0.2, 0.25 } }, from = "px_shield" },
}

local function addFrames(name, img, list, w, h)
  defs[name] = { img = img, quads = list, fw = w, fh = h }
end

local function bboxOf(id, x, y, w, h, acc)
  for yy = 0, h - 1 do
    for xx = 0, w - 1 do
      local _, _, _, a = id:getPixel(x + xx, y + yy)
      if a > 0.05 then
        if xx < acc[1] then acc[1] = xx end
        if yy < acc[2] then acc[2] = yy end
        if xx > acc[3] then acc[3] = xx end
        if yy > acc[4] then acc[4] = yy end
      end
    end
  end
end

function S.load()
  if S.img then return end
  local data = love.image.newImageData("assets/0x72/tileset.png")
  S.data = data
  local img = lg.newImage(data)
  img:setFilter("nearest", "nearest")
  S.img = img
  local W, H = data:getDimensions()
  local groups, rects = {}, {}
  for line in love.filesystem.lines("assets/0x72/tile_list.txt") do
    local n, x, y, w, h = line:match("^(%S+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)")
    if n then
      x, y, w, h = tonumber(x), tonumber(y), tonumber(w), tonumber(h)
      rects[n] = { x, y, w, h }
      -- имя_idle_anim_fN / имя_anim_fN / имя_fN -> группа
      local base, f = n:match("^(.-)_idle_anim_f(%d+)$")
      if not base then base, f = n:match("^(.-)_anim_f(%d+)$") end
      if not base then base, f = n:match("^(.-)_f(%d+)$") end
      if base and not n:match("_run_anim_") then
        groups[base] = groups[base] or {}
        groups[base][tonumber(f) + 1] = { x, y, w, h }
      end
      local rb, rf = n:match("^(.-)_run_anim_f(%d+)$")
      if rb then
        groups[rb .. "_run"] = groups[rb .. "_run"] or {}
        groups[rb .. "_run"][tonumber(rf) + 1] = { x, y, w, h }
      end
    end
  end
  S.rects = rects
  local function build(name, frames)
    local acc = { 999, 999, -1, -1 }
    local quads = {}
    for i, r in ipairs(frames) do
      quads[i] = lg.newQuad(r[1], r[2], r[3], r[4], W, H)
      bboxOf(data, r[1], r[2], r[3], r[4], acc)
    end
    local d = { img = img, quads = quads, fw = frames[1][3], fh = frames[1][4],
      bx = acc[1], by = acc[2], bw = acc[3] - acc[1] + 1, bh = acc[4] - acc[2] + 1 }
    defs[name] = d
  end
  for base, frames in pairs(groups) do
    local keys, list = {}, {}
    for k in pairs(frames) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do list[#list + 1] = frames[k] end
    build(base, list)
  end
  for n, r in pairs(rects) do if not defs[n] then build(n, { r }) end end

  -- иконки умений: лист 8×8 по 16 px
  local kd = love.image.newImageData("assets/icons/skills.png")
  local kimg = lg.newImage(kd)
  kimg:setFilter("nearest", "nearest")
  local KW, KH = kd:getDimensions()
  for r = 0, KH / 16 - 1 do
    for c = 0, KW / 16 - 1 do
      local acc = { 999, 999, -1, -1 }
      bboxOf(kd, c * 16, r * 16, 16, 16, acc)
      if acc[3] >= 0 then
        defs["sk_" .. r .. "_" .. c] = { img = kimg, quads = { lg.newQuad(c * 16, r * 16, 16, 16, KW, KH) }, fw = 16, fh = 16,
          bx = acc[1], by = acc[2], bw = acc[3] - acc[1] + 1, bh = acc[4] - acc[2] + 1 }
      end
    end
  end

  -- иконки предметов: Joe Williamson «Roguelike/RPG Items» (CC-BY-SA 3.0), лист 13×14 по 16 px
  do
    local idd = love.image.newImageData("assets/icons/items.png")
    local iimg = lg.newImage(idd)
    iimg:setFilter("nearest", "nearest")
    local IW, IH = idd:getDimensions()
    for r = 0, 13 do
      for c = 0, IW / 16 - 1 do
        local acc = { 999, 999, -1, -1 }
        bboxOf(idd, c * 16, r * 16, 16, 16, acc)
        if acc[3] >= 0 then
          defs["it_" .. r .. "_" .. c] = { img = iimg, quads = { lg.newQuad(c * 16, r * 16, 16, 16, IW, IH) }, fw = 16, fh = 16,
            bx = acc[1], by = acc[2], bw = acc[3] - acc[1] + 1, bh = acc[4] - acc[2] + 1 }
        end
      end
    end
  end

  -- портал (Ruxar «Portal», assets/portal): полоса кадров 56×56
  do
    local pd = love.image.newImageData("assets/portal/portal.png")
    local pimg = lg.newImage(pd)
    pimg:setFilter("nearest", "nearest")
    local PW, PH = pd:getDimensions()
    local acc, quads = { 999, 999, -1, -1 }, {}
    for i = 0, PW / PH - 1 do
      quads[#quads + 1] = lg.newQuad(i * PH, 0, PH, PH, PW, PH)
      bboxOf(pd, i * PH, 0, PH, PH, acc)
    end
    defs.portal = { img = pimg, quads = quads, fw = PH, fh = PH, bx = acc[1], by = acc[2], bw = acc[3] - acc[1] + 1, bh = acc[4] - acc[2] + 1 }
  end

  -- сезонные атласы (assets/seasons/<id>/atlas.png + atlas.txt, тот же формат, что у 0x72)
  -- и герои из пака Superdark (assets/heroes)
  local dirs = { "assets/seasons/newyear", "assets/heroes" }
  for _, pack in ipairs(require("core.data.packs").list) do dirs[#dirs + 1] = "assets/seasons/" .. pack.id end
  dirs[#dirs + 1] = "assets/hand"           -- нарисованные вручную (tools/art/px.py): грузятся последними и заменяют сгенерированные
  dirs[#dirs + 1] = "assets/hand_friends"   -- то же для сезонов друзей (в store-сборку не попадает)
  for _, dir in ipairs(dirs) do
    local png, txt = dir .. "/atlas.png", dir .. "/atlas.txt"
    if love.filesystem.getInfo(png) then
      local ad = love.image.newImageData(png)
      local aimg = lg.newImage(ad)
      aimg:setFilter("nearest", "nearest")
      local AW, AH = ad:getDimensions()
      local grp = {}
      for line in love.filesystem.lines(txt) do
        local n, x, y, w, h = line:match("^(%S+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)")
        if n then
          local r = { tonumber(x), tonumber(y), tonumber(w), tonumber(h) }
          local base, f = n:match("^(.-)_anim_f(%d+)$")
          base, f = base or n, tonumber(f or 0)
          grp[base] = grp[base] or {}
          grp[base][f + 1] = r
        end
      end
      for base, fr in pairs(grp) do
        local acc, quads = { 999, 999, -1, -1 }, {}
        for i, r in ipairs(fr) do
          quads[i] = lg.newQuad(r[1], r[2], r[3], r[4], AW, AH)
          -- рамки кадров разного размера не бывают: все кадры уже обрезаны по общему bbox
          bboxOf(ad, r[1], r[2], r[3], r[4], acc)
        end
        defs[base] = { img = aimg, quads = quads, fw = fr[1][3], fh = fr[1][4],
          bx = acc[1], by = acc[2], bw = acc[3] - acc[1] + 1, bh = acc[4] - acc[2] + 1 }
      end
    end
  end

  -- свои иконки: собираем в один атлас
  local list, totalW, maxH = {}, 0, 0
  for name, a in pairs(art) do
    local rows = a.rows or art[a.from].rows
    list[#list + 1] = { name = name, rows = rows, pal = a.pal }
    totalW = totalW + #rows[1] + 1
    if #rows > maxH then maxH = #rows end
  end
  table.sort(list, function(p, q) return p.name < q.name end)
  local cd = love.image.newImageData(totalW, maxH)
  local cx = 0
  for _, e in ipairs(list) do
    for y, row in ipairs(e.rows) do
      for x = 1, #row do
        local c = e.pal[row:sub(x, x)]
        if c then cd:setPixel(cx + x - 1, y - 1, c[1], c[2], c[3], 1) end
      end
    end
    e.x = cx
    cx = cx + #e.rows[1] + 1
  end
  local cimg = lg.newImage(cd)
  cimg:setFilter("nearest", "nearest")
  for _, e in ipairs(list) do
    local w, h = #e.rows[1], #e.rows
    defs[e.name] = { img = cimg, quads = { lg.newQuad(e.x, 0, w, h, totalW, maxH) }, fw = w, fh = h, bx = 0, by = 0, bw = w, bh = h }
  end
end

-- плитка пола (для фона и подложки карт)
function S.floorPixel(tile, x, y)
  local r = S.rects["floor_" .. tile]
  return S.data:getPixel(r[1] + x, r[2] + y)
end

-- целый масштаб, чтобы bbox влез в maxW x maxH
function S.fit(name, maxW, maxH, lo, hi)
  local d = defs[name]
  if not d then return 1 end
  local s = math.floor(math.min(maxW / d.bw, maxH / d.bh))
  return math.max(lo or 1, math.min(hi or 8, s))
end

local phases = setmetatable({}, { __mode = "k" })
function S.phase(key)
  local p = phases[key]
  if not p then p = love.math.random() * 4; phases[key] = p end
  return p
end

-- o: scale, t (время), phase, fps, frame, flip
function S.draw(name, x, y, o)
  local d = defs[name]
  if not d then return end
  o = o or {}
  local s = o.scale or 4
  local n = #d.quads
  local f = o.frame or (n > 1 and (math.floor((o.t or love.timer.getTime()) * (o.fps or 7) + (o.phase or 0)) % n + 1) or 1)
  local sx = o.flip and -s or s
  -- (x, y) = середина низа bbox
  local ox = d.bx + d.bw / 2
  local oy = d.by + d.bh
  lg.draw(d.img, d.quads[f], math.floor(x + 0.5), math.floor(y + 0.5), o.rot or 0, sx, s, ox, oy)
end

function S.has(name) return defs[name] ~= nil end

return S
