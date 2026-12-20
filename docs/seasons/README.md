# Сезонные паки: как устроен сезон

Сезон = один файл данных `core/data/seasons/<id>.lua` + клиентская часть `client/seasons/<id>.lua` + арт `tools/art/<id>.py` → `assets/seasons/<id>/`.
Новый сезон не трогает core/game.lua, client/view.lua и др.: всё, что ему нужно, описывается в паке.
Пак регистрируется в `core/data/packs.lua` (список id) и в `edition.lua` (seasons у нужной версии).

## core/data/seasons/<id>.lua

Чистые данные + функции. Никаких require (кроме нет), никаких love.*. Функции получают `G` (ядро) последним аргументом.
Lua 5.1: без goto, //, битовых операторов.

```lua
return {
  id = "magic",
  season = {
    name = "Школа магии", about = "Короткое описание для карточки сезона.",
    levels = { "mg_library", "mg_greenhouse", "mg_tower" },
    shrine = { name = "Алтарь", bg = { {r,g,b}, {r,g,b} } },  -- святилище на 3/6/9 этажах; sprite — в клиентском паке
    sprite = "mg_owl",                -- картинка карточки сезона (спрайт из атласа сезона)
    bg = { {r,g,b}, {r,g,b} },        -- фон карточки сезона
    fx = "sparks",                    -- частицы на этажах: "snow" | "sparks" | "embers" | "ash" | nil
    gifts = false,                    -- карты-Подарки (как в Новогоднем)
  },
  -- уровни (башни): по 10 этажей, 4 типа этажа (по 2 глубины на тип), финальный босс на 10-м
  levels = {
    mg_library = { name = "Запретная библиотека", short = "Библиотека", floors = 10, ease = true, diffs = true,
      biomes = { "mg_stacks", "mg_reading", "mg_archive", "mg_vault" }, final = "mg_librarian",
      about = "Правило башни одной-двумя фразами: что в ней особенного.",
      mods = { ... },                 -- постоянные моды на всю башню (как у предметов, G.mod)
      hooks = { onLevelStart = function(s, ctx, n, G) ... end, ... }, -- хуки башни (те же, что у предметов, n = 1)
      cards = { mg_tome = 4 },        -- свои виды карт и их вес в генерации ряда (для сравнения: золото 9, зелье 7, сундук 1.5)
    },
  },
  -- типы этажей
  biomes = {
    { id = "mg_stacks", name = "Книжные ряды", pool = { "mg_bookworm", ... }, bosses = { "mg_golem", "mg_wraith" },
      bg = { {r,g,b}, {r,g,b} } },   -- 2 цвета свечения фона, тёмный и светлый
  },
  -- монстры (имена мужского рода, без феминитивов; безлично)
  enemies = {
    mg_bookworm = { name = "Книжный червь", zone = "front", leaves = "mg_ink", bonus = 0,
      desc = "Строка правила для описания карты (если есть особое поведение)",
      -- флаги, что уже есть в ядре: status = "poison"|"blind"|"powerless"|"chill"|<свой статус>, late, twice, steal, burn = N,
      --   grow, mirror, reward = "maxhp", leaves = <след>
      -- свои поведения (все необязательны):
      onAttack = function(s, card, r, c, G) end,   -- после удара монстра по герою (монстр ещё на месте; потом уходит и оставляет след)
      onTurn = function(s, card, r, c, G) end,     -- в конце каждого хода, пока монстр виден
      onKilled = function(s, card, info, G) end,   -- монстр побеждён (info.by = "step" | "effect"; info.row, info.col)
      onStep = function(s, card, col, G) return dmg end, -- герой шагнул на монстра: можно вернуть изменённую цену боя
    },
  },
  -- боссы этажей и финальные (final = true). trait — встроенный (summon, pierce, venom, grow, melt, chill) или свой из traits
  bosses = {
    { id = "mg_golem", name = "Книжный голем", trait = "pierce", desc = "Половина удара проходит сквозь броню" },
    { id = "mg_librarian", name = "...", trait = "mg_silence", desc = "...", final = true, bonus = 2 },
    -- summon: minion = "<id монстра>"
  },
  traits = {
    mg_silence = {
      turn = function(s, boss, r, G) end,   -- каждый ход, пока босс виден (boss — карта, r — ряд)
      onHit = function(s, boss, G) end,     -- герой ударил босса (после урона, если герой жив)
    },
  },
  -- следы: что остаётся на месте монстра, который ударил и ушёл (enemies[*].leaves)
  -- fx встроенные: "dmg" (урон), "poison"/"blind"/"powerless"/"chill"/<свой статус> (статус +v), "trophy", "slide", nil (пусто)
  traces = {
    mg_ink = { name = "Чернильная клякса", fx = "blind", v = 2, desc = "Слепота +2", harmful = true },
    mg_rune = { name = "Руна", v = 0, desc = "...", harmful = true, apply = function(s, card, G) end }, -- своё действие при шаге
  },
  -- свои виды карт на поле
  cards = {
    mg_tome = { name = "Книга заклинаний", cat = "find",  -- cat: "supply" | "find" | "hazard" | "item" | "remains"
      desc = function(card) return "Что делает карта (строка с \n)" end,
      make = function(s, G) return { kind = "mg_tome", v = 2 } end,      -- новая карта при генерации ряда
      apply = function(s, card, col, G) end,  -- герой шагнул на карту; вернуть "choice:<chest|merchant|trophy_chest>" чтобы открыть выбор
    },
  },
  -- свои статусы героя (кроме встроенных poison, stealth, blind, powerless, guard, chill)
  statuses = {
    mg_curse = { name = "Порча", desc = "Порча: ..., слабеет на 1 за шаг", good = false, color = {r,g,b} },
  },
  -- предметы забега: только в этом сезоне (season ставится автоматически)
  items = {
    mg_wand = { name = "...", rarity = "common"|"rare"|"epic"|"legendary", set = "mg_set", icon = "mg_i_wand",
      desc = "Короткое описание\nвторая строка", unique = true?,
      mods = { ... }, hooks = { onKill = function(s, ctx, n, G) ... end } },
  },
  sets = { mg_set = { name = "Чародейство", bonuses = {
    { need = 2, desc = "...", mods = {...} }, { need = 4, desc = "...", hooks = {...} } } } },
  -- вещи для Комнаты: падают с финального босса уровня src (обычные/редкие/золотые по сложности)
  room = {
    { id = "mg_cauldron", name = "Котёл", kind = "floor"|"wall"|"carpet"|"small"|"garland", w = 1, d = 1,
      rarity = "common"|"rare"|"gold", src = "mg_library", surface = 14 (высота столешницы, если на неё ставят мелочь),
      oneSide = true (одна сторона, без поворота), high = true (настенная, высоко) },
  },
}
```

