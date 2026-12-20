-- Сезон «Четвёртое крыло» по серии «Эмпирей» Р. Яррос (docs/seasons/dragons.md, канон — docs/seasons/dragons-canon.md):
-- Басгиат, Молотьба в Долине, граница Наварры с венинами и вивернами. Только friends-версия (свой круг).
-- Механики: Соперники (Утёс), Свободные драконы и Дары связи (Долина), Иссушители и порождения (Застава).
local RED, GOLD, VIOLET = { 0.9, 0.35, 0.3 }, { 0.95, 0.8, 0.35 }, { 0.75, 0.5, 0.95 }
local GRUDGE_PLUS, GRUDGE_WAIT = 2, 3      -- соперник возвращается через 3 хода сильнее на 2
local MAX_GIFTS = 3                        -- больше 3 Даров за забег не бывает
local WILD_PER_FLOOR = 2                   -- свободных драконов на этаж не больше
local FEED_EVERY = 1                       -- Иссушитель кормит порождения раз в столько ходов
local FEED_CAP = 3                         -- Иссушитель кормит порождение не больше чем на +3
local COMMANDANT_CAP = 4                   -- Комендант: +1 за ушедшего соперника, не больше +4
local HARVEST_CAP = 6                      -- Владыка порчи растёт не больше чем на +6
local WARD_DMG = 2
local DEEP_FROM, DEEP_PLUS = 4, 1          -- баланс: с этой глубины монстры сезона сильнее на DEEP_PLUS

-- глубже — злее: монстры с глубины DEEP_FROM получают +DEEP_PLUS (через моды забега, как правила Восхождения)
local function deeper(s, ctx, n, G)
  if s.level.depth >= DEEP_FROM and not s.flags.dr_deep then
    s.flags.dr_deep = true
    s.bless = s.bless or {}
    s.bless.enemyPlus = (s.bless.enemyPlus or 0) + DEEP_PLUS
  end
end
-- порождения тёмных магов: падают вместе с Иссушителем, их кормит Иссушитель
local SPAWN = { dr_husk = true, dr_bonewyrm = true, dr_ashhound = true }
local DARK = { dr_husk = true, dr_bonewyrm = true, dr_ashhound = true, dr_drainer = true, dr_blightroot = true }
local RIVAL = { dr_bully = true, dr_lancer = true, dr_senior = true }
local GIFTS = { "dr_gift_wind", "dr_gift_stone", "dr_gift_flame", "dr_gift_kin", "dr_gift_sight" }
-- куда соперник может вернуться: простые клетки (не монстр, не сундук, не торговец)
local PLAIN = { path = true, trace = true, toxin = true, gold = true, potion = true, mana = true, shield = true, dr_ledge = true }

local function giftCount(s, G)
  local n = 0
  for _, id in ipairs(GIFTS) do if G.itemCount(s, id) > 0 then n = n + 1 end end
  return n
end

local function clearStatus(s, name, G)
  if (s.hero.st[name] or 0) > 0 then
    s.hero.st[name] = 0
    G.emit(s, { t = "status", status = name, n = 0, total = 0 })
  end
end

-- Порыв ветра: −2 брони; с Лётными очками или Даром ветра — +1 трофей
local function gust(s, G)
  if G.mod(s, "dr_gustImmune") > 0 then
    G.addTrophies(s, 1, "dr_gust"); G.note(s, "Ветер Парапета: +1 трофей", { color = GOLD })
  elseif s.hero.armor > 0 then
    G.loseArmor(s, 2, "dr_gust"); G.note(s, "Ветер Парапета: −2 брони", { sound = "whoosh" })
  end
end

-- Соперник ударил и ушёл: запомнил героя и вернётся
-- что кричит соперник, уходя
local RIVAL_BYE = { dr_bully = "Ты покойница, Сорренгейл!", dr_lancer = "Ночью договорим...", dr_senior = "Я подам рапорт!" }

local function rivalAttack(s, card, r, c, G)
  s.flags.dr_escaped = (s.flags.dr_escaped or 0) + 1      -- для Коменданта
  if G.mod(s, "dr_noGrudge") > 0 then                      -- Книга обид
    G.addTrophies(s, 2, "dr_grudge_book"); return
  end
  if card.dr_back then return end                          -- вернувшийся второй раз не придёт
  s.flags.dr_grudge = s.flags.dr_grudge or {}
  table.insert(s.flags.dr_grudge, { id = card.id, v = card.v + GRUDGE_PLUS, wait = GRUDGE_WAIT })
  G.note(s, RIVAL_BYE[card.id] or "Я ещё вернусь!", { row = r, col = c, color = RED })
end

local function rivalKilled(s, card, info, G)
  if card.dr_back then
    G.addTrophies(s, 3, "dr_rival"); G.note(s, "Малек забрал соперника: +3 трофея", { color = GOLD, sound = "chime" })
  end
end

