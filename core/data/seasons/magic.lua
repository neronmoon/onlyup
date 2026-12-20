-- Сезон «Хогвартс» (docs/seasons/magic.md, канон — docs/seasons/magic-canon.md): по книгам о Гарри Поттере (перевод РОСМЭН).
-- Три башни: Библиотека Хогвартса (книги из Запретной секции и Страх), Теплицы и Запретный лес (Прыгающие луковицы),
-- Коридоры Хогвартса (движущиеся лестницы). Только версия friends. Lua 5.1, без require и love.*.

-- числа механик (для подбора баланса)
local K = {
  tomeMana = 4,       -- мана от книги из Запретной секции
  tomeHaunt = 3,      -- Страх от книги (с 5-й глубины +1)
  seedHeal = 2,       -- лечение Прыгающей луковицы
  rootHeal = 5,       -- лечение Мандрагоры (+ глубина/2)
  stairPeriod = 3,    -- каждые сколько ходов поворачиваются лестницы
}

local HAUNT_COLOR = { 0.62, 0.40, 0.85 }

-- Страх (mg_haunt): удары монстров и боссов сильнее на 1, бой с монстром (шаг на него) тоже
local function hauntHook(s, ctx, n, G)
  if (ctx.src == "enemy" or ctx.src == "boss" or ctx.src == "step") and ctx.amount > 0 and (s.hero.st.mg_haunt or 0) > 0
     and G.mod(s, "hauntWard") <= 0 then
    ctx.amount = ctx.amount + 1
  end
end