### Что доступно в G (ядро) для хуков

- Герой: `s.hero` = { hp, maxHp, armor, mana, maxMana, gold, trophies, st = { poison, stealth, blind, powerless, guard, chill, ... } }
- Поле: `s.board[r][c]` (r = 1 — ряд прямо перед героем, видны `G.visibleRows(s)` рядов, c = 1..3); карта: { kind, v, id, zone, status }
- Этаж: `s.level` = { idx, depth, biome, shrine }; `s.turn`; `s.flags` (свои флаги забега — сюда); `s.rng` + `G.RNG.int(s.rng, a, b)`, `G.RNG.chance(s.rng, p)`, `G.RNG.pick(s.rng, list)`
- Действия: `G.heal(s, n, src)`, `G.addArmor`, `G.setArmor`, `G.addMana`, `G.addGold`, `G.addTrophies`, `G.addMaxHp(s, n)`, `G.loseMaxHp`,
  `G.damageHero(s, n, src)` (броня гасит), `G.loseHpSafe(s, n, src)` (не ниже 1), `G.addStatus(s, name, n)`,
  `G.hitEnemy(s, r, c, n, src)`, `G.damageVisibleEnemies(s, n, src)`, `G.damageAdjacent(s, col, n, src)`, `G.forVisibleEnemies(s, fn(card, r, c))`,
  `G.spawnBlade(s)`, `G.addItem(s, id)`, `G.rollItem(s, opts)`, `G.mod(s, key)`, `G.itemCount(s, id)`, `G.setCard(s, r, c, card)` (положить карту на поле, с анимацией)
- Сообщение игроку: `G.note(s, text, opts)` — всплывающая надпись над героем (opts.row/opts.col — над картой; opts.color = {r,g,b}; opts.sound = "proc"|"deny"|"chime"|"whoosh").
  Клиентский код для новой механики не нужен: всё, что игрок должен заметить, показывать через G.note.
- Хуки предметов/башни: onKill, onEffectKill, onDamageTaken, onArmorAbsorb, onPowerUse, beforeDamage (ctx.amount, ctx.src = "enemy"|"step"|"boss"|"trap"…),
  beforeEnemyAttack (ctx.card), onLevelStart, onTurnEnd, onPickCard (ctx.kind, ctx.card), onGift, onSlide, onStatusGained, onStatusBlocked, onItemGained, onMaxHp.
- Моды (G.mod) встроенные: healBonus, potionBonus, shieldBonus, bladeBonus, goldBonus, manaBonus, powerCost, powerDamage, visibleRows, enemyWeight, enemyPlus, priceUp, discount,
  poisonIn, blindImmune, powerlessImmune, chillImmune, heartBonus, rarityUp и др. (см. core/data/items.lua). Свой мод = любое имя; читать через G.mod(s, "имя") в своих хуках.