-- каждый ход: соперники из очереди выходят в верхний видимый ряд
local function grudgeTick(s, G)
  local q = s.flags.dr_grudge
  if not q or #q == 0 or s.level.shrine then return end
  local top = G.visibleRows(s)
  for i = #q, 1, -1 do
    local g = q[i]
    g.wait = g.wait - 1
    if g.wait <= 0 then
      local cols = {}
      local row = s.board[top]
      if G.beforeBoss(s, top) then
        -- в ряду должна остаться хотя бы одна клетка без монстра
        local free = 0
        for c = 1, 3 do if row[c].kind ~= "enemy" and row[c].kind ~= "none" then free = free + 1 end end
        for c = 1, 3 do
          if PLAIN[row[c].kind] and free > 1 then cols[#cols + 1] = c end
        end
      end
      if #cols > 0 then                                     -- нет места — ждёт следующего хода
        local c = G.RNG.pick(s.rng, cols)
        local def = G.Enemies.list[g.id]
        G.setCard(s, top, c, { kind = "enemy", id = g.id, v = g.v, zone = def.zone, status = def.status, dr_back = true })
        G.note(s, "Соперник вернулся: +" .. GRUDGE_PLUS, { row = top, col = c, color = RED })
        table.remove(q, i)
      end
    end
  end
end

-- победа над Иссушителем: все видимые порождения падают
local function drainerFall(s, G)
  local t = {}
  G.forVisibleEnemies(s, function(e, r, c) if SPAWN[e.id] then t[#t + 1] = { r, c, e.v } end end)
  for _, x in ipairs(t) do
    if s.board[x[1]][x[2]].kind == "enemy" then G.hitEnemy(s, x[1], x[2], x[3], "dr_drainer") end
  end
  if #t > 0 then G.note(s, "Венин пал — виверны падают: " .. #t, { color = VIOLET, sound = "proc" }) end
  local k = G.itemCount(s, "dr_rune_knife")
  if k > 0 then G.addArmor(s, 3 * k, "dr_rune_knife"); G.addMana(s, 2 * k, "dr_rune_knife") end
end

local SPAWN_DESC = "Создание венина: пока виден Венин, сильнее на 1 каждый ход (до +3)\nПадёт Венин — падёт и оно"
local RIVAL_DESC = "Соперник: ударит и уйдёт — через 3 хода вернётся сильнее на 2\nПобеда над вернувшимся: +3 трофея"

return {
  id = "dragons",
  season = {
    name = "Четвёртое крыло",
    about = "Басгиат: выйти можно выпускником или мёртвым. Парапет, Молотьба, где дракон выбирает сам, и граница, где венины водят виверн.",
    levels = { "dr_cliff", "dr_vale", "dr_border" },
    shrine = { name = "Лощина Андарны", bg = { { 0.18, 0.12, 0.05 }, { 0.46, 0.32, 0.12 } } },
    sprite = "dr_card",
    bg = { { 0.08, 0.07, 0.10 }, { 0.36, 0.26, 0.12 } },
    fx = "embers",
    gifts = false,
    -- правила, общие для всех трёх башен: соперники, Иссушение и Тень крыла встречаются не только «у себя»
    hooks = {
      onLevelStart = deeper,
      onTurnEnd = function(s, ctx, n, G)
        grudgeTick(s, G)
        local b = s.hero.st.dr_blight or 0
        if b > 0 then
          if s.hero.mana > 0 then G.loseMana(s, 1, "dr_blight")
          else G.loseHpSafe(s, 1, "dr_blight") end
          s.hero.st.dr_blight = b - 1
        end
      end,
      onStatusGained = function(s, ctx, n, G)
        if ctx.status == "dr_blight" and G.mod(s, "dr_blightImmune") > 0 then
          clearStatus(s, "dr_blight", G); G.addArmor(s, 1, "dr_ward_shard")
        end
      end,
      beforeDamage = function(s, ctx, n, G)
        if (s.hero.st.dr_wing or 0) > 0 and ctx.src == "enemy" and ctx.amount > 1 then
          ctx.amount = math.max(1, ctx.amount - 2)
        end
      end,
    },
    -- бот: соперники в очереди — будущий удар, ушедшие соперники усиливают Коменданта
    botEval = function(s, G)
      local v = 0
      for _, g in ipairs(s.flags.dr_grudge or {}) do v = v - g.v * 1.2 end
      if s.tower == "dr_cliff" then v = v - math.min(COMMANDANT_CAP, s.flags.dr_escaped or 0) * 2 end
      return v
    end,
  },

  levels = {
    dr_cliff = { name = "Басгиат", short = "Басгиат", floors = 10, ease = true, diffs = true,
      biomes = { "dr_wall", "dr_yard", "dr_mats", "dr_archive" }, final = "dr_commandant",
      about = "Соперник ударит и уйдёт — через 3 хода вернётся сильнее на 2. Край Парапета: золото, но ветер срывает броню. Варриш сильнее за каждого ушедшего соперника.",
      cards = { dr_ledge = 2 },
    },
    dr_vale = { name = "Молотьба", short = "Долина", floors = 10, ease = true, diffs = true,
      biomes = { "dr_field", "dr_climb", "dr_nests", "dr_pass" }, final = "dr_elder",
      about = "Дракон выбирает сам: выдержи его пламя — получишь печать. Каждая печать ослабляет Тэйрна.",
      cards = { dr_wild = 1.0 },
    },
    dr_border = { name = "Граница Наварры", short = "Граница", floors = 10, ease = true, diffs = true,
      biomes = { "dr_outpost", "dr_waste", "dr_village", "dr_rift" }, final = "dr_blightlord",
      about = "Пока Венин виден, его создания сильнее. Падёт он — падут и они. Охранные камни бьют по тёмным.",
      cards = { dr_ward = 1.8 },
    },
  },

  biomes = {
    -- Утёс отбора
    { id = "dr_wall", name = "Парапет", pool = { "dr_bully", "dr_senior", "dr_gargoyle", "dr_shieldbearer", "dr_lancer", "dr_sloane" },
      bosses = { "dr_wallwarden" }, bg = { { 0.10, 0.11, 0.15 }, { 0.30, 0.32, 0.40 } } },
    { id = "dr_yard", name = "Двор Басгиата", pool = { "dr_bully", "dr_shieldbearer", "dr_gargoyle", "dr_bookmite", "dr_senior", "dr_sloane", "dr_carr" },
      bosses = { "dr_dain", "dr_oren" }, bg = { { 0.13, 0.11, 0.10 }, { 0.36, 0.30, 0.24 } } },
    { id = "dr_mats", name = "Маты", pool = { "dr_lancer", "dr_bully", "dr_shieldbearer", "dr_gargoyle", "dr_senior", "dr_emetterio", "dr_sloane" },
      bosses = { "dr_duelmaster" }, bg = { { 0.16, 0.08, 0.08 }, { 0.42, 0.18, 0.16 } } },
    { id = "dr_archive", name = "Архивы писарей", pool = { "dr_scribe", "dr_bookmite", "dr_bully", "dr_gargoyle", "dr_senior", "dr_tome", "dr_carr" },
      bosses = { "dr_markham", "dr_melgren" }, bg = { { 0.12, 0.09, 0.06 }, { 0.38, 0.28, 0.14 } } },
    -- Долина драконов
    { id = "dr_field", name = "Лётное поле", pool = { "dr_whelp", "dr_bully", "dr_tailspike", "dr_sloane", "dr_lancer", "dr_rhiannon", "dr_aotrom" },
      bosses = { "dr_greysword" }, bg = { { 0.10, 0.14, 0.12 }, { 0.28, 0.38, 0.26 } } },
    { id = "dr_climb", name = "Перчатка", pool = { "dr_senior", "dr_gargoyle", "dr_whelp", "dr_bully", "dr_tailspike", "dr_aotrom", "dr_rhiannon" },
      bosses = { "dr_orange", "dr_clubtail" }, bg = { { 0.12, 0.12, 0.14 }, { 0.34, 0.34, 0.38 } } },
    { id = "dr_nests", name = "Лощина Долины", pool = { "dr_whelp", "dr_tailspike", "dr_hermit", "dr_aotrom", "dr_stormwyrm", "dr_codagh" },
      bosses = { "dr_hoardkeeper", "dr_stormdrake" }, bg = { { 0.16, 0.10, 0.05 }, { 0.48, 0.28, 0.10 } } },
    { id = "dr_pass", name = "Утёсы Дралора", pool = { "dr_tailspike", "dr_whelp", "dr_hermit", "dr_rhiannon", "dr_stormwyrm", "dr_codagh", "dr_aotrom" },
      bosses = { "dr_valeelder" }, bg = { { 0.07, 0.09, 0.18 }, { 0.20, 0.26, 0.50 } } },
    -- Пограничная застава
    { id = "dr_outpost", name = "Застава Атебин", pool = { "dr_vulture", "dr_husk", "dr_ashhound", "dr_blightroot", "dr_drainer", "dr_mira", "dr_garrick" },
      bosses = { "dr_bonedrake", "dr_bluefire" }, bg = { { 0.12, 0.10, 0.10 }, { 0.34, 0.26, 0.22 } } },
    { id = "dr_waste", name = "Выпитый Поромиэль", pool = { "dr_husk", "dr_drainer", "dr_blightroot", "dr_ashhound", "dr_bonewyrm", "dr_garrick", "dr_brennan" },
      bosses = { "dr_warlord" }, bg = { { 0.10, 0.10, 0.08 }, { 0.30, 0.30, 0.22 } } },
    { id = "dr_village", name = "Рессон", pool = { "dr_husk", "dr_ashhound", "dr_blightroot", "dr_vulture", "dr_drainer", "dr_brennan", "dr_mira" },
      bosses = { "dr_elderv", "dr_wyvernflock" }, bg = { { 0.16, 0.07, 0.04 }, { 0.46, 0.18, 0.08 } } },
    { id = "dr_rift", name = "Самара", pool = { "dr_drainer", "dr_blightroot", "dr_ashhound", "dr_husk", "dr_bonewyrm", "dr_garrick", "dr_mira" },
      bosses = { "dr_renegade" }, bg = { { 0.09, 0.05, 0.14 }, { 0.30, 0.14, 0.40 } } },
  },

  enemies = {
    -- ===== Академия =====
    dr_bully = { name = "Кадет-задира", zone = "front", bonus = 0, leaves = "dr_glove", dr_rival = true,
      desc = RIVAL_DESC, onAttack = rivalAttack, onKilled = rivalKilled },
    dr_lancer = { name = "Ночной налётчик", zone = "fan", bonus = -1, leaves = "trap", dr_rival = true,
      desc = RIVAL_DESC, onAttack = rivalAttack, onKilled = rivalKilled },
    dr_senior = { name = "Старшекурсник", zone = "front", bonus = 1, leaves = "dr_glove", dr_rival = true,
      desc = RIVAL_DESC, onAttack = rivalAttack, onKilled = rivalKilled },
    dr_shieldbearer = { name = "Кадет со щитом", zone = "passive", bonus = 1,
      desc = "Победа над ним: +2 к броне",
      onKilled = function(s, card, info, G) if info.by == "step" then G.addArmor(s, 2, "dr_shieldbearer") end end },
    dr_gargoyle = { name = "Второкурсница", zone = "passive", bonus = 2 },
    dr_vulture = { name = "Грифон", zone = "fan", bonus = -1, leaves = "dr_gust" },
    dr_scribe = { name = "Старший писарь", zone = "fan", bonus = -1, status = "blind", leaves = "dr_ink" },
    dr_bookmite = { name = "Послушница Архивов", zone = "passive", bonus = -1, status = "powerless" },
    dr_tome = { name = "Запрещённая книга", zone = "passive", bonus = 1, mirror = true, late = true },
    dr_sloane = { name = "Кадет с печатью", zone = "front", bonus = 0, burn = 2, leaves = "dr_glove" },
    dr_carr = { name = "Наставник печатей", zone = "fan", bonus = 0, late = true, leaves = "dr_scorch" },
    dr_emetterio = { name = "Наставник боя", zone = "front", bonus = 1, twice = true },
    -- ===== Драконы =====
    dr_whelp = { name = "Молодой дракон", zone = "front", bonus = 0, grow = true, leaves = "dr_scorch" },
    dr_tailspike = { name = "Скорпионохвост", zone = "passive", bonus = 2, status = "poison" },
    dr_hermit = { name = "Красный кинжалохвост", zone = "passive", bonus = 3, reward = "maxhp",
      desc = "За каждую печать бой с ним дешевле на 1\nПобеда: +1 к макс. здоровью",
      onStep = function(s, card, col, G) return math.max(1, card.v - giftCount(s, G)) end },
    dr_aotrom = { name = "Бурый мечехвост", zone = "front", bonus = 2, status = "chill", leaves = "frost" },
    dr_rhiannon = { name = "Кадет-воровка", zone = "front", bonus = 2, steal = true, leaves = "trap" },
    dr_codagh = { name = "Чёрный дракон", zone = "passive", bonus = 4, mirror = true, late = true },
    dr_stormwyrm = { name = "Красный мечехвост", zone = "fan", bonus = 1, burn = 2, late = true, leaves = "dr_scorch" },
    -- ===== Тьма =====
    dr_drainer = { name = "Венин", zone = "passive", bonus = 2,
      desc = "Пока виден, его создания каждый ход сильнее на 1 (до +3)\nПадёт — падут все его создания на поле",
      onTurn = function(s, card, r, c, G)
        if s.turn % FEED_EVERY ~= 0 then return end
        G.forVisibleEnemies(s, function(e, er, ec)
          if SPAWN[e.id] and (e.dr_fed or 0) < FEED_CAP then
            e.v = e.v + 1; e.dr_fed = (e.dr_fed or 0) + 1
            G.emit(s, { t = "ebuff", row = er, col = ec, n = 1 })
          end
        end)
      end,
      onKilled = function(s, card, info, G) drainerFall(s, G) end },
    dr_blightroot = { name = "Выпитая земля", zone = "passive", bonus = 2, status = "dr_blight" },
    dr_husk = { name = "Ученик венина", zone = "front", bonus = 2, status = "dr_blight", leaves = "dr_ash", desc = SPAWN_DESC },
    dr_ashhound = { name = "Молодая виверна", zone = "front", bonus = 1, twice = true, leaves = "dr_ash", desc = SPAWN_DESC },
    dr_brennan = { name = "Целитель летунов", zone = "passive", bonus = 1, reward = "maxhp",
      desc = "Победа: +1 к макс. здоровью" },
    dr_mira = { name = "Летунья со щитом", zone = "front", bonus = 0, late = true,
      desc = "Победа над ней: +2 к броне и Иссушение снято",
      onKilled = function(s, card, info, G)
        if info.by == "step" then G.addArmor(s, 2, "dr_mira"); clearStatus(s, "dr_blight", G) end
      end },
    dr_garrick = { name = "Летун-разведчик", zone = "fan", bonus = -1, leaves = "dr_gust" },
    dr_bonewyrm = { name = "Виверна", zone = "fan", bonus = 2, late = true, leaves = "dr_ash", desc = SPAWN_DESC },
  },

  bosses = {
    -- Утёс отбора
    { id = "dr_duelmaster", name = "Трахнор", trait = "summon", minion = "dr_bully",
      desc = "Ксейден Риорсон, командир Четвёртого крыла, повелитель теней. Пока виден, зовёт кадетов-задир" },
    { id = "dr_wallwarden", name = "Джек Барлоу", trait = "pierce",
      desc = "Половина удара проходит сквозь броню" },
    -- Долина драконов
    { id = "dr_hoardkeeper", name = "Страж кладки", trait = "grow",
      desc = "Пока виден, сила растёт каждый ход" },
    { id = "dr_stormdrake", name = "Синий кинжалохвост", trait = "dr_gale",
      desc = "Пока виден, каждый 2-й ход сдувает 1 брони и становится сильнее на 1" },
    -- Пограничная застава
    { id = "dr_renegade", name = "Мудрец", trait = "dr_drain",
      desc = "Пока виден, каждый ход выпивает 1 маны героя и становится сильнее на 1" },
    { id = "dr_bonedrake", name = "Вожак виверн", trait = "summon", minion = "dr_ashhound",
      desc = "Пока виден, зовёт молодых виверн" },
    -- Басгиат
    { id = "dr_dain", name = "Дейн Этос", trait = "melt", desc = "Пока виден, отнимает броню героя" },
    { id = "dr_oren", name = "Орен Сейферт", trait = "summon", minion = "dr_lancer", desc = "Пока виден, зовёт ночных налётчиков" },
    { id = "dr_markham", name = "Полковник Маркэм", trait = "summon", minion = "dr_scribe", desc = "Пока виден, зовёт писарей" },
    { id = "dr_melgren", name = "Генерал Мелгрен", trait = "grow", desc = "Пока виден, сила растёт каждый ход" },
    -- Молотьба
    { id = "dr_orange", name = "Оранжевый скорпионохвост", trait = "venom", desc = "Атака по нему отравляет героя" },
    { id = "dr_clubtail", name = "Бурый булавохвост", trait = "pierce", bonus = 2, desc = "Половина удара проходит сквозь броню" },
    { id = "dr_valeelder", name = "Старейшина Долины", trait = "summon", bonus = 5, minion = "dr_whelp", desc = "Пока виден, зовёт молодых драконов" },
    { id = "dr_greysword", name = "Серый мечехвост", trait = "chill", bonus = 2, desc = "Атака по нему даёт Холод" },
    -- Граница
    { id = "dr_bluefire", name = "Виверна синего огня", trait = "melt", desc = "Пока видна, отнимает броню героя" },
    { id = "dr_warlord", name = "Венин-полководец", trait = "summon", minion = "dr_husk", desc = "Пока виден, зовёт учеников венина" },
    { id = "dr_elderv", name = "Старший венин", trait = "dr_harvest", desc = "Пока на поле есть его создания, сила растёт каждый ход (до +6)" },
    { id = "dr_wyvernflock", name = "Стая виверн", trait = "summon", minion = "dr_bonewyrm", desc = "Пока видна, зовёт виверн" },
    -- финальные
    { id = "dr_commandant", name = "Вице-комендант Варриш", trait = "dr_grudge", final = true, bonus = 3,
      desc = "Сильнее на 1 за каждого соперника, ушедшего от героя (до +4)" },
    { id = "dr_elder", name = "Тэйрн", trait = "dr_respect", final = true, bonus = 5,
      desc = "Слабее на 2 за каждую печать у героя" },
    { id = "dr_blightlord", name = "Теофания", trait = "dr_harvest", final = true, bonus = 2,
      desc = "Пока на поле есть её виверны, сила растёт каждый ход (до +6)" },
  },

  traits = {
    dr_gale = { turn = function(s, boss, r, G)
      if s.turn % 2 ~= 0 then return end
      G.loseArmor(s, 1, "dr_gale")
      boss.v = boss.v + 1
      G.emit(s, { t = "ebuff", row = r, col = 2, n = 1, boss = true })
    end },
    dr_drain = { turn = function(s, boss, r, G)
      if s.hero.mana > 0 then
        G.loseMana(s, 1, "dr_drain"); boss.v = boss.v + 1
        G.emit(s, { t = "ebuff", row = r, col = 2, n = 1, boss = true })
        G.note(s, "−1 маны", { color = VIOLET })
      end
    end },
    dr_grudge = { turn = function(s, boss, r, G)
      if boss.dr_set then return end
      boss.dr_set = true
      local k = math.min(COMMANDANT_CAP, s.flags.dr_escaped or 0)
      if k > 0 then boss.v = boss.v + k; G.note(s, "Варриш читал рапорты: +" .. k, { row = r, col = 2, color = RED }) end
    end },
    dr_respect = { turn = function(s, boss, r, G)
      if boss.dr_set then return end
      boss.dr_set = true
      local k = 2 * giftCount(s, G)
      if k > 0 then boss.v = math.max(1, boss.v - k); G.note(s, "Тэйрн нехотя уважает печати: −" .. k, { row = r, col = 2, color = GOLD }) end
    end },
    dr_harvest = { turn = function(s, boss, r, G)
      local any = false
      G.forVisibleEnemies(s, function(e) if SPAWN[e.id] then any = true end end)
      if any and (boss.dr_fed or 0) < HARVEST_CAP then
        boss.v = boss.v + 1; boss.dr_fed = (boss.dr_fed or 0) + 1
        G.emit(s, { t = "ebuff", row = r, col = 2, n = 1, boss = true })
      end
    end },
  },

  traces = {
    dr_glove = { name = "Кинжал в стене", fx = "trophy", v = 1, desc = "+1 трофей" },
    dr_gust = { name = "Ветер Парапета", v = 2, harmful = true, desc = "−2 к броне",
      apply = function(s, card, G) gust(s, G) end },
    dr_ink = { name = "Чернила писарей", fx = "blind", v = 2, harmful = true, desc = "Слепота +2" },
    dr_scorch = { name = "Драконье пламя", fx = "dmg", v = 3, harmful = true, desc = "3 урона" },
    dr_ash = { name = "Выпитая земля", fx = "dr_blight", v = 2, harmful = true, desc = "Иссушение +2" },
  },

  cards = {
    dr_ledge = { name = "Край Парапета", cat = "find", color = { 0.55, 0.6, 0.75 },
      desc = function(card) return "+" .. card.v .. " золота и +1 трофей\nВетер Парапета: −2 к броне" end,
      make = function(s, G) return { kind = "dr_ledge", v = 2 + math.floor(s.level.depth / 2) + G.RNG.int(s.rng, 0, 2) } end,
      apply = function(s, card, col, G)
        G.addGold(s, card.v + G.mod(s, "goldBonus"), "dr_ledge"); G.addTrophies(s, 1, "dr_ledge"); gust(s, G)
      end },
    dr_wild = { name = "Дракон выбирает", cat = "find", color = GOLD,
      desc = function(card) return "Молотьба: " .. card.v .. " урона (броня гасит)\nВыживешь — печать (не больше 3 за забег)" end,
      make = function(s, G)
        -- не больше WILD_PER_FLOOR на этаж: взятые на этом этаже + те, что лежат на поле
        local n = (s.flags.dr_wildAt == s.level.idx) and (s.flags.dr_wildN or 0) or 0
        for r = 1, #s.board do for c = 1, 3 do
          local x = s.board[r] and s.board[r][c]
          if x and x.kind == "dr_wild" then n = n + 1 end
        end end
        if n >= WILD_PER_FLOOR then return { kind = "gold", v = 2 + G.RNG.int(s.rng, 0, 2) + math.floor(s.level.depth / 2) } end
        return { kind = "dr_wild", v = 3 + math.floor(s.level.depth / 2) + G.RNG.int(s.rng, 0, 1) }
      end,
      apply = function(s, card, col, G)
        if s.flags.dr_wildAt ~= s.level.idx then s.flags.dr_wildAt = s.level.idx; s.flags.dr_wildN = 0 end
        s.flags.dr_wildN = s.flags.dr_wildN + 1
        local v = card.v
        if G.mod(s, "dr_wildHalf") > 0 then v = math.ceil(v / 2) end
        G.damageHero(s, v, "dr_wild", { row = 1, col = col })
        if s.over then return end
        local free = {}
        if giftCount(s, G) < MAX_GIFTS then
          for _, id in ipairs(GIFTS) do if G.itemCount(s, id) == 0 then free[#free + 1] = id end end
        end
        if #free > 0 then
          G.addItem(s, G.RNG.pick(s.rng, free)); G.note(s, "Дракон выбрал тебя! Вот твоя печать", { color = GOLD, sound = "chime" })
        else
          G.addMaxHp(s, 2); G.note(s, "Дракон фыркнул: +2 к макс. здоровью", { color = GOLD })
        end
        local jerky = G.itemCount(s, "dr_jerky")
        if jerky > 0 then G.heal(s, 3 * jerky, "dr_jerky") end
      end },
    dr_ward = { name = "Охранный камень", cat = "find", color = GOLD,
      desc = function(card) return WARD_DMG .. " урона всем видимым тёмным монстрам\nСнимает Иссушение\nНет тёмных рядом — +2 к броне" end,
      make = function(s, G) return { kind = "dr_ward" } end,
      apply = function(s, card, col, G)
        local dmg = WARD_DMG + G.mod(s, "dr_wardPlus")
        local t = {}
        G.forVisibleEnemies(s, function(e, r, c) if DARK[e.id] then t[#t + 1] = { r, c } end end)
        -- Иссушители — последними: их падение роняет порождения, которых камень уже ранил
        table.sort(t, function(a, b)
          local da = s.board[a[1]][a[2]].id == "dr_drainer" and 1 or 0
          local db = s.board[b[1]][b[2]].id == "dr_drainer" and 1 or 0
          if da ~= db then return da < db end
          if a[1] ~= b[1] then return a[1] < b[1] end
          return a[2] < b[2]
        end)
        for _, x in ipairs(t) do
          if s.board[x[1]][x[2]].kind == "enemy" then G.hitEnemy(s, x[1], x[2], dmg, "dr_ward") end
        end
        clearStatus(s, "dr_blight", G)
        if #t == 0 then G.addArmor(s, 2, "dr_ward") end
      end },
  },

  statuses = {
    dr_blight = { name = "Иссушение", good = false, color = { 0.59, 0.38, 0.74 }, bot = -1.2, noDecay = true,
      desc = "Иссушение: каждый ход забирает 1 маны, а без маны — 1 здоровья (не ниже 1). Слабеет на 1 за ход" },
    dr_wing = { name = "Крыло Тэйрна", good = true, color = { 0.84, 0.67, 0.29 }, bot = 1.5, shape = "star",
      desc = "Крыло Тэйрна: дракон прикрывает — атаки монстров слабее на 2 (не меньше 1). Слабеет на 1 за ход" },
  },

  items = {
    -- ===== набор «Всадник» =====
    dr_goggles = { name = "Лётные очки", rarity = "common", set = "dr_rider", icon = "dr_i_goggles",
      desc = "Порыв ветра не отнимает броню, а даёт 1 трофей\n+1 к броне в начале этажа",
      mods = { dr_gustImmune = 1 },
      hooks = { onLevelStart = function(s, ctx, n, G) G.addArmor(s, n, "dr_goggles") end } },
    dr_jacket = { name = "Форма всадника", rarity = "common", set = "dr_rider", icon = "dr_i_jacket",
      desc = "+3 к макс. здоровью\n+1 к броне",
      hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 3); G.addArmor(s, 1, "dr_jacket") end } },
    dr_tally = { name = "Список погибших", rarity = "common", set = "dr_rider", icon = "dr_i_tally",
      desc = "+1 трофей и +1 золота за победу над монстром силой 4+",
      hooks = { onKill = function(s, ctx, n, G)
        if ctx.card.v >= 4 then G.addTrophies(s, n, "dr_tally"); G.addGold(s, n, "dr_tally") end end } },
    dr_dagger_belt = { name = "Кинжалы Вайолет", rarity = "rare", set = "dr_rider", icon = "dr_i_daggers",
      desc = "В начале этажа на поле появляется клинок",
      hooks = { onLevelStart = function(s, ctx, n, G) for _ = 1, n do G.spawnBlade(s) end end } },
    dr_scale_coat = { name = "Корсет из чешуи", rarity = "rare", set = "dr_rider", icon = "dr_i_scale",
      desc = "Атаки монстров силой 5+ слабее на 2",
      hooks = { beforeDamage = function(s, ctx, n, G)
        if ctx.src == "enemy" and ctx.amount >= 5 then ctx.amount = ctx.amount - 2 * n end end } },
    dr_bond_mark = { name = "Реликвия Тэйрна", rarity = "rare", unique = true, set = "dr_rider", icon = "dr_i_mark",
      desc = "В начале этажа +1 маны\nи ещё +1 к броне и +1 маны за каждую печать",
      hooks = { onLevelStart = function(s, ctx, n, G)
        local g = giftCount(s, G)
        G.addMana(s, 1 + g, "dr_bond_mark"); if g > 0 then G.addArmor(s, g, "dr_bond_mark") end end } },
    dr_mentor_blade = { name = "Сабли Ксейдена", rarity = "epic", unique = true, set = "dr_rider", icon = "dr_i_blade",
      desc = "Бой с монстром силой 6+ дешевле на 3",
      hooks = { beforeDamage = function(s, ctx, n, G)
        if ctx.src == "step" and ctx.amount >= 6 then ctx.amount = ctx.amount - 3 end end } },
    dr_war_horn = { name = "Зов Тэйрна", rarity = "legendary", unique = true, set = "dr_rider", icon = "dr_i_horn",
      desc = "Раз за этаж, когда здоровье падает ниже трети:\nдракон бьёт всех видимых монстров на 4\nи даёт Крыло Тэйрна на 3 хода",
      hooks = {
        onLevelStart = function(s, ctx, n, G) s.flags.dr_horn = false end,
        onDamageTaken = function(s, ctx, n, G)
          if s.flags.dr_horn or s.over or s.hero.hp <= 0 or s.hero.hp * 3 >= s.hero.maxHp then return end
          s.flags.dr_horn = true
          G.damageVisibleEnemies(s, 4, "dr_war_horn"); G.addStatus(s, "dr_wing", 3)
          G.note(s, "Тэйрн: «Опять ты чуть не умерла»", { color = GOLD, sound = "chime" })
        end } },
    -- ===== предметы башен (каждый предмет — в каком-то наборе: партнёры из общих наборов) =====
    dr_grudge_book = { name = "Кодекс всадников", rarity = "rare", set = "bones", unique = true, icon = "dr_i_book", level = "dr_cliff",
      desc = "Соперники не возвращаются\nКаждый ушедший соперник даёт 2 трофея",
      mods = { dr_noGrudge = 1 } },
    dr_challenge_glove = { name = "Нашивка отряда", rarity = "common", set = "guard", icon = "dr_i_glove", level = "dr_cliff",
      desc = "Победа над соперником: +1 к броне и +2 золота\n(над вернувшимся — вдвое больше)",
      hooks = { onKill = function(s, ctx, n, G)
        if RIVAL[ctx.card.id] then
          local k = ctx.card.dr_back and 2 or 1
          G.addArmor(s, k * n, "dr_challenge_glove"); G.addGold(s, 2 * k * n, "dr_challenge_glove") end end } },
    dr_saddle = { name = "Седло для Тэйрна", rarity = "rare", set = "titan", unique = true, icon = "dr_i_saddle", level = "dr_vale",
      desc = "Испытание «Дракон выбирает» вдвое слабее",
      mods = { dr_wildHalf = 1 } },
    dr_jerky = { name = "Овца для Тэйрна", rarity = "common", set = "blood", icon = "dr_i_jerky", level = "dr_vale",
      desc = "После испытания «Дракон выбирает» +3 к здоровью" },
    dr_ward_shard = { name = "Осколок охранного камня", rarity = "rare", set = "guard", unique = true, icon = "dr_i_shard", level = "dr_border",
      desc = "Иссушение не действует, а даёт 1 броню\nОхранные камни бьют на 2 сильнее",
      mods = { dr_blightImmune = 1, dr_wardPlus = 2 } },
    dr_rune_knife = { name = "Кинжал из сплава", rarity = "rare", set = "arcane", icon = "dr_i_knife", level = "dr_border",
      desc = "Падёт Венин — +3 к броне и +2 маны" },
    -- ===== Печати (дары связи): только с карты «Дракон выбирает» =====
    dr_gift_wind = { name = "Печать дальнозоркости", rarity = "epic", set = "shadow", unique = true, pool = false, icon = "dr_i_gwind",
      desc = "+1 видимый ряд, ветер Парапета не отнимает броню",
      mods = { visibleRows = 1, dr_gustImmune = 1 } },
    dr_gift_stone = { name = "Печать щита", rarity = "epic", set = "guard", unique = true, pool = false, icon = "dr_i_gstone",
      desc = "Атаки монстров слабее на 1",
      hooks = { beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" and ctx.amount > 1 then ctx.amount = ctx.amount - 1 end end } },
    dr_gift_flame = { name = "Печать молний", rarity = "epic", set = "blades", unique = true, pool = false, icon = "dr_i_gflame",
      desc = "Каждый 3-й ход 3 урона сильнейшему видимому монстру",
      hooks = { onTurnEnd = function(s, ctx, n, G)
        if s.turn % 3 ~= 0 then return end
        local best
        G.forVisibleEnemies(s, function(e, r, c) if not best or e.v > best[3] then best = { r, c, e.v } end end)
        if best then G.hitEnemy(s, best[1], best[2], 3, "dr_gift_flame") end end } },
    dr_gift_kin = { name = "Печать целителя", rarity = "epic", set = "blood", unique = true, pool = false, icon = "dr_i_gkin",
      desc = "+4 к макс. здоровью, победа над монстром силой 5+ лечит 2",
      hooks = { onPickup = function(s, ctx, n, G) G.addMaxHp(s, 4) end,
        onKill = function(s, ctx, n, G) if ctx.card.v >= 5 then G.heal(s, 2, "dr_gift_kin") end end } },
    dr_gift_sight = { name = "Печать теней", rarity = "epic", set = "arcane", unique = true, pool = false, icon = "dr_i_gsight",
      desc = "Умение дешевле на 1, +2 маны в начале этажа",
      mods = { powerCost = -1 },
      hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, 2, "dr_gift_sight") end } },
  },

  sets = { dr_rider = { name = "Четвёртое крыло", bonuses = {
    { need = 2, desc = "+1 к броне за победу над монстром силой 5+",
      hooks = { onKill = function(s, ctx, n, G) if ctx.card.v >= 5 then G.addArmor(s, 1, "set_dr_rider") end end } },
    { need = 4, desc = "В начале этажа Тэйрн жжёт всех видимых монстров на 3",
      hooks = { onLevelStart = function(s, ctx, n, G) G.damageVisibleEnemies(s, 3, "set_dr_rider") end } },
  } } },

  -- выкрики (client/barks.lua): коротко и в характере, по книгам
  barks = {
    dr_bully = { see = { "{font=poster}Ты покойница, Сорренгейл!", "{wave}Эй, хрупкая!" },
      attack = { "{shout}С ПАРАПЕТА ЕЁ!", "Сломаю, как ветку" }, hurt = { "{shake}Ах ты...", "Барлоу узнает" } },
    dr_lancer = { see = { "{box=dark}{whisper}Спокойной ночи...", "{shape=ghost}{whisper}Мы придём ночью" },
      attack = { "{whisper}Ради Наварры" }, hurt = { "{shake}Ножи?!" } },
    dr_senior = { see = { "Первокурсница, стоять", "{shape=scroll}Кодекс, статья третья..." },
      attack = { "Это для твоей же пользы" }, hurt = { "{shout}Я ПОДАМ РАПОРТ!" } },
    dr_shieldbearer = { see = { "{wave}О, спарринг!", "Щит не пробьёшь" },
      attack = { "{ice}Держи!" }, hurt = { "Ай! Ладно, ладно", "{shake}Ой-ой-ой!" } },
    dr_gargoyle = { see = { "Опять ты, Сорренгейл", "Руку не жалко?" },
      attack = { "{shout}ХРУСТЬ!" }, hurt = { "Неплохо, первокурсница" } },
    dr_vulture = { see = { "{shout}КРИИИ!" }, attack = { "{shout}КРИ-И!" }, hurt = { "{shake}Кр-р-р!" } },
    dr_scribe = { shape = "scroll", see = { "Писари не пишут лишнего", "Вам сюда нельзя, кадет" },
      attack = { "{whisper}Забудь, что прочитала" }, hurt = { "Этого нет в хрониках" } },
    dr_bookmite = { see = { "{whisper}(жестами) Тише", "{whisper}Тшшш..." },
      attack = { "{whisper}(жестами) Уходи" }, hurt = { "{whisper}(жестами) Ай" } },
    dr_tome = { see = { "{box=dark}{whisper}Меня не должно быть...", "{shape=scroll}...и пришли венины..." },
      attack = { "{shake,magic}Читай" } },
    dr_whelp = { see = { "{wave}Ррр?", "{shake}Мрр-ра!" },
      attack = { "{box=fire}{shout}РРА!" }, hurt = { "{shake}Иии!" } },
    dr_tailspike = { see = { "{shake}Тсс-с..." }, attack = { "{shake,toxic}Тсс-с-сык!" } },
    dr_hermit = { see = { "{font=old}Ты уже выбрана" }, attack = { "{shout}РРРА!" },
      hurt = { "{big,font=old}Хм" } },
    dr_stormwyrm = { see = { "{big,font=old}Человек. Опять" },
      attack = { "{box=fire}{shape=fire}{shout}ГОРИ!" }, hurt = { "{shout}РРРА!" } },
    dr_drainer = { see = { "{box=dark}{whisper}Земля звенит...", "{shape=ghost}{whisper,void}Твоя сила — наша" },
      attack = { "{whisper}Я выпью и тебя" }, hurt = { "{shake}Сплав?!" } },
    dr_blightroot = { see = { "{shape=ghost}{whisper,brown}...здесь пили силу..." }, attack = { "{whisper}...сохнешь..." } },
    dr_husk = { see = { "{shape=ghost}{whisper}Мне обещали силу..." }, attack = { "{shout}ДАЙ!", "{shake}Дай... дай..." } },
    dr_ashhound = { see = { "{shout}ГРРА-А!" }, attack = { "{shout}РРАХ!", "{shake}Хрр-хрр!" } },
    dr_bonewyrm = { see = { "{box=dark}{shout}ГРААААХ!", "{shape=ghost}{big}Ш-ш-ш-ш" }, attack = { "{shout}ГРААААХ!" },
      hurt = { "{shake}Ш-ш-ш!" } },
    dr_sloane = { see = { "{font=poster}Смотри, что я умею", "Печать новая. Проверим" },
      attack = { "{magic}Я вытяну всё" }, hurt = { "{shake}Не смей меня жалеть" } },
    dr_carr = { see = { "Покажите печать, кадет", "{font=old}Контроль, кадет" },
      attack = { "{box=fire}{shape=fire}{shout}ОГОНЬ!", "{fire}Держите щит" }, hurt = { "Неплохой щит" } },
    dr_emetterio = { see = { "{box=dark}На маты", "Ещё раз. С начала" },
      attack = { "{shout}РАЗ! ДВА!", "Локоть выше" }, hurt = { "Уже лучше" } },
    dr_aotrom = { see = { "{ice}Хррр...", "{big,font=old}Ты не моя всадница" },
      attack = { "{box=ice}{shout}ХРРА!" }, hurt = { "{shake}Ррр!" } },
    dr_rhiannon = { see = { "Это мне пригодится", "{whisper}Не оглядывайся" },
      attack = { "{gold}Это теперь моё", "{magic}Иди-ка сюда" }, hurt = { "Ай! Нечестно" } },
    dr_codagh = { see = { "{box=dark}{big,font=old}Я видел сотню Молотьб" },
      attack = { "{shout}РРРОААА!" }, hurt = { "{big,font=old}Скучно" } },
    dr_brennan = { see = { "{whisper}Мы не враги", "Я лечу, а не бьюсь" },
      attack = { "Отойди" }, hurt = { "Я целитель, а не боец" } },
    dr_mira = { see = { "{big}Щиты выше!", "Всадница? Здесь?" },
      attack = { "{shout}ДЕРЖИ СТРОЙ!" }, hurt = { "Сильна..." } },
    dr_garrick = { see = { "Венины близко", "{wave}Ветер с севера" },
      attack = { "{wave}{shout}ПОРЫВ!", "Держись за землю" }, hurt = { "{shake}Ладно, ладно" } },
    -- боссы
    dr_duelmaster = { intro = { "{box=dark}{shout,font=old}Я — ТРАХНОР.", "{shape=love}{wave}Привет, Насилие" },
      see = { "{shape=love}Медленно, Сорренгейл", "{box=dark}На маты" }, attack = { "Ещё раз", "{box=dark}{whisper}Не теряй бдительности" },
      hurt = { "{shape=love}Неплохо" }, win = { "{shape=love}{whisper}Вставай. Ещё раз" } },
    dr_wallwarden = { intro = { "{font=poster}Ты покойница, Сорренгейл!", "{shout}С ПАРАПЕТА ЕЁ!" },
      attack = { "{shout}СЛОМАЮ!", "Сломаю, как ветку" }, hurt = { "{shake}Ах ты...", "{shout}ТЫ ПОКОЙНИЦА!" },
      win = { "{shout}Одной меньше" } },
    dr_hoardkeeper = { intro = { "{big,font=old}Прочь от кладки" },
      attack = { "{shout}РРРА!" }, hurt = { "{font=old}Дерзкая" }, win = { "{font=old}Не трогай яйца" } },
    dr_stormdrake = { intro = { "{font=old}Ты? Всадница?", "{big,font=old}Посмотрим" },
      attack = { "{shout}РРРА!" }, hurt = { "{font=old}Хм. Дерзко" }, win = { "{font=old}Слабая. Как я и думала" } },
    dr_renegade = { intro = { "{box=dark}{whisper}Ты пахнешь молниями...", "{shape=ghost}Я знаю, кто ты" },
      attack = { "{whisper}Отдай силу" }, hurt = { "{shake}Охранные камни?!" },
      win = { "{whisper}Ещё один источник выпит" } },
    dr_bonedrake = { intro = { "{box=dark}{shout}ГРААААА!" },
      attack = { "{shout}РВАТЬ!" }, hurt = { "{shake}Ш-ш-ш!" }, win = { "{shout}ГРААА!" } },
    dr_dain = { intro = { "{shape=scroll}Ви, тебе здесь не место", "Дай коснуться твоего лица" },
      attack = { "Это для твоей же пользы", "{whisper}Я вижу, что ты помнишь" }, hurt = { "{shout}Я ПОДАМ РАПОРТ!" },
      win = { "{shape=scroll}Так и запишу" } },
    dr_oren = { intro = { "{box=dark}{whisper}Спокойной ночи, Сорренгейл", "{whisper}Слабым тут не место" },
      attack = { "{whisper}Ради Наварры" }, hurt = { "{shake}Ножи?!" }, win = { "{whisper}Одной меньше" } },
    dr_markham = { intro = { "{shape=scroll}Писари не пишут лишнего", "{font=old}Ты всегда задавала вопросы" },
      attack = { "{whisper}Забудь, что прочитала" }, hurt = { "Этого нет в хрониках" },
      win = { "{shape=scroll}Внесите в список погибших" } },
    dr_melgren = { intro = { "{font=old}Я знал исход заранее", "{box=dark}Ты не та, кого я видел" },
      attack = { "{font=old}Предсказуемо" }, hurt = { "{shake}Этого я не видел" }, win = { "{font=old}Как я и предвидел" } },
    dr_orange = { intro = { "{shake,toxic}Тсс-с-с..." },
      attack = { "{shout}РРА!", "{toxic}Тсс-сык!" }, hurt = { "{shake}Ш-ш-ш!" }, win = { "{big,font=old}Не та" } },
    dr_clubtail = { intro = { "{big,font=old}Ещё одна. Мелкая" },
      attack = { "{shout}БУМ!" }, hurt = { "{font=old}Хм" }, win = { "{big,font=old}Следующий" } },
    dr_valeelder = { intro = { "{big,font=old}Долина не для тебя", "{font=old}Молодые, ко мне" },
      attack = { "{box=fire}{shape=fire}{shout}РРРОА!" }, hurt = { "{big,font=old}Дерзость" }, win = { "{font=old}Слабая кровь" } },
    dr_greysword = { intro = { "{ice}Хррр...", "{big,font=old}Высоко забралась" },
      attack = { "{box=ice}{shout}ХРРА!" }, hurt = { "{shake}Ррр!" }, win = { "{font=old}Холодно здесь" } },
    dr_bluefire = { intro = { "{box=dark}{shout}ГРААААХ!" },
      attack = { "{shout}ГРРА!", "{shake}Ш-ш-ш" }, hurt = { "{shake}Ш-ш-ш!" }, win = { "{shout}ГРААА!" } },
    dr_warlord = { intro = { "{box=dark}{whisper}Земля здесь сладкая", "{shape=ghost}Ученики, ко мне" },
      attack = { "{whisper}Отдай силу" }, hurt = { "{shake}Сплав?!" }, win = { "{whisper}Ещё один источник" } },
    dr_elderv = { intro = { "{box=dark}{whisper}Рессон уже наш", "{shape=ghost}{whisper,void}Я пил эту землю годами" },
      attack = { "{whisper}Я выпью и тебя" }, hurt = { "{shake}Молнии..." }, win = { "{whisper}Сухо" } },
    dr_wyvernflock = { intro = { "{box=dark}{shout}ГРААААХ!", "{shape=ghost}{big}Ш-ш-ш-ш" },
      attack = { "{shout}РВАТЬ!" }, hurt = { "{shake}Ш-ш-ш!" }, win = { "{shout}ГРААА!" } },
    dr_commandant = { intro = { "{font=old}Поговорим, кадет. В подвале", "{shape=scroll}Я читал рапорты" },
      attack = { "{box=blood}{shout}НА ДОПРОС!", "{whisper}Сознание — роскошь" }, hurt = { "{shake}Ты за это ответишь" },
      win = { "{shape=scroll}Запишите: кадет сломался" } },
    dr_elder = { intro = { "{box=fire}{shape=fire}{font=old}Не разочаруй меня" },
      see = { "{big}Хм-м-мф" }, attack = { "{box=fire}{shape=fire}{shout}НЕ ПЕРЕБИВАЙ!", "{font=old}Люди. Вечно вы..." },
      hurt = { "{big,font=old}Дерзость" }, win = { "{font=old}Слабо" } },
    dr_blightlord = { intro = { "{box=dark}{wave}Вайолет, милая, иди сюда", "{whisper}Я тебя нашла" },
      attack = { "{wave}Отдай силу по-хорошему", "{box=blood}{shout}ВЫПЬЮ!" }, hurt = { "{shake}Молнии..." },
      win = { "{wave,magic}Какая сила..." } },
  },

  room = {
    -- Утёс отбора
    { id = "dr_dummy", name = "Чучело Джека Барлоу", kind = "floor", w = 1, d = 1, rarity = "common", src = "dr_cliff", on = false },
    { id = "dr_weapon_rack", name = "Стойка кинжалов", kind = "floor", w = 2, d = 1, rarity = "common", src = "dr_cliff", on = false },
    { id = "dr_bunk", name = "Койка первокурсника", kind = "floor", w = 1, d = 2, rarity = "common", src = "dr_cliff", surface = 16, on = false },
    { id = "dr_banner", name = "Знамя Четвёртого крыла", kind = "wall", w = 1, d = 1, rarity = "common", src = "dr_cliff", high = true },
    { id = "dr_mat", name = "Мат для спаррингов", kind = "carpet", w = 2, d = 2, rarity = "common", src = "dr_cliff" },
    { id = "dr_rank_board", name = "Список погибших", kind = "wall", w = 1, d = 1, rarity = "rare", src = "dr_cliff" },
    { id = "dr_archive_shelf", name = "Стеллаж Архивов", kind = "floor", w = 2, d = 1, rarity = "rare", src = "dr_cliff", on = false },
    { id = "dr_bell", name = "Колокол Басгиата", kind = "floor", w = 2, d = 2, rarity = "gold", src = "dr_cliff", on = false },
    -- Долина драконов
    { id = "dr_saddle_stand", name = "Седло Тэйрна", kind = "floor", w = 1, d = 1, rarity = "common", src = "dr_vale", on = false },
    { id = "dr_scale_frame", name = "Чешуйка Сгаэль", kind = "wall", w = 1, d = 1, rarity = "common", src = "dr_vale" },
    { id = "dr_eggshell", name = "Скорлупа Андарны", kind = "small", w = 1, d = 1, rarity = "common", src = "dr_vale" },
    { id = "dr_flight_map", name = "Карта Наварры", kind = "wall", w = 1, d = 1, rarity = "common", src = "dr_vale" },
    { id = "dr_bone_stool", name = "Табурет из овечьих костей", kind = "floor", w = 1, d = 1, rarity = "common", src = "dr_vale", surface = 26 },
    { id = "dr_nest_rug", name = "Ковёр-гнездо Долины", kind = "carpet", w = 3, d = 3, rarity = "rare", src = "dr_vale", oneSide = true },
    { id = "dr_signal_lamp", name = "Фонарь лётного поля", kind = "floor", w = 1, d = 1, rarity = "rare", src = "dr_vale", on = false },
    { id = "dr_sleeping_dragon", name = "Спящий Тэйрн", kind = "floor", w = 3, d = 2, rarity = "gold", src = "dr_vale", on = false },
    -- Пограничная застава
    { id = "dr_map_table", name = "Стол в Аретии", kind = "floor", w = 2, d = 2, rarity = "common", src = "dr_border", surface = 28, on = false },
    { id = "dr_arrow_barrel", name = "Бочка болтов", kind = "floor", w = 1, d = 1, rarity = "common", src = "dr_border", surface = 22 },
    { id = "dr_border_flag", name = "Флаг Тиррендора", kind = "wall", w = 1, d = 1, rarity = "common", src = "dr_border", high = true },
    { id = "dr_ward_pebble", name = "Обломок охранного камня", kind = "small", w = 1, d = 1, rarity = "common", src = "dr_border" },
    { id = "dr_bedroll", name = "Скатка из Рессона", kind = "floor", w = 1, d = 1, rarity = "common", src = "dr_border" },
    { id = "dr_ward_stone", name = "Охранный камень Аретии", kind = "floor", w = 1, d = 1, rarity = "rare", src = "dr_border", on = false },
    { id = "dr_staff_trophy", name = "Посох венина", kind = "wall", w = 1, d = 1, rarity = "rare", src = "dr_border" },
    { id = "dr_bone_skull", name = "Череп виверны", kind = "floor", w = 2, d = 2, rarity = "gold", src = "dr_border" },
  },
}