-- карты, на место которых можно что-то положить (не монстры, не сундуки, не предметы)
local SOFT = { path = true, trace = true, gold = true, toxin = true, mana = true, shield = true, potion = true, blade = true }
local function softCells(s, r1, r2, G, avoidSeed)
  local cells = {}
  for r = r1, r2 do
    if s.board[r] and G.beforeBoss(s, r) then
      for c = 1, 3 do
        local cd = s.board[r][c]
        if SOFT[cd.kind] and not (avoidSeed and cd.kind == "trace" and cd.id == "mg_seed") then cells[#cells + 1] = { r, c } end
      end
    end
  end
  return cells
end

-- ряд, где стоит видимый босс (или nil)
local function bossRow(s, G)
  for r = 1, G.visibleRows(s) do
    if s.board[r][1].kind == "boss" then return r end
  end
end

-- Движущиеся лестницы: дальние ряды (2 и дальше) сдвигаются на колонку вправо, правая карта — в левую колонку
local function rotateStairs(s, G)
  local vr = G.visibleRows(s)
  local moved = false
  for r = 2, vr do
    local row = s.board[r]
    local fixed = false
    for c = 1, 3 do
      local k = row[c].kind
      if k == "boss" or k == "shrine" then fixed = true end
    end
    if not fixed and G.beforeBoss(s, r) then
      local a, b, c3 = row[1], row[2], row[3]
      s.board[r] = { c3, a, b }
      for c = 1, 3 do
        local cd = s.board[r][c]
        cd.lx = c
        if G.fitZone then G.fitZone(cd, c) end
      end
      moved = true
    end
  end
  if moved then G.emit(s, { t = "shuffle" }) end
  G.note(s, "Лестницы опять поехали!", { color = { 0.6, 0.8, 1 }, sound = "whoosh" })
  G.fire(s, "mg_onStairs", {})
end

-- Луковица, которую не сорвали, прорастает Бубонтюбером в следующем ряду
local function sproutBramble(s, col, G)
  if not G.beforeBoss(s, 2) then return end
  local row = s.board[2]
  local target
  if SOFT[row[col].kind] then target = col
  else
    local opts = {}
    for c = 1, 3 do if SOFT[row[c].kind] then opts[#opts + 1] = c end end
    if #opts == 0 then return end
    target = G.RNG.pick(s.rng, opts)
  end
  local v = math.max(1, 1 + math.floor(s.level.depth / 2) + G.mod(s, "enemyPlus") + G.mod(s, "brambleUp"))
  G.setCard(s, 2, target, { kind = "enemy", id = "mg_bramble", v = v, zone = "front" })
  G.note(s, "Луковица проросла Бубонтюбером", { row = 2, col = target, color = { 0.4, 0.8, 0.4 } })
end

local function powerTarget(s, G)
  local best
  G.forVisibleEnemies(s, function(e, r, c) if not best or e.v > best.v then best = { r = r, c = c, v = e.v } end end)
  for r = 1, G.visibleRows(s) do
    local b = s.board[r][1]
    if b.kind == "boss" and b.v > 0 and (not best or b.v > best.v) then best = { r = r, c = 1, v = b.v } end
  end
  return best
end

return {
  id = "magic",
  season = {
    name = "Хогвартс",
    about = "Ты волшебник, Гарри! Библиотека, теплицы и Запретный лес, коридоры замка. Набор «Отряд Дамблдора» и вещи для Комнаты.",
    levels = { "mg_library", "mg_greenhouse", "mg_halls" },
    shrine = { name = "Совятня", bg = { { 0.14, 0.10, 0.06 }, { 0.40, 0.30, 0.16 } } },
    sprite = "mg_owl",
    bg = { { 0.08, 0.08, 0.18 }, { 0.24, 0.20, 0.42 } },
    fx = "sparks",
    gifts = false,
    -- Страх встречается во всех трёх башнях
    hooks = {
      beforeDamage = hauntHook,
      -- Беллатриса Лестрейндж и Амбридж: каждое умение героя ранит героя на 2
      onPowerUse = function(s, ctx, n, G)
        local r = bossRow(s, G)
        local b = r and s.board[r][1]
        if b and b.trait == "mg_riposte" and b.v > 0 then
          G.damageHero(s, 2, "boss")
          G.note(s, b.id == "mg_b_umbridge" and "Колдовать запрещено!" or "Чары отбиты!", { sound = "deny", color = { 0.6, 0.85, 1 } })
        end
      end,
    },
  },

  levels = {
    mg_library = { name = "Библиотека Хогвартса", short = "Библиотека", floors = 10, ease = true, diffs = true,
      biomes = { "mg_stacks", "mg_reading", "mg_archive", "mg_inkworks" }, final = "mg_keeper",
      about = "Кричащие книги из Запретной секции дают 4 маны, но нагоняют Страх: монстры бьют на 1 сильнее, и в бою тоже.",
      cards = { mg_tome = 3 },
    },
    mg_greenhouse = { name = "Теплицы и Запретный лес", short = "Запретный лес", floors = 10, ease = true, diffs = true,
      biomes = { "mg_beds", "mg_dome", "mg_thorns", "mg_darkwood" }, final = "mg_rootking",
      about = "Растения роняют Прыгающие луковицы. Сорви — +2 здоровья; пройдёшь мимо — впереди вырастет Бубонтюбер. Мандрагора лечит, но орёт на весь лес.",
      cards = { mg_root = 3 },
      hooks = {
        onLevelStart = function(s, ctx, n, G) s.flags.mg_seedCols = nil; s.flags.mg_seedPicked = nil end,
        onTurnEnd = function(s, ctx, n, G)
          -- Семена, что лежали перед героем на прошлом ходу и не сорваны, прорастают
          local cols = s.flags.mg_seedCols
          if cols then
            for _, c in ipairs(cols) do
              if not (s.flags.mg_seedPicked and c == s.hero.col) then sproutBramble(s, c, G) end
            end
          end
          s.flags.mg_seedPicked = nil
          local now
          for c = 1, 3 do
            local cd = s.board[1][c]
            if cd.kind == "trace" and cd.id == "mg_seed" then now = now or {}; now[#now + 1] = c end
          end
          s.flags.mg_seedCols = now
        end,
      },
      -- бот: луковица перед героем — будущий побег
      botEval = function(s, G)
        local n = 0
        for c = 1, 3 do
          local cd = s.board[1][c]
          if cd.kind == "trace" and cd.id == "mg_seed" then n = n + 1 end
        end
        return -2 * n
      end,
    },
    mg_halls = { name = "Коридоры Хогвартса", short = "Коридоры", floors = 10, ease = true, diffs = true,
      biomes = { "mg_stairs", "mg_gallery", "mg_duel", "mg_spire" }, final = "mg_darkmaster",
      about = "Лестницы в Хогвартсе любят меняться: каждый 3-й ход дальние ряды сдвигаются на колонку вправо. Движущаяся лестница поворачивает их сразу.",
      cards = { mg_lever = 2.5 },
      hooks = {
        onLevelStart = function(s, ctx, n, G) s.flags.mg_stair = 0 end,
        onTurnEnd = function(s, ctx, n, G)
          s.flags.mg_stair = (s.flags.mg_stair or 0) + 1
          local period = K.stairPeriod + G.mod(s, "stairSlow")
          if s.flags.mg_stair >= period then
            s.flags.mg_stair = 0
            rotateStairs(s, G)
          elseif s.flags.mg_stair == period - 1 then
            G.note(s, "Лестницы скрипят: поедут после шага", { color = { 0.6, 0.8, 1 } })
          end
        end,
      },
    },
  },

  biomes = {
    -- Библиотека Хогвартса
    { id = "mg_stacks", name = "Стеллажи мадам Пинс", pool = { "mg_mimicbook", "mg_inkling", "mg_ghost", "mg_gargoyle", "mg_book", "mg_baron", "mg_diary" },
      bosses = { "mg_archivist", "mg_b_monsterbook" }, bg = { { 0.16, 0.11, 0.08 }, { 0.36, 0.24, 0.14 } } },
    { id = "mg_reading", name = "Читальный зал", pool = { "mg_acolyte", "mg_gargoyle", "mg_inkling", "mg_quill", "mg_ghost", "mg_baron", "mg_diary" },
      bosses = { "mg_b_riddle" }, bg = { { 0.18, 0.14, 0.08 }, { 0.46, 0.34, 0.16 } } },
    { id = "mg_inkworks", name = "Кабинет Локонса", pool = { "mg_inkling", "mg_quill", "mg_mimicbook", "mg_book", "mg_acolyte", "mg_diary", "mg_portrait" },
      bosses = { "mg_b_pixies" }, bg = { { 0.08, 0.07, 0.18 }, { 0.20, 0.16, 0.40 } } },
    { id = "mg_archive", name = "Запретная секция", pool = { "mg_diary", "mg_gargoyle", "mg_baron", "mg_inkling", "mg_acolyte", "mg_ghost", "mg_mimicbook" },
      bosses = { "mg_b_screamer", "mg_b_darkarts" }, bg = { { 0.10, 0.10, 0.12 }, { 0.26, 0.24, 0.30 } } },
    -- Теплицы и Запретный лес
    { id = "mg_beds", name = "Теплица номер один", pool = { "mg_vine", "mg_pod", "mg_toad", "mg_bookworm", "mg_bramble", "mg_skrewt", "mg_niffler" },
      bosses = { "mg_b_snare" }, bg = { { 0.08, 0.16, 0.08 }, { 0.22, 0.38, 0.16 } } },
    { id = "mg_dome", name = "Теплица номер три", pool = { "mg_pod", "mg_vine", "mg_bramble", "mg_toad", "mg_wisp", "mg_skrewt", "mg_spider" },
      bosses = { "mg_b_tentacula" }, bg = { { 0.06, 0.18, 0.18 }, { 0.18, 0.44, 0.40 } } },
    { id = "mg_thorns", name = "Опушка у хижины Хагрида", pool = { "mg_vine", "mg_wisp", "mg_wolf", "mg_toad", "mg_bramble", "mg_niffler", "mg_skrewt" },
      bosses = { "mg_strangler", "mg_b_skrewt" }, bg = { { 0.10, 0.12, 0.06 }, { 0.28, 0.30, 0.12 } } },
    { id = "mg_darkwood", name = "Запретный лес", pool = { "mg_wolf", "mg_wisp", "mg_pod", "mg_bellatrix", "mg_acolyte", "mg_spider", "mg_niffler" },
      bosses = { "mg_packlord", "mg_b_quirrell" }, bg = { { 0.04, 0.08, 0.10 }, { 0.12, 0.22, 0.26 } } },
    -- Коридоры Хогвартса
    { id = "mg_stairs", name = "Движущиеся лестницы", pool = { "mg_armor", "mg_ghost", "mg_gargoyle", "mg_inkling", "mg_portrait", "mg_bludger", "mg_umbridge" },
      bosses = { "mg_stoneguard" }, bg = { { 0.12, 0.12, 0.18 }, { 0.30, 0.30, 0.42 } } },
    { id = "mg_gallery", name = "Коридор Полной Дамы", pool = { "mg_portrait", "mg_ghost", "mg_gargoyle", "mg_armor", "mg_inkling", "mg_bludger", "mg_umbridge" },
      bosses = { "mg_bookgolem", "mg_b_basilisk" }, bg = { { 0.20, 0.08, 0.10 }, { 0.44, 0.18, 0.20 } } },
    { id = "mg_duel", name = "Класс защиты", pool = { "mg_acolyte", "mg_wisp", "mg_armor", "mg_inkling", "mg_umbridge", "mg_shusher", "mg_duelist" },
      bosses = { "mg_b_umbridge", "mg_b_crouch" }, bg = { { 0.10, 0.12, 0.20 }, { 0.24, 0.34, 0.52 } } },
    { id = "mg_spire", name = "Большой зал", pool = { "mg_ghost", "mg_inkling", "mg_armor", "mg_spider", "mg_gargoyle", "mg_duelist", "mg_bellatrix" },
      bosses = { "mg_phantom" }, bg = { { 0.08, 0.04, 0.12 }, { 0.26, 0.10, 0.32 } } },
  },

  enemies = {
    mg_book = { name = "Корнуэльский пикси", zone = "fan", bonus = 0, leaves = "mg_ink",
      desc = "Шустрый вредитель:\nбьёт с налёта, обливает чернилами" },
    mg_inkling = { name = "Полтергейст", zone = "front", leaves = "mg_ink",
      desc = "Швыряется чернильницами.\nПрогнанный умением, клинком или\nпредметом — роняет зелье маны 2",
      onKilled = function(s, card, info, G)
        if info.by == "effect" and info.row and G.beforeBoss(s, info.row) then
          G.setCard(s, info.row, info.col, { kind = "mana", v = 2 })
        end
      end },
    mg_shusher = { name = "Дементор", zone = "fan", status = "powerless", late = true, leaves = "seal",
      desc = "Высасывает радость: удар лишает\nсил на умения" },
    mg_bookworm = { name = "Флоббер-червь", zone = "passive", bonus = 1,
      desc = "Скучнейшее существо на свете.\nПобеда даёт +2 маны",
      onKilled = function(s, card, info, G) G.addMana(s, 2, "mg_bookworm") end },
    mg_gargoyle = { name = "Горгулья", zone = "front", bonus = 2, desc = "Каменная и крепкая:\nбьёт прямо перед собой" },
    mg_mimicbook = { name = "Чудовищная книга", zone = "passive", bonus = 2, reward = "maxhp",
      desc = "Кусается, пока не погладишь\nпо корешку.\nПобеда даёт +1 к макс. здоровью" },
    mg_quill = { name = "Прытко Пишущее Перо", zone = "passive", late = true,
      desc = "Каждые 2 хода приукрашивает\n слабейшего видимого\nмонстра +1 (до +2)",
      onTurn = function(s, card, r, c, G)
        if s.turn % 2 ~= 0 then return end
        local best, br, bc
        G.forVisibleEnemies(s, function(e, er, ec)
          if e ~= card and (not best or e.v < best.v) then best, br, bc = e, er, ec end
        end)
        if best then
          best.qbase = best.qbase or best.v
          if best.v < best.qbase + 2 then
            best.v = best.v + 1
            G.emit(s, { t = "ebuff", row = br, col = bc, n = 1 })
          end
        end
      end },
    mg_ghost = { name = "Привидение", zone = "fan", bonus = 0,
      desc = "Бесплотное: бой с ним стоит\nполовину его силы",
      onStep = function(s, card, col, G) return math.ceil(card.v / 2) end },
    mg_vine = { name = "Дьявольские силки", zone = "front", leaves = "mg_seed",
      desc = "Любят тьму и сырость.\nОставляет Прыгающую луковицу" },
    mg_pod = { name = "Ядовитая тентакула", zone = "fan", bonus = -1, status = "poison", leaves = "mg_seed",
      desc = "Ядовитые щупальца из третьей теплицы.\nОставляет Прыгающую луковицу" },
    mg_bramble = { name = "Бубонтюбер", zone = "front", bonus = -1, desc = "Вырастает из несорванной луковицы" },
    mg_toad = { name = "Мимбулус мимблетония", zone = "passive", bonus = 1, status = "poison",
      desc = "Тронешь — обдаст вонючим соком:\nЯд" },
    mg_wisp = { name = "Хинкипанк", zone = "fan", bonus = -1, leaves = "mg_cinder",
      desc = "Заманивает фонарём в топь: может\nпоменяться местами с соседней картой",
      onTurn = function(s, card, r, c, G)
        if r < 2 or not G.RNG.chance(s.rng, 0.5) then return end
        local opts = {}
        for _, nc in ipairs({ c - 1, c + 1 }) do
          local o = s.board[r][nc]
          if o and o.kind ~= "enemy" and o.kind ~= "boss" and o.kind ~= "none" and o.kind ~= "shrine" and o.kind ~= "path" then
            opts[#opts + 1] = nc
          end
        end
        if #opts == 0 then return end
        local nc = G.RNG.pick(s.rng, opts)
        local other = s.board[r][nc]
        s.board[r][nc], s.board[r][c] = card, other
        card.lx, other.lx = nc, c
        G.emit(s, { t = "shuffle" })
      end },
    mg_wolf = { name = "Оборотень", zone = "front", grow = true, late = true, leaves = "bones",
      desc = "Без волчьего противоядия\nв полнолуние теряет разум" },
    mg_armor = { name = "Ожившие доспехи", zone = "passive", bonus = 2,
      desc = "Латы из коридора, ожившие по заклинанию.\nПобеда шагом даёт +2 к броне",
      onKilled = function(s, card, info, G) if info.by == "step" then G.addArmor(s, 2, "mg_armor") end end },
    mg_portrait = { name = "Рыцарь с картины", zone = "passive", bonus = 1,
      desc = "Лезет из рамы в бой.\nПобеда даёт 3 золота",
      onKilled = function(s, card, info, G) G.addGold(s, 3, "mg_portrait") end },
    mg_duelist = { name = "Пожиратель смерти", zone = "fan", mirror = true, late = true, leaves = "mg_rune",
      desc = "Ставит Протего. Оставляет Тёмную метку" },
    mg_acolyte = { name = "Боггарт", zone = "fan", status = "mg_haunt", leaves = "mg_rune",
      desc = "Принимает облик того, чего боишься:\nнагоняет Страх" },
    -- Библиотека: ещё трое
    mg_diary = { name = "Проклятая книга", zone = "fan", burn = 1, bonus = -1, late = true, leaves = "mg_ink",
      desc = "Тянет силы из того, кто читает:\nудар сжигает ману" },
    mg_baron = { name = "Призрак в цепях", zone = "front", twice = true, late = true,
      desc = "Бьёт дважды,\nкаждый раз вполсилы" },
    mg_basilisk = { name = "Василиск", zone = "passive", grow = true, late = true,
      desc = "Царь змей. Сам не нападает,\nно тянуть с ним опасно" },
    -- Теплицы и Запретный лес: ещё трое
    mg_spider = { name = "Акромантул", zone = "frontleft", status = "poison",
      desc = "Ядовитые жвала достают\nпрямо и наискосок" },
    mg_skrewt = { name = "Соплохвостый скрут", zone = "front", bonus = -1, leaves = "fire",
      desc = "Жалит, а хвост взрывается\n — после удара остаётся пламя" },
    mg_niffler = { name = "Нюхлер", zone = "front", steal = true, late = true,
      desc = "Тащит всё блестящее" },
    -- Коридоры Хогвартса: ещё трое
    mg_umbridge = { name = "Красный колпак", zone = "fan", status = "powerless", late = true, leaves = "seal",
      desc = "Бьёт дубинкой по голове:\nудар лишает сил на умения" },
    mg_bludger = { name = "Бешеный бладжер", zone = "front", bonus = -2,
      desc = "Каждый ход сдвигается\nна колонку ближе к герою",
      onTurn = function(s, card, r, c, G)
        if r < 2 then return end
        local hc = s.hero.col
        if hc == c then return end
        local nc = c + (hc > c and 1 or -1)
        local o = s.board[r][nc]
        if not o or o.kind == "enemy" or o.kind == "boss" or o.kind == "none" or o.kind == "shrine" or o.kind == "path" then return end
        s.board[r][nc], s.board[r][c] = card, o
        card.lx, o.lx = nc, c
        G.emit(s, { t = "shuffle" })
      end },
    mg_bellatrix = { name = "Великан", zone = "fan", grow = true, late = true, bonus = -1, leaves = "mg_rune",
      desc = "Чем дольше бой,\nтем он злее" },
  },

  bosses = {
    { id = "mg_bookgolem", name = "Горный тролль", trait = "pierce", desc = "Дубина: половина удара\nпроходит сквозь броню" },
    { id = "mg_archivist", name = "Аргус Филч", trait = "mg_hush", desc = "Пока виден, конфискует 1 ману\nкаждый ход. С ним миссис Норрис" },
    { id = "mg_strangler", name = "Гремучая ива", trait = "mg_sow", desc = "Пока видна, каждые 2 хода стряхивает\nПрыгающую луковицу впереди" },
    { id = "mg_packlord", name = "Фенрир Сивый", trait = "summon", minion = "mg_wolf", desc = "Пока виден, зовёт оборотней" },
    { id = "mg_stoneguard", name = "Пушок", trait = "melt", desc = "Трёхголовый пёс. Пока виден,\nгрызёт броню героя: −1 за ход" },
    { id = "mg_phantom", name = "Беллатриса Лестрейндж", trait = "mg_riposte", desc = "Отбивает чары. Пока видна, каждое\nумение героя ранит героя на 2" },
    -- Библиотека
    { id = "mg_b_monsterbook", name = "Книга о чудовищах", trait = "pierce", bonus = -1, desc = "Кусается: половина удара\nпроходит сквозь броню" },
    { id = "mg_b_riddle", name = "Том Реддл", trait = "grow", bonus = -2, desc = "Пока виден, его сила\nрастёт каждый ход" },
    { id = "mg_b_screamer", name = "Кричащая книга", trait = "mg_scream", desc = "Пока видна, каждые 3 хода кричит:\nвсе видимые монстры +1" },
    { id = "mg_b_darkarts", name = "Тайны тёмных искусств", trait = "venom", bonus = -1, desc = "Атака по ней отравляет героя" },
    { id = "mg_b_pixies", name = "Стая пикси", trait = "summon", minion = "mg_book", desc = "Пока видна, выпускает пикси" },
    -- Теплицы и Запретный лес
    { id = "mg_b_snare", name = "Гнездо силков", trait = "summon", minion = "mg_vine", desc = "Пока видно, пускает новые побеги" },
    { id = "mg_b_tentacula", name = "Старая тентакула", trait = "venom", desc = "Атака по ней отравляет героя" },
    { id = "mg_b_skrewt", name = "Взрослый соплохвост", trait = "pierce", desc = "Панцирь и жало: половина удара\nпроходит сквозь броню" },
    { id = "mg_b_quirrell", name = "Квиррелл", trait = "grow", desc = "Пьёт кровь единорога: пока виден,\nсила растёт каждый ход" },
    -- Коридоры Хогвартса
    { id = "mg_b_basilisk", name = "Василиск", trait = "grow", bonus = -1, desc = "Пока виден, его сила\nрастёт каждый ход" },
    { id = "mg_b_umbridge", name = "Долорес Амбридж", trait = "mg_riposte", desc = "Колдовать запрещено. Пока видна,\nкаждое умение героя ранит героя на 2" },
    { id = "mg_b_crouch", name = "Барти Крауч-младший", trait = "pierce", desc = "Половина удара\nпроходит сквозь броню" },
    { id = "mg_keeper", name = "Златопуст Локонс", trait = "mg_pages", final = true, bonus = 3,
      desc = "Пока виден, каждые 2 хода выпускает\nкорнуэльского пикси впереди" },
    { id = "mg_rootking", name = "Арагог", trait = "mg_scream", final = true, bonus = 2,
      desc = "Пока виден, каждые 3 хода зовёт детей:\nвсе видимые монстры +1" },
    { id = "mg_darkmaster", name = "Лорд Волан-де-Морт", trait = "mg_shadow", final = true, bonus = 3,
      desc = "Тот-Кого-Нельзя-Называть. Пока виден,\nнагоняет Страх +1 за ход, а каждые\n3 хода его сила +1" },
  },

  traits = {
    mg_hush = { turn = function(s, boss, r, G)
      if s.hero.mana > 0 then G.loseMana(s, 1, "boss") end end },
    mg_sow = { turn = function(s, boss, r, G)
      if s.turn % 2 ~= 0 then return end
      local cells = softCells(s, 2, r - 1, G, true)
      if #cells == 0 then return end
      local cell = G.RNG.pick(s.rng, cells)
      G.setCard(s, cell[1], cell[2], { kind = "trace", id = "mg_seed", v = 0 }) end },
    mg_riposte = {}, -- действие — в хуке сезона onPowerUse
    mg_pages = { turn = function(s, boss, r, G)
      if s.turn % 2 ~= 0 then return end
      local cells = softCells(s, 2, r - 1, G, false)
      if #cells == 0 then return end
      local cell = G.RNG.pick(s.rng, cells)
      G.setCard(s, cell[1], cell[2], { kind = "enemy", id = "mg_book", v = 1 + math.floor(s.level.depth / 2), zone = "fan" }) end },
    mg_scream = { turn = function(s, boss, r, G)
      if s.turn % 3 ~= 0 or G.mod(s, "rootMuffle") > 0 then return end
      local any = false
      G.forVisibleEnemies(s, function(e, er, ec) e.v = e.v + 1; any = true; G.emit(s, { t = "ebuff", row = er, col = ec, n = 1 }) end)
      if any then G.note(s, "Ешьте их, дети мои! Монстры +1", { sound = "deny", color = { 0.9, 0.4, 0.3 } }) end end },
    mg_shadow = { turn = function(s, boss, r, G)
      G.addStatus(s, "mg_haunt", 1)
      if s.turn % 3 == 0 then
        boss.v = boss.v + 1
        G.emit(s, { t = "ebuff", row = r, col = 2, n = 1, boss = true })
      end end },
  },

  traces = {
    mg_ink = { name = "Чернильная клякса", fx = "blind", v = 2, desc = "Чернила в глаза: Слепота +2", harmful = true },
    mg_cinder = { name = "Фонарь хинкипанка", fx = "dmg", v = 2, desc = "Разбитый фонарь жжётся: 2 урона", harmful = true },
    mg_rune = { name = "Тёмная метка", fx = "mg_haunt", v = 2, desc = "Страх +2: монстры бьют на 1 сильнее", harmful = true },
    mg_seed = { name = "Прыгающая луковица", v = 0, harmful = false,
      desc = "Наступи — сорвёшь: +2 здоровья.\nНе сорвёшь — в следующем ряду\nвырастет Бубонтюбер",
      apply = function(s, card, G)
        G.heal(s, K.seedHeal + G.mod(s, "seedHeal"), "mg_seed")
        if G.mod(s, "seedMana") > 0 then G.addMana(s, G.mod(s, "seedMana"), "mg_seed") end
        s.flags.mg_seedPicked = true
        G.fire(s, "mg_onSeed", { card = card })
      end },
  },

  cards = {
    mg_tome = { name = "Книга из Запретной секции", cat = "find",
      desc = function(card) return "+" .. K.tomeMana .. " маны\nНо книга кричит — Страх +" .. (card.v or 2) .. ":\nмонстры бьют на 1 сильнее" end,
      make = function(s, G) return { kind = "mg_tome", v = K.tomeHaunt + ((s.level.depth >= 5) and 1 or 0) } end,
      apply = function(s, card, col, G)
        G.addMana(s, K.tomeMana + G.mod(s, "tomeMana"), "mg_tome")
        G.addStatus(s, "mg_haunt", card.v)
        s.flags.mg_tomes = (s.flags.mg_tomes or 0) + 1
        G.fire(s, "mg_onTome", { card = card })
      end },
    mg_root = { name = "Мандрагора", cat = "supply",
      desc = function(card) return "+" .. (card.v or 5) .. " здоровья\nНо крик: все видимые монстры +1" end,
      make = function(s, G) return { kind = "mg_root", v = K.rootHeal + math.floor(s.level.depth / 2) } end,
      apply = function(s, card, col, G)
        G.heal(s, card.v + G.mod(s, "rootHeal"), "mg_root")
        if G.mod(s, "rootMuffle") <= 0 then
          local any = false
          G.forVisibleEnemies(s, function(e, r, c) e.v = e.v + 1; any = true; G.emit(s, { t = "ebuff", row = r, col = c, n = 1 }) end)
          if any then G.note(s, "Мандрагора орёт! Монстры +1", { color = { 0.9, 0.4, 0.3 }, sound = "deny" }) end
        end
      end },
    mg_lever = { name = "Движущаяся лестница", cat = "find",
      desc = function(card) return "Лестницы сразу поворачиваются:\nдальние ряды — на колонку вправо.\nОтсчёт начинается заново" end,
      make = function(s, G) return { kind = "mg_lever", v = 0 } end,
      apply = function(s, card, col, G) rotateStairs(s, G); s.flags.mg_stair = -1 end },
  },

  statuses = {
    mg_haunt = { name = "Страх", good = false, color = HAUNT_COLOR, bot = -1.2, shape = "ring",
      desc = "Страх: монстры бьют на 1 сильнее, и в бою тоже. Слабеет на 1 за ход" },
  },

  items = {
    mg_wand = { name = "Палочка от Олливандера", rarity = "common", set = "mg_set", icon = "mg_i_wand",
      desc = "Палочка выбирает волшебника.\nПервое умение на этаже\nдаёт +3 к броне",
      hooks = { onPowerUse = function(s, ctx, n, G)
        if s.flags.mg_wand ~= s.level.idx then s.flags.mg_wand = s.level.idx; G.addArmor(s, 3 * n, "mg_wand") end end } },
    mg_inkpot = { name = "Порошок мгновенной тьмы", rarity = "common", set = "mg_set", icon = "mg_i_inkpot",
      desc = "Товар из магазина Уизли.\nСлепота проходит на 1 быстрее\nПри Слепоте +2 маны", mods = { blindDecay = 1 },
      hooks = { onStatusGained = function(s, ctx, n, G) if ctx.status == "blind" then G.addMana(s, 2 * n, "mg_inkpot") end end } },
    mg_feather = { name = "Перо Букли", rarity = "common", set = "mg_set", icon = "mg_i_feather",
      desc = "В начале этажа\n+1 маны и +3 золота",
      hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, n, "mg_feather"); G.addGold(s, 3 * n, "mg_feather") end } },
    mg_vial = { name = "Бодроперцовое зелье", rarity = "rare", set = "mg_set", icon = "mg_i_vial",
      desc = "Зелья здоровья\nдают +2 маны",
      hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "potion" then G.addMana(s, 2 * n, "mg_vial") end end } },
    mg_robe = { name = "Мантия-невидимка", rarity = "rare", set = "mg_set", icon = "mg_i_robe",
      desc = "Дар Смерти. Пока маны 5 и больше,\nудары монстров слабее на 1",
      hooks = { beforeDamage = function(s, ctx, n, G)
        if ctx.src == "enemy" and s.hero.mana >= 5 and ctx.amount > 0 then ctx.amount = math.max(0, ctx.amount - n) end end } },
    mg_hourglass = { name = "Маховик времени", rarity = "rare", set = "mg_set", icon = "mg_i_hourglass",
      desc = "Каждый 5-й ход: +1 маны и +1 к броне",
      hooks = { onTurnEnd = function(s, ctx, n, G)
        if s.turn % 5 == 4 then G.addMana(s, n, "mg_hourglass"); G.addArmor(s, n, "mg_hourglass") end end } },
    mg_grimoire = { name = "Учебник Принца-полукровки", rarity = "epic", unique = true, set = "mg_set", icon = "mg_i_grimoire",
      desc = "Собственность Принца-полукровки.\nКаждое 3-е умение возвращает\nпотраченную ману",
      hooks = { onPowerUse = function(s, ctx, n, G)
        s.flags.mg_grim = (s.flags.mg_grim or 0) + 1
        if s.flags.mg_grim % 3 == 0 then G.addMana(s, G.powerCost(s), "mg_grimoire") end end } },
    mg_staff = { name = "Бузинная палочка", rarity = "legendary", unique = true, set = "mg_set", icon = "mg_i_staff",
      desc = "Дар Смерти, сильнейшая из палочек.\nКаждое умение ещё и наносит 3 урона\nсильнейшему видимому монстру или боссу",
      hooks = { onPowerUse = function(s, ctx, n, G)
        local best = powerTarget(s, G)
        if best then G.hitEnemy(s, best.r, best.c, 3 * n, "item") end end } },
    -- предметы башен
    mg_bookmark = { name = "Автограф Локонса", rarity = "common", set = "mg_set", icon = "mg_i_bookmark", level = "mg_library",
      desc = "Пропуск в Запретную секцию.\nКнига из Запретной секции\nдаёт на 2 маны больше и 1 к броне", mods = { tomeMana = 2 },
      hooks = { mg_onTome = function(s, ctx, n, G) G.addArmor(s, n, "mg_bookmark") end } },
    mg_glasses = { name = "Шоколадная лягушка", rarity = "rare", unique = true, set = "mg_set", icon = "mg_i_glasses", level = "mg_library",
      desc = "Помогает от страха. Страх\nне действует: вместо него +1 к броне", mods = { hauntWard = 1 },
      hooks = { onStatusGained = function(s, ctx, n, G)
        if ctx.status == "mg_haunt" then
          s.hero.st.mg_haunt = 0
          G.emit(s, { t = "status", status = "mg_haunt", n = 0, total = 0 })
          G.addArmor(s, 1, "mg_glasses")
        end end } },
    mg_shears = { name = "Драконий навоз", rarity = "common", set = "mg_set", icon = "mg_i_shears", level = "mg_greenhouse",
      desc = "Удобрение профессора Стебль.\nСорванная луковица лечит на 2 больше\nи даёт 1 маны", mods = { seedHeal = 2, seedMana = 1 } },
    mg_plugs = { name = "Наушники для мандрагор", rarity = "rare", unique = true, set = "mg_set", icon = "mg_i_plugs", level = "mg_greenhouse",
      desc = "Крик Мандрагоры и зов Арагога\nне слышны. Мандрагора лечит на 3 больше", mods = { rootMuffle = 1, rootHeal = 3 } },
    mg_banister = { name = "Шляпа-щит Уизли", rarity = "common", set = "mg_set", icon = "mg_i_banister", level = "mg_halls",
      desc = "Шляпа из магазина Уизли ставит щит.\n+1 к броне при каждом повороте лестниц",
      hooks = { mg_onStairs = function(s, ctx, n, G) G.addArmor(s, n, "mg_banister") end } },
    mg_hallmap = { name = "Карта Мародёров", rarity = "rare", unique = true, set = "mg_set", icon = "mg_i_hallmap", level = "mg_halls",
      desc = "Торжественно клянусь, что замышляю\nтолько шалость. Поворот лестниц —\n2 урона всем видимым монстрам",
      hooks = { mg_onStairs = function(s, ctx, n, G) G.damageVisibleEnemies(s, 2 * n, "item") end } },
    -- Дар Смерти и жидкая удача
    mg_stone = { name = "Воскрешающий камень", rarity = "legendary", unique = true, set = "mg_set", icon = "mg_i_stone",
      desc = "Дар Смерти. Один раз за забег вместо\nгибели — половина здоровья", mods = { secondWind = 1 } },
    mg_felix = { name = "Феликс Фелицис", rarity = "rare", unique = true, set = "mg_set", icon = "mg_i_felix",
      desc = "Жидкая удача: редкие и лучшие\nпредметы попадаются чаще.\nВ начале этажа +2 золота", mods = { rarityUp = 1 },
      hooks = { onLevelStart = function(s, ctx, n, G) G.addGold(s, 2 * n, "mg_felix") end } },
  },

  sets = { mg_set = { name = "Отряд Дамблдора", bonuses = {
    { need = 2, desc = "+1 маны от зелий маны и +1 маны в начале этажа", mods = { manaBonus = 1 },
      hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, 1, "set_mg") end } },
    { need = 4, desc = "Умение дешевле на 1; после умения +1 к броне", mods = { powerCost = -1 },
      hooks = { onPowerUse = function(s, ctx, n, G) G.addArmor(s, 1, "set_mg") end } },
  } } },

  room = {
    -- Библиотека Хогвартса
    { id = "mg_r_bookcase", name = "Шкаф Запретной секции", kind = "floor", w = 2, d = 1, rarity = "common", src = "mg_library", on = false },
    { id = "mg_r_lectern", name = "Пюпитр мадам Пинс", kind = "floor", w = 1, d = 1, rarity = "common", src = "mg_library" },
    { id = "mg_r_candles", name = "Парящие свечи Большого зала", kind = "small", w = 1, d = 1, rarity = "common", src = "mg_library" },
    { id = "mg_r_tomes", name = "Стопка книг Локонса", kind = "small", w = 1, d = 1, rarity = "common", src = "mg_library" },
    { id = "mg_r_ladder", name = "Библиотечная лесенка", kind = "floor", w = 1, d = 1, rarity = "common", src = "mg_library", on = false },
    { id = "mg_r_globe", name = "Школьный телескоп", kind = "floor", w = 1, d = 1, rarity = "rare", src = "mg_library" },
    { id = "mg_r_floatbooks", name = "Распределяющая шляпа на полке", kind = "wall", w = 1, d = 1, rarity = "rare", src = "mg_library", high = true },
    { id = "mg_r_chained", name = "Книга на цепи", kind = "floor", w = 1, d = 1, rarity = "gold", src = "mg_library" },
    -- Теплицы и Запретный лес
    { id = "mg_r_fern", name = "Прыгающие луковицы в кадке", kind = "floor", w = 1, d = 1, rarity = "common", src = "mg_greenhouse" },
    { id = "mg_r_seedbox", name = "Ящик с мандрагорами", kind = "floor", w = 2, d = 1, rarity = "common", src = "mg_greenhouse", surface = 14 },
    { id = "mg_r_wateringcan", name = "Лейка профессора Стебль", kind = "small", w = 1, d = 1, rarity = "common", src = "mg_greenhouse" },
    { id = "mg_r_glowshrooms", name = "Бубонтюберы в горшке", kind = "small", w = 1, d = 1, rarity = "common", src = "mg_greenhouse" },
    { id = "mg_r_mossrug", name = "Ковёр из Запретного леса", kind = "carpet", w = 3, d = 2, rarity = "common", src = "mg_greenhouse" },
    { id = "mg_r_terrarium", name = "Ящик с соплохвостами", kind = "floor", w = 1, d = 1, rarity = "rare", src = "mg_greenhouse", surface = 22 },
    { id = "mg_r_rootpot", name = "Горшок с мандрагорой", kind = "small", w = 1, d = 1, rarity = "rare", src = "mg_greenhouse" },
    { id = "mg_r_moontree", name = "Гремучая ива (саженец)", kind = "floor", w = 2, d = 2, rarity = "gold", src = "mg_greenhouse", on = false },
    -- Коридоры Хогвартса
    { id = "mg_r_armor", name = "Доспехи из коридора", kind = "floor", w = 1, d = 1, rarity = "common", src = "mg_halls", on = false },
    { id = "mg_r_portrait", name = "Портрет Полной Дамы", kind = "wall", w = 1, d = 1, rarity = "common", src = "mg_halls" },
    { id = "mg_r_banner", name = "Знамя Гриффиндора", kind = "wall", w = 1, d = 1, rarity = "common", src = "mg_halls", high = true },
    { id = "mg_r_cauldron", name = "Котёл с Оборотным зельем", kind = "floor", w = 1, d = 1, rarity = "common", src = "mg_halls" },
    { id = "mg_r_runner", name = "Дорожка Большого зала", kind = "carpet", w = 4, d = 1, rarity = "common", src = "mg_halls" },
    { id = "mg_r_hourglass", name = "Часы факультетских очков", kind = "small", w = 1, d = 1, rarity = "rare", src = "mg_halls" },
    { id = "mg_r_owlperch", name = "Букля на жёрдочке", kind = "floor", w = 1, d = 1, rarity = "rare", src = "mg_halls", back = true, on = false },
    { id = "mg_r_fireplace", name = "Камин для летучего пороха", kind = "floor", w = 2, d = 1, rarity = "gold", src = "mg_halls", on = false },
  },

  -- выкрики (client/barks.lua): цитаты и манера персонажей из книг (РОСМЭН); стили — см. client/barks.lua
  barks = {
    mg_book = {
      see = { "{shout,blue}ИИИ-ХИ-ХИ!", "{wave,blue,font=hand}Хи-хи-хи-хи!" },
      attack = { "{shake,blue}Хи-хи-хи!", "{wave,blue}Под потолок его!" },
      hurt = { "{shake}Ии-и!", "{shout,blue}ИИИИ!" },
    },
    mg_inkling = {
      see = { "{shout,orange}УЧЕНИКИ НЕ В ПОСТЕЛЯХ!", "{wave}Первокурснички!{/}" },
      attack = { "{wave}Лови чернильницу!", "{wave,orange}Ха-ха-ха-ха!" },
      hurt = { "{shake}Ой-ой-ой!", "{whisper}Ухожу, ухожу..." },
    },
    mg_shusher = {
      shape = "ghost", -- дементор
      see = { "{box=dark}{whisper}Ххх-х-х-х...", "{box=dark}{whisper,ice}Холод..." },
      attack = { "{box=dark}{whisper}Только не Гарри...", "{box=dark}{ice}Ххх-х!" },
    },
    mg_bookworm = {
      see = { "{gray}...", "{shape=drip}{gray}Шлёп..." },
      attack = { "{gray}Шлёп" },
    },
    mg_gargoyle = {
      see = { "{big,font=old}Пароль?" },
      attack = { "{font=old}Неверно", "{big,font=old}Пароль неверен" },
      hurt = { "{shake}Кр-р-рак" },
    },
    mg_mimicbook = {
      shape = "scroll",
      see = { "{shout,green}ГРРР!", "{shake}Шурх-шурх-шурх!" },
      attack = { "{shout}ХРЯСЬ!", "{shake}Ррр-шурх!" },
      hurt = { "{shake,green}Р-р-р-р!" },
    },
    mg_quill = {
      shape = "scroll", -- прыткопишущее перо
      see = { "{green}Пару слов для «Пророка»?", "{wave}Скрип-скрип-скрип..." },
      attack = { "«...в глазах — слёзы»", "«...одинокий и опасный»" },
      hurt = { "«...напал на прессу»" },
    },
    mg_ghost = {
      shape = "ghost",
      see = { "{wave,ice}У-у-у...{/}", "{whisper,ice}Кто здесь?" },
      attack = { "{shout,ice}У-У-У-У!", "{wave,ice}Уы-ы-ы-ы-ы..." },
      hurt = { "{shake,ice}Ы-ы-ы!" },
    },
    mg_vine = {
      see = { "{whisper,green}Расслабься...", "{wave,green}Ш-ш-шурх..." },
      attack = { "{whisper}Не дёргайся...", "{whisper,green}Тиш-ше..." },
      hurt = { "{shout,fire}СВЕТ!" },
    },
    mg_pod = {
      see = { "{shape=drip}{toxic}Ш-ш-ш..." },
      attack = { "{toxic}Ш-шлёп!", "{shake,toxic}Хвать!" },
    },
    mg_bramble = {
      attack = { "{shout,toxic}ПЛЮХ!" },
      hurt = { "{toxic}Хлюп", "{shape=drip}{toxic}Пш-ш-ш..." },
    },
    mg_toad = {
      see = { "{shape=drip}{toxic}Буль...", "{toxic}Пф-ф..." },
      attack = { "{shout,toxic}ПШШ!" },
      hurt = { "{shape=drip}{toxic}Хлюп" },
    },
    mg_wisp = {
      see = { "{shape=ghost}{wave,ice}Сюда...{/}", "{whisper}Иди на огонёк..." },
      attack = { "{whisper}Хи-хи...", "{wave,ice}Сюда-а... хи-хи..." },
    },
    mg_wolf = {
      see = { "{shout}АУУУУУ!", "{shake,blood}Р-р-р..." },
      attack = { "{shout,blood}ГРРАУ!" },
      hurt = { "{shout}РРРР!", "{shake}Ай-ау-у!" },
    },
    mg_armor = {
      see = { "{big,font=old}Стой! Кто идёт?" },
      attack = { "{gray}Лязг!", "{shake,gray}Лязг! Лязг! Лязг!" },
      hurt = { "{gray}Бдзынь!" },
    },
    mg_portrait = {
      see = { "{shout}К БОЮ, НЕГОДЯЙ!", "{font=old}Стой, мерзавец!" },
      attack = { "{font=old}Получай, презренный!", "{shout}ЗАЩИЩАЙСЯ!" },
      hurt = { "{font=old}Вернись, трус!", "{shake}Царапина! Пустяк!" },
    },
    mg_duelist = {
      see = { "{shape=ghost}{whisper,green}Морсмордре..." },
      attack = { "{shout,magic}КРУЦИО!", "{blue}Протего!" },
      hurt = { "{whisper}Тёмный Лорд узнает..." },
    },
    mg_acolyte = {
      see = { "{box=void}{whisper}Тук. Тук", "{box=void}{shape=ghost}{whisper}Чего ты боишься?" },
      attack = { "{box=void}{shake}Ш-ш-шорх!" },
      hurt = { "{shake}Хлоп!" },
    },
    mg_diary = {
      shape = "scroll",
      see = { "{font=hand}Читай...", "{font=hand,gray}Ещё страницу" },
      attack = { "{font=hand}Не отрывайся", "{box=dark}{whisper}Твои глаза..." },
      hurt = { "{shout}А-А-А-А!", "{shape=drip}{shake}Кх-х..." },
    },
    mg_baron = {
      shape = "ghost",
      see = { "{box=dark}{whisper}Звяк... звяк...", "{box=dark}{gray}..." },
      attack = { "{box=dark}{shake,gray}ЗВЯК!", "{box=dark}{whisper}Пошёл вон" },
      hurt = { "{box=dark}{whisper}Хм" },
    },
    mg_basilisk = {
      see = { "{whisper,green}Иди... ко мне...", "{whisper,toxic}Убить... пора убивать..." },
      attack = { "{shape=drip}{toxic}Растерзать!", "{shout,green}ШШША!" },
      hurt = { "{shake,green}Ш-ш-ш!" },
    },
    mg_spider = {
      see = { "{whisper}Свежее мясо...", "{shake}Щёлк-щёлк" },
      attack = { "{shake}Щёлк!", "{whisper}Отец позволил" },
      hurt = { "{shake}Щ-щёлк!" },
    },
    mg_skrewt = {
      see = { "{fire}Пш-ш...", "{gray}Цок-цок-цок" },
      attack = { "{box=fire}{shout}БАХ!", "{fire}Пф-ф!" },
      hurt = { "{shake}Ф-ф-ф!" },
    },
    mg_niffler = {
      see = { "{wave,gold}Нюх-нюх", "{gold}Блестит?" },
      attack = { "{gold}Цап!", "{wave,gold}Моё!" },
      hurt = { "{shake}Фырк!" },
    },
    mg_umbridge = {
      see = { "{whisper,blood}Хе-хе...", "{shake}Тук-тук" },
      attack = { "{shout,blood}БАЦ!", "{shake}Хрясь!" },
      hurt = { "{shake}Ий-ий!" },
    },
    mg_bludger = {
      see = { "{shake}Вжжж!", "{whisper}Вжж..." },
      attack = { "{shout}БУМ!", "{shake}Хрусть!" },
      hurt = { "{gray}Бдзынь" },
    },
    mg_bellatrix = {
      see = { "{shout}ГРРОХ!", "{big}Хм-м?" },
      attack = { "{shout}БУХ!", "{shout}ДАВИТЬ!" },
      hurt = { "{shout}УУРГХ!" },
    },
    mg_bookgolem = {
      intro = { "{shout}ТРОЛЛЬ В ПОДЗЕМЕЛЬЕ!", "{whisper}Я подумал... вы должны знать..." },
      attack = { "{shout}Ы-Ы-Ы!", "{shout}БУМ!" },
      hurt = { "{shake}Ы?!", "{shout}ЫЫ!" },
      win = { "{big}Ы-ы", "{shout}ЫЫЫ!" },
    },
    mg_archivist = {
      intro = { "{whisper}Кто там, моя радость?", "{shout}УЧЕНИК ВНЕ СПАЛЬНИ!" },
      attack = { "{font=old}Конфисковано!", "{wave}Цепи в подземелье смазаны..." },
      hurt = { "{gray,font=hand}Мяу!", "{shake}Моя кошечка!" },
      win = { "{shape=scroll}Отработка" },
    },
    mg_strangler = {
      intro = { "{shout}ХРЯСЬ!", "{shake,brown}Скри-и-ип..." },
      attack = { "{shout,brown}БАМ!", "{shout}ХЛЯСЬ!" },
      hurt = { "{gray}Скри-и-ип..." },
    },
    mg_packlord = {
      intro = { "{shape=drip}{wave,blood,font=spooky}Люблю детишек...{/}", "{shout}СТАЯ, КО МНЕ!" },
      attack = { "{blood}Один укус...", "{shout,blood}ГРРР!" },
      hurt = { "{whisper}Вкусно пахнешь...", "{shake,blood}Р-р-р-ха-ха!" },
      win = { "{whisper}Теперь ты один из нас" },
    },
    mg_stoneguard = {
      intro = { "{shout}ГАВ! ГАВ! ГАВ!" },
      attack = { "{shout}ГРРР!", "{shout,blood}ГРР! ГРР! ГРР!" },
      hurt = { "{shape=cloud}{wave}Хр-р...{/}", "{shake}Скулю-у-у!" },
    },
    mg_phantom = {
      intro = { "{wave,magic}Крошка Поттер...", "{shout}ХА-ХА-ХА!" },
      attack = { "{shout,blood}КРУЦИО!", "{wave,blood}Ну же, малыш, давай поиграем" },
      hurt = { "{shake}Мерзкий мальчишка!", "{shout,blood}Ты за это заплатишь!" },
      win = { "{wave,magic}Ха-ха-ха!" },
    },
    mg_b_monsterbook = {
      intro = { "{shout,green}ГРРРР!", "{shake}Шурх-шурх-ХРЯСЬ!" },
      attack = { "{shout}ХРЯСЬ!", "{shake,green}Р-р-рвать!" },
      hurt = { "{shake}Р-р-р..." },
      win = { "{shake,green}Шурх." },
    },
    mg_b_riddle = {
      intro = { "{font=hand}Привет. Меня зовут Том Реддл", "{box=dark}{whisper}Я давно ждал этой встречи" },
      attack = { "{box=dark}{whisper}Ты слабеешь, а я — нет", "{font=hand}Расскажи мне всё" },
      hurt = { "{box=dark}{shake}Нет!", "{whisper}Любопытно..." },
      win = { "{box=dark}{whisper}Лорд Волан-де-Морт — моё прошлое, настоящее и будущее" },
    },
    mg_b_screamer = {
      intro = { "{shout,blood}А-А-А-А-А-А!" },
      attack = { "{shout,blood}И-И-И-И-И!", "{shake}А-А-А!" },
      hurt = { "{shake,blood}А-а-а..." },
      win = { "{whisper}..." },
    },
    mg_b_darkarts = {
      intro = { "{box=dark}{whisper}Открой меня", "{box=void}{whisper}Здесь всё, что ты хочешь знать" },
      attack = { "{box=dark}{toxic}Читай дальше...", "{box=void}{whisper}Ещё одну главу" },
      hurt = { "{box=dark}{shake}Ш-ш-ш..." },
      win = { "{box=void}{whisper}Знание стоит дорого" },
    },
    mg_b_pixies = {
      intro = { "{shout,blue}ИИИ-ХИ-ХИ-ХИ!", "{wave,blue}Свобода-а-а!" },
      attack = { "{wave,blue}Под потолок его!", "{shake,blue}Хи-хи-хи!" },
      hurt = { "{shout,blue}ИИИИ!" },
      win = { "{wave,blue}Хи-хи-хи-хи!" },
    },
    mg_b_snare = {
      intro = { "{whisper,green}Ш-ш-шурх...", "{wave,green}Не дёргайся..." },
      attack = { "{whisper,green}Тиш-ше...", "{shake,green}Хвать!" },
      hurt = { "{shout,fire}СВЕТ!" },
      win = { "{whisper,green}Тиш-ш-ше..." },
    },
    mg_b_tentacula = {
      intro = { "{shape=drip}{toxic}Ш-ш-ш-ш...", "{shake,toxic}Хлюп-хлюп" },
      attack = { "{shake,toxic}Хвать!", "{toxic}Ш-шлёп!" },
      hurt = { "{shape=drip}{toxic}Пш-ш..." },
      win = { "{toxic}Ш-ш-ш" },
    },
    mg_b_skrewt = {
      intro = { "{shake}Цок-цок-цок...", "{box=fire}{shout}БАХ!" },
      attack = { "{box=fire}{shout}БАХ!", "{fire}Пф-ф-ф!" },
      hurt = { "{shake}Ф-ф-ф!" },
      win = { "{fire}Пш-ш..." },
    },
    mg_b_quirrell = {
      intro = { "{whisper}Т-т-ты? З-здесь?", "{box=dark}{whisper}Хозяин голоден" },
      attack = { "{box=dark}{whisper}Нет добра и зла", "{box=dark}Есть только власть" },
      hurt = { "{shake}Х-хозяин!", "{box=dark}{whisper}Убей его, дурак!" },
      win = { "{box=dark}{whisper}Хозяин будет доволен" },
    },
    mg_b_basilisk = {
      intro = { "{whisper,green}Убить... пора убивать...", "{whisper,toxic}Кровь... я чую кровь..." },
      attack = { "{shout,green}ШШША!", "{shape=drip}{toxic}Растерзать!" },
      hurt = { "{shake,green}Ш-ш-ш!" },
      win = { "{whisper,green}Ш-ш-ш..." },
    },
    mg_b_umbridge = {
      intro = { "{pink}Кхе-кхе", "{wave,pink}Палочки убрать, перья достать" },
      attack = { "{pink,font=script}Я не должен лгать", "{pink}Конфисковано" },
      hurt = { "{shake,pink}Как вы смеете!", "{shout}Я — заместитель министра!" },
      win = { "{pink}Отработка. Каждый вечер" },
    },
    mg_b_crouch = {
      intro = { "{shout}ПОСТОЯННАЯ БДИТЕЛЬНОСТЬ!", "{whisper}Хозяин вернётся" },
      attack = { "{shout,magic}КРУЦИО!", "{shout,green}Империо!" },
      hurt = { "{shake}Кх-х...", "{whisper}Хозяин наградит меня" },
      win = { "{whisper}Хозяин будет доволен" },
    },
    mg_keeper = {
      intro = { "{gold,font=script}Златопуст Локонс!", "{wave,gold}Кавалер ордена Мерлина третьей степени" },
      attack = { "{shout,magic}ОБЛИВИЭЙТ!", "{wave}Свежепойманные корнуэльские пикси!" },
      hurt = { "{shake}Не по лицу!" },
      win = { "{box=gold}{font=script}Улыбочку для «Пророка»!" },
    },
    mg_rootking = {
      intro = { "{whisper}Хагрид? Это ты?", "{whisper}Мои дети не откажутся от свежего мяса" },
      attack = { "{shout,font=spooky}ЕШЬТЕ ИХ, ДЕТИ МОИ!", "{shake}Щёлк-щёлк-щёлк..." },
      hurt = { "{shout}ЩЁЛК-ЩЁЛК!" },
      win = { "{whisper}Дети мои..." },
    },
    mg_darkmaster = {
      intro = { "{box=void}{whisper}Мальчик, Который Выжил...", "{box=void}Пришёл умереть" },
      attack = { "{green,shout,font=spooky}АВАДА КЕДАВРА!", "{shout,blood}КРУЦИО!", "{box=void}Поклонись смерти, Гарри" },
      hurt = { "{box=void}{shake}Нет!", "{box=void}{whisper}Ш-ш-ш... Мальчишка..." },
      win = { "{box=void}{whisper}Гарри Поттер мёртв" },
    },
  },
}