### Дополнительно (добавлено в ядро)
- `season.hooks` / `season.mods` — хуки и моды на ВЕСЬ сезон (во всех его башнях), как у башни. Общие механики сезона (статус, который накладывают монстры из разных башен) — сюда.
- `season.botEval(s, G)` и `levels[id].botEval(s, G)` — добавка к оценке позиции ботом (sim/bot.lua), если в механике есть то, что бот иначе не ценит (счётчики в s.flags и т.п.). Число в тех же единицах, что HP×4.
- `statuses[k].bot` — вес одного деления статуса для бота (минус — вред, например -1.5 как у Яда); `statuses[k].shape` = "star" | "ring" | "dot" — значок на карте героя; `noDecay = true` — не слабеет сам.
- Предметы: `level = "<id башни>"` — выпадает только в этой башне; `pool = false` — не выпадает сам (выдаётся механикой через G.addItem).
- `G.loseArmor(s, n, src)`, `G.loseMana(s, n, src)` — снять броню/ману (не ниже 0). `G.addArmor` с отрицательным числом НЕ работает.
- Перестановка карт на поле без анимации появления: меняйте `s.board` и затем `G.emit(s, { t = "shuffle" })` — клиент перерисует поле (как при перемешивании).
- `G.openChoice(s, kind, "turn")` — открыть выбор (chest | merchant | trophy_chest | curse_chest).

## Изоляция при разработке
- `CG_PACKS=<id>` — грузить только этот пак (остальные могут быть недописаны). Пример: `CG_PACKS=magic luajit tests/run.lua`.
- Свои тесты пака — `tests/seasons/<id>.lua`: `return function(test, eq, blank, G) test("...", function() ... end) end` (подключается автоматически).

## client/seasons/<id>.lua

```lua
return {
  enemy = { mg_bookworm = "mg_bookworm" },          -- id монстра -> спрайт (или { спрайт, {r,g,b} } — с перекраской)
  boss = { mg_golem = { "mg_golem" } },
  trace = { mg_ink = "mg_t_ink" },
  kind = { mg_tome = "mg_c_tome" },                  -- свои виды карт
  shrine = "mg_altar",
}
```
Иконки предметов — поле icon в самих предметах.

## Арт: tools/art/<id>.py → assets/seasons/<id>/

Всё своё (или перекраска 0x72 — CC0, лежит в assets/0x72). Чужие паки нельзя.
- `atlas.png` + `atlas.txt` — монстры, боссы, иконки, карты: строки `имя x y w h`, кадры анимации — `имя_anim_f0..f3`.
  Стиль 0x72: 16 px, тёмная обводка (34,34,34), 3–4 тона на цвет, свет сверху-слева. Монстры ~16×16–18×20, боссы ~28–34 px, иконки 16×16 (до 12–14 px рисунка).
  Анимация покоя — 4 кадра: 0–1 как есть, 2–3 «вдох» (верх на 1 px ниже) или свои варианты (см. tools/own_art.py).
- `room.png` + `room.txt` — вещи Комнаты: строки `имя x y w h ox oy`, имена `<id>_l` и `<id>_r` (вид для двух поворотов; _r может быть зеркалом _l).
  Изометрия 2:1: клетка — ромб 54×27 px (полуклетка 27×13.5). Вещь w×d клеток стоит низом по центру спрайта.
  Стиль — как у пака комнаты: чёткая тёмная обводка, плоские грани (верх светлее, левая средне, правая темнее), детали пикселями.
  Высота: тумбочка ~40 px, шкаф ~120–150 px, ковёр 3×2 — плоский ромб.
- Сборка: `uv run --with pillow python tools/art/<id>.py` пишет оба атласа. Просмотр: `uv run --with pillow python tools/art/preview.py <id>` → PNG крупно.

## Проверка
- `tools/check_season.sh <id> [runs] [diff]` — всё разом: синтаксис Lua 5.1, наличие спрайтов (tools/check_sprites.lua), тесты, бот по башням (средний % побед по 12 героям).
- `CG_PACKS=<id> love . --infotest` — описания всех карт строятся без ошибок (печатает INFOTEST N bad 0).
- `CG_PACKS=<id> tools/shot.sh <уровень> [этаж] [папка]` — скриншот забега на уровне и Комнаты со всеми вещами сезона (окно LÖVE на 3 с). Смотреть картинки обязательно.
- `luajit tests/run.lua` — тесты ядра (есть общий тест: каждая башня каждого сезона проходится ботом без ошибок).
- `tools/check_season.sh <id>` — тесты + синтаксис Lua 5.1 + описания карт + сим бота по каждой башне сезона (цель на Обычной: 25–45% побед в среднем по героям).
