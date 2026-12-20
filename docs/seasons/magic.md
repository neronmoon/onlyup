# Сезон «Школа магии» (id = magic, префикс mg_)

Дизайн-документ сезонного пака для версии «для друзей». Формат пака — docs/seasons/README.md. По этому файлу пишутся core/data/seasons/magic.lua, client/seasons/magic.lua и tools/art/magic.py.
Код игры этот документ не меняет.

Коротко: старая академия чародейства. Три башни, у каждой своя механика:

| Башня | id | Механика | Финальный босс |
|---|---|---|---|
| Полночная библиотека | mg_library | **Запретные книги**: карта даёт +4 маны, но насылает Наваждение (удары монстров +1) | Хранитель запретных книг |
| Ночные теплицы | mg_greenhouse | **Семена**: растения оставляют Семя; не сорвёшь за 2 хода — прорастёт в монстра. Сорвать — +2 здоровья | Царь-корень |
| Блуждающие залы | mg_halls | **Лестницы**: каждый 3-й ход дальние ряды поворачиваются на колонку вправо; Рычаг поворачивает их сразу | Тёмный магистр |

---

## 0. Исследование

Источник вдохновения — цикл книг и фильмов о мальчике-волшебнике и его школе чародейства. Новый сериал HBO выходит 25 декабря 2026 года, так что сезон стоит открыть к этой дате. Ниже — что делает тему любимой, какие тропы общие и свободные, и что принадлежит правообладателю.

**Что любят фанаты (атмосфера и эстетика)**
1. Сериал HBO стартует 25.12.2026, первый сезон — первая книга; премьеру сдвинули с 2027 на Рождество. Повод открыть сезон к праздникам, рядом с Новогодним. — https://www.deseret.com/entertainment/2026/12/01/harry-potter-hbo-series-release-schedule/ , https://www.outlookindia.com/art-entertainment/hollywood/harry-potter-tv-series-teaser-title-and-release-date
2. Реакция на трейлер разделилась: хвалят ностальгию и детали из книг, ругают «где магия?», «бесцветно». Вывод для нас: делать тёплую, сказочную, яркую школу (свечи, золото, зелень), а не серую. — https://www.aol.com/news/harry-potter-fans-same-first-195603024.html , https://comicbook.com/tv-shows/news/hbos-harry-potter-trailer-already-beloved-as-readers-praise-attention-to-detail-this-is-for-the-book-fans/
3. Эстетика «тёмной академии»: готика плюс уют — свечи, старые книги, тёплые землистые тона, чай, осень и зима за окном. Её связывают со старыми университетами, на которые похожа и школа из книг. — https://en.wikipedia.org/wiki/Dark_academia , https://www.bustle.com/life/dark-academia-aesthetic
4. Уют «обжитого» замка: мягкий свет свечей, пергамент, дерево, бархат — именно это фанаты воссоздают в комнатах. Отличная база для вещей Комнаты. — https://www.dormify.com/blogs/dormify-blog/what-is-dark-academia-aesthetic
5. Самое любимое в замке — лестницы, которые двигаются сами, живые портреты, дружелюбные призраки и пиры в большом зале. — фан-материалы и официальный сайт (обзор поиска)
6. Палитра фильмов менялась: первые части — яркие и тёплые, середина — приглушённая и тенистая, финал — контрастный и мрачный. Наши три башни повторяют эту дугу: тёплая библиотека → зелёные теплицы и лунный лес → холодный и фиолетовый шпиль. — https://nofilmschool.com/harry-potter-movies-visual-style
7. Цвет в фильмах закреплён за героями и местами (главный герой — синий, «обычные люди» — бежевый). Мы тоже кодируем башни цветом. — https://www.harrypotter.com/features/colour-coordinating-the-wizarding-world
8. В игре по этой вселенной (2023) больше всего хвалят знакомые места замка, приручение волшебных существ и свободу бродить по замку. Значит, существа и «живой замок» — ядро сезона. — https://www.cbr.com/hogwarts-legacy-exciting-features/ , https://gamingbolt.com/hogwarts-legacy-10-iconic-locations-harry-potter-fans-should-visit
9. Жанр «школы магии» держится на письме-приглашении, каменных залах, системе магии, которую учишь вместе с героем, дружбе и соперничестве, дуэлях и экзаменах. Всё это общие тропы. — https://tvtropes.org/pmwiki/pmwiki.php/Main/MagicSchool , https://reactormag.com/five-books-that-rethink-magic-school-tropes/
10. Школы магии существовали в литературе задолго до цикла: «Волшебник Земноморья» (остров Рок, 1968), «Самая плохая ведьма» (1974), позже «Схоломанс», «Волшебники». Тропы «школа + библиотека + опасный лес» никому не принадлежат. — https://tvtropes.org/pmwiki/pmwiki.php/Literature/TheScholomance
11. Карточные и рогалик-игры про школу магии уже есть: Cartomancer (живая колода разносит библиотеку академии), Spellcard Academy, Bibidi Bibidi. Библиотека с живыми книгами — привычный и понятный образ. — https://avivbeeri.itch.io/cartomancer , https://newtonarrative.itch.io/bibidi-bibidi

**Свободные фольклорные существа и предметы**
12. Блуждающий огонёк — европейский фольклор: свет, который уводит путника с тропы (у нас — монстр, который меняется местами с соседней картой). — https://en.wikipedia.org/wiki/Will-o%27-the-wisp
13. Корень, который кричит, когда его вырывают, — средневековое поверье о мандрагоре (Иосиф Флавий, травники). Берём сам фольклор («Корень-крикун»), без слова «мандрагора» и без горшков с орущими младенцами. — https://www.patheos.com/blogs/poisonersapothecary/?p=945
14. Гримуар — европейская «книга заклинаний», от старофранцузского grammaire. Общее слово, можно. — https://en.wikipedia.org/wiki/Grimoire
15. Фамильяры (совы, жабы, коты), домовые духи, горгульи, ожившие доспехи, портреты со следящими глазами — общая готика и фольклор. — Lecouteux, «The Tradition of Household Spirits»
16. Мимик-сундук (а значит, и книга-мимик) — общий жанровый штамп ролевых игр.
17. Хрустальные шары, котлы, песочные часы, пергамент, перья и чернильницы, звёздные глобусы, посохи — реквизит любой «волшебной» эстетики.

**Что принадлежит правообладателю — НЕ брать**
18. Warner Bros. зарегистрировала товарные знаки на слова вроде HOGWARTS, QUIDDITCH, MUGGLES, GRYFFINDOR и др.; в 2018 году рассылала требования фан-фестивалям не использовать «имена, места и предметы из серии». — https://abovethelaw.com/2018/06/warner-bros-turns-harry-potter-fan-events-into-events-for-the-franchise-that-must-not-be-named/ , https://www.worldipreview.com/copyright/warner-bros-sees-no-magic-in-unauthorised-harry-potter-game-8016
19. Не используем (ни в именах, ни в описаниях, ни в арте): название школы и деревни, четыре факультета, их гербы и сочетания цветов (алый/золото, зелёный/серебро, жёлтый/чёрный, синий/бронза), распределяющую шляпу, спортивную игру на мётлах и её мячи (золотой крылатый мячик), слово «маглы», имена персонажей, прозвища главного злодея («Тот-кого-нельзя-называть» и т.п.), его знак-череп со змеёй, «Запретный лес» и «Запретную секцию» как названия, платформу с дробным номером, заклинания на «латыни» из книг, конкретных существ (летающие кони-скелеты, гиппогриф, гигантские пауки, змей-царь подземелья, стражи-«душееды» в капюшонах, феникс в красно-золотом, дракончик-норвежец), конкретные предметы (книга чудовищ в мехе, карта со следами шагов, мантия-невидимка, три Дара, волшебный камень, лимонные сладости, шоколадные лягушки, конфеты всех вкусов, сливочное пиво), шрам-молнию, круглые очки у героя, шрифт с молнией, белую полярную сову как символ.
20. Поэтому у нас: сова — бурая неясыть, а не белая; знамя академии — своё (открытая книга со звездой, индиго + пергамент); лестницы — деревянные винтовые; портреты — готические «со следящими глазами», а не болтливые персонажи; злодей — магистр в рогатом капюшоне с фиолетовым светом, без змей и черепов.
21. Правило проекта (docs/towers.md §2, CLAUDE.md): арт, имена и тексты — свои; чужие франшизы не копировать, иначе игру могут снять из магазинов.

---

## 1. Сезон

~~~lua
season = {
  name = "Школа магии",
  about = "Старая академия чародейства: живые книги, ночные теплицы и залы, где лестницы не стоят на месте. Свои монстры, набор «Чародейство» и вещи для Комнаты.",
  levels = { "mg_library", "mg_greenhouse", "mg_halls" },
  shrine = { name = "Совятня", bg = { { 0.14, 0.10, 0.06 }, { 0.40, 0.30, 0.16 } } },
  sprite = "mg_owl",                                   -- карточка сезона: сова с письмом
  bg = { { 0.08, 0.08, 0.18 }, { 0.24, 0.20, 0.42 } }, -- ночное индиго → фиолет
  fx = "sparks",                                       -- искры чар над этажами
  gifts = false,
}
~~~

- **Святилище — Совятня** (вместо Ёлки у Новогоднего): жёрдочка с бурой совой и ящиком писем. Благословения — «письма» (если пул благословений когда-нибудь станет сезонным: «Письмо из дома» +5 здоровья, «Письмо от наставника» +3 маны, «Посылка» +8 золота; пока — общий пул).
- **fx = "sparks"**: тёплые золотые искры, как от палочки или свечи.
- Палитра сезона (RGB 0–255, для арта):

| # | Цвет | RGB | Где |
|---|---|---|---|
| 1 | Обводка | 34,34,34 | всё |
| 2 | Ночное индиго | 28,26,54 | фоны, мантии, чернила |
| 3 | Камень замка | 74,78,104 / свет 118,124,150 | горгульи, доспехи, стены |
| 4 | Пергамент | 226,206,160 / тень 176,150,104 | книги, свитки, письма |
| 5 | Свечное золото | 244,186,72 / тень 196,128,40 | огоньки, искры, оклады |
| 6 | Винный бордо | 122,34,52 / свет 170,60,72 | переплёты, бархат, портреты |
| 7 | Зелень зелий | 62,152,96 / тень 32,92,60 / свет 120,200,120 | растения, слизь, яд |
| 8 | Призрачный голубой | 150,214,230 / тень 92,150,180 | призраки, стекло, лунный свет |
| 9 | Фиолет чар | 150,92,196 / тень 88,52,132 | Наваждение, руны, Тёмный магистр |
| 10 | Бронза | 168,112,58 / тень 110,70,36 | лейки, перила, часы, котлы |

---

## 2. Свои статусы

~~~lua
statuses = {
  mg_haunt = { name = "Наваждение", good = false, color = { 0.62, 0.40, 0.85 },
    desc = "Наваждение: удары монстров сильнее на 1. Слабеет на 1 за ход" },
}
~~~

- Действие — в хуке beforeDamage **каждой из трёх башен** (статус встречается во всех: книги, Ученик тьмы, Чёрная руна):

~~~lua
local function hauntHook(s, ctx, n, G)
  if ctx.src == "enemy" and ctx.amount > 0 and (s.hero.st.mg_haunt or 0) > 0
     and G.mod(s, "hauntWard") <= 0 then
    ctx.amount = ctx.amount + 1
  end
end
~~~
- От монстра (status = "mg_haunt") статус ставится через G.enemyStatus → длительность ограничена G.CC_TURNS, как у Слепоты.
- Источники: карта Запретная книга (+2/+3), Ученик тьмы (атака), след Чёрная руна (+2), Тёмный магистр (+1 за ход, пока виден).
- Снимает: святилище (как остальные статусы), предмет «Очки для чтения» (невосприимчивость).

---

## 3. Следы (traces)

~~~lua
traces = {
  mg_ink    = { name = "Чернильная клякса", fx = "blind", v = 2, desc = "Слепота +2", harmful = true },
  mg_cinder = { name = "Тлеющая искра", fx = "dmg", v = 2, desc = "2 урона", harmful = true },
  mg_rune   = { name = "Чёрная руна", fx = "mg_haunt", v = 2, desc = "Наваждение +2: удары монстров сильнее на 1", harmful = true },
  mg_seed   = { name = "Семя", v = 0, harmful = false,
    desc = "Через 2 хода прорастёт в Колючий побег.\nНаступи — сорвёшь: +2 здоровья",
    apply = function(s, card, G)
      G.heal(s, 2 + G.mod(s, "seedHeal"), "mg_seed")
      if G.mod(s, "seedMana") > 0 then G.addMana(s, G.mod(s, "seedMana"), "mg_seed") end
      G.fire(s, "mg_onSeed", { card = card })
    end },
}
~~~
- Семя прорастает только в Ночных теплицах (хук башни, §5.2). Растения, которые оставляют Семя, живут только в теплицах.
- Плащ следопыта (traceGold) превращает в золото кляксу, искру и руну (harmful), но не Семя.

---

## 4. Свои виды карт (cards)

~~~lua
cards = {
  -- Библиотека: главная механика
  mg_tome = { name = "Запретная книга", cat = "find",
    desc = function(card) return "+" .. 4 .. " маны\nНо Наваждение +" .. card.v .. ":\nудары монстров сильнее на 1" end,
    make = function(s, G) return { kind = "mg_tome", v = (s.level.depth >= 5) and 3 or 2 } end,
    apply = function(s, card, col, G)
      G.addMana(s, 4 + G.mod(s, "tomeMana"), "mg_tome")
      G.addStatus(s, "mg_haunt", card.v)          -- Очки для чтения перехватывают в onStatusGained
      s.flags.mg_tomes = (s.flags.mg_tomes or 0) + 1
      G.fire(s, "mg_onTome", { card = card })
    end },

  -- Теплицы: сильное лечение, но крик будит монстров
  mg_root = { name = "Корень-крикун", cat = "supply",
    desc = function(card) return "+" .. card.v .. " здоровья\nНо крик: все видимые монстры +1" end,
    make = function(s, G) return { kind = "mg_root", v = 5 + math.floor(s.level.depth / 2) } end,
    apply = function(s, card, col, G)
      G.heal(s, card.v + G.mod(s, "rootHeal"), "mg_root")
      if G.mod(s, "rootMuffle") <= 0 then
        G.forVisibleEnemies(s, function(e, r, c) e.v = e.v + 1 end)
        G.note(s, "Крик! Монстры +1", { color = { 0.9, 0.4, 0.3 }, sound = "deny" })
      end
    end },

  -- Залы: повернуть лестницы сейчас
  mg_lever = { name = "Рычаг лестниц", cat = "find",
    desc = function(card) return "Лестницы сразу поворачиваются:\nдальние ряды — на колонку вправо.\nОтсчёт начинается заново" end,
    make = function(s, G) return { kind = "mg_lever", v = 0 } end,
    apply = function(s, card, col, G) rotateStairs(s, G); s.flags.mg_stair = 0 end },
}
~~~
- Веса в генерации ряда (для сравнения: золото 9, зелье 7, сундук 1.5): mg_tome = 4 (Библиотека), mg_root = 3 (Теплицы), mg_lever = 2.5 (Залы).
- Монстры после крика Корня растут без предела (+1 разово) — это цена сильного лечения.
- Порядок rotateStairs описан в §5.3.

---

## 5. Башни

Все три башни: floors = 10, ease = true, diffs = true, 4 типа этажа (по 2 глубины на тип), святилища 3/6/9, финальный босс на 10-м. Проходятся в любом порядке. Общие для файла локальные функции — hauntHook (§2) и rotateStairs (§5.3).

### 5.1. Полночная библиотека — mg_library

~~~lua
mg_library = { name = "Полночная библиотека", short = "Библиотека", floors = 10, ease = true, diffs = true,
  biomes = { "mg_stacks", "mg_reading", "mg_inkworks", "mg_archive" }, final = "mg_keeper",
  about = "Запретные книги дают 4 маны, но насылают Наваждение: удары монстров сильнее на 1. Чернила слепят.",
  cards = { mg_tome = 4 },
  hooks = { beforeDamage = hauntHook },
}
~~~

**Механика — Запретные книги.** Карта «Запретная книга»: +4 маны сразу (почти целое умение), но Наваждение +2 (с 5-й глубины +3). Выбор: взять ману сейчас и пару ходов получать удары посильнее — или обойти книгу. Хорошо работает со Скрытностью, Защитой и бронёй, плохо — когда впереди толпа агрессивных монстров. Одна фраза: «Книга — 4 маны, но монстры бьют на 1 сильнее».

Атмосфера: тёплое дерево, свечи, пыль, летающие страницы. Цвет — янтарь и пергамент, в глубине — индиго чернил.

| Тип этажа | id | Пул (late — со 2-го этажа типа) | Боссы | bg (тёмный, светлый) |
|---|---|---|---|---|
| Книжные ряды | mg_stacks | mg_book, mg_bookworm, mg_inkling, mg_gargoyle, mg_mimicbook | mg_bookgolem, mg_archivist | {0.16,0.11,0.08}, {0.36,0.24,0.14} |
| Читальный зал | mg_reading | mg_book, mg_shusher (late), mg_bookworm, mg_quill (late), mg_ghost | mg_archivist, mg_bookgolem | {0.18,0.14,0.08}, {0.46,0.34,0.16} |
| Чернильная | mg_inkworks | mg_inkling, mg_quill (late), mg_mimicbook, mg_book, mg_acolyte | mg_bookgolem, mg_archivist | {0.08,0.07,0.18}, {0.20,0.16,0.40} |
| Запертый архив | mg_archive | mg_shusher (late), mg_gargoyle, mg_mimicbook, mg_inkling, mg_acolyte | mg_archivist, mg_bookgolem | {0.10,0.10,0.12}, {0.26,0.24,0.30} |

### 5.2. Ночные теплицы — mg_greenhouse

~~~lua
mg_greenhouse = { name = "Ночные теплицы", short = "Теплицы", floors = 10, ease = true, diffs = true,
  biomes = { "mg_beds", "mg_dome", "mg_thorns", "mg_darkwood" }, final = "mg_rootking",
  about = "Растения оставляют Семена: через 2 хода Семя прорастёт в монстра. Сорви его раньше — +2 здоровья.",
  cards = { mg_root = 3 },
  hooks = {
    beforeDamage = hauntHook,
    onTurnEnd = function(s, ctx, n, G)
      local vr = G.visibleRows(s)
      for r = 1, vr do
        for c = 1, 3 do
          local card = s.board[r][c]
          if card.kind == "trace" and card.id == "mg_seed" then
            card.age = (card.age or 0) + 1
            if card.age >= 2 + G.mod(s, "seedSlow") and G.beforeBoss(s, r) then
              G.setCard(s, r, c, { kind = "enemy", id = "mg_bramble",
                v = math.max(1, 1 + math.floor(s.level.depth / 2) + G.mod(s, "enemyPlus")), zone = "front" })
              G.note(s, "Семя проросло", { row = r, col = c, color = { 0.4, 0.8, 0.4 } })
            end
          end
        end
      end
    end,
  },
}
~~~

**Механика — Семена.** Хлыст-лиана и Плевун-стручок после удара оставляют не пустоту, а Семя. Семя, пролежавшее на поле 2 хода, прорастает в «Колючий побег» (агрессивный, бьёт прямо, сила 1 + глубина/2). Если наступить на Семя раньше — сорвёшь его: +2 здоровья. Выбор: тратить шаги на сбор Семян (лечение, меньше монстров впереди) или идти к своей цели и терпеть побеги. Одна фраза: «Семя через 2 хода станет монстром; сорви — +2 здоровья».

- Возраст Семени: 0 при появлении; +1 в конце каждого хода, пока Семя видно. Семя в ряду 1 прорастает после хода — герой видит побег перед следующим шагом.
- Побег не оставляет Семени (цепочки нет). Не прорастает в ряду босса и за ним (G.beforeBoss).
- Если G.setCard не вызывает fitZone — зоны тут только front, ничего чинить не нужно.

Вторая карта — **Корень-крикун**: +5..+9 здоровья, но все видимые монстры +1. Лучше брать, когда впереди мало монстров.

Атмосфера: стекло теплиц под луной, грядки, затем колючая опушка и тёмная чаща. Цвет — изумруд и бирюза, в чаще — лунный голубой.

| Тип этажа | id | Пул | Боссы | bg |
|---|---|---|---|---|
| Грядки | mg_beds | mg_vine, mg_pod, mg_toad, mg_bookworm, mg_bramble | mg_strangler, mg_packlord | {0.08,0.16,0.08}, {0.22,0.38,0.16} |
| Стеклянный купол | mg_dome | mg_pod, mg_vine, mg_bramble, mg_toad, mg_wisp | mg_strangler, mg_packlord | {0.06,0.18,0.18}, {0.18,0.44,0.40} |
| Колючая опушка | mg_thorns | mg_vine, mg_wisp, mg_wolf (late), mg_toad, mg_bramble | mg_packlord, mg_strangler | {0.10,0.12,0.06}, {0.28,0.30,0.12} |
| Тёмная чаща | mg_darkwood | mg_wolf (late), mg_wisp, mg_pod, mg_ghost, mg_acolyte | mg_packlord, mg_strangler | {0.04,0.08,0.10}, {0.12,0.22,0.26} |

### 5.3. Блуждающие залы — mg_halls

~~~lua
-- общая функция файла: повернуть лестницы
local function rotateStairs(s, G)
  local vr = G.visibleRows(s)
  for r = 2, vr do
    local row = s.board[r]
    local fixed = false
    for c = 1, 3 do
      local k = row[c].kind
      if k == "boss" or k == "shrine" then fixed = true end
    end
    if not fixed and G.beforeBoss(s, r) then
      local a, b, c3 = row[1], row[2], row[3]
      G.setCard(s, r, 1, c3); G.setCard(s, r, 2, a); G.setCard(s, r, 3, b)
    end
  end
  G.note(s, "Лестницы повернулись", { color = { 0.6, 0.8, 1 }, sound = "whoosh" })
  G.fire(s, "mg_onStairs", {})
end

mg_halls = { name = "Блуждающие залы", short = "Залы", floors = 10, ease = true, diffs = true,
  biomes = { "mg_stairs", "mg_gallery", "mg_duel", "mg_spire" }, final = "mg_darkmaster",
  about = "Каждый 3-й ход лестницы поворачиваются: дальние ряды сдвигаются на колонку вправо. Рычаг поворачивает их сразу.",
  cards = { mg_lever = 2.5 },
  hooks = {
    beforeDamage = hauntHook,
    onLevelStart = function(s, ctx, n, G) s.flags.mg_stair = 0 end,
    onTurnEnd = function(s, ctx, n, G)
      s.flags.mg_stair = (s.flags.mg_stair or 0) + 1
      local period = 3 + G.mod(s, "stairSlow")
      if s.flags.mg_stair >= period then
        s.flags.mg_stair = 0
        rotateStairs(s, G)
      elseif s.flags.mg_stair == period - 1 then
        G.note(s, "Лестницы скрипят: поворот после следующего шага", { color = { 0.6, 0.8, 1 } })
      end
    end,
    -- босс «Призрачный дуэлянт»: каждое умение ранит героя
    onPowerUse = function(s, ctx, n, G)
      for r = 1, G.visibleRows(s) do
        local b = s.board[r][1]
        if b.kind == "boss" and b.trait == "mg_riposte" and b.v > 0 then
          G.damageHero(s, 2, "boss"); G.note(s, "Ответный выпад!", { sound = "deny" }); break
        end
      end
    end,
  },
}
~~~

**Механика — Блуждающие лестницы.** Ряд прямо перед героем стоит на месте, а ряды 2 и дальше (видимые) каждые 3 хода сдвигаются на одну колонку вправо, правая карта уходит в левую колонку. Пропуски (пустые клетки) сдвигаются вместе с рядом — в ряду по-прежнему один пропуск, ход всегда есть. За ход до поворота — надпись «Лестницы скрипят». Карта «Рычаг лестниц» поворачивает лестницы сразу и запускает отсчёт заново. Выбор: строить путь с учётом поворота, а Рычагом — подогнать нужную карту (сундук, зелье) к своей колонке или увести от неё монстра. Одна фраза: «Каждый 3-й ход дальние ряды сдвигаются вправо».

- Ряды с боссом и святилищем не поворачиваются; ряд, где поле уже за боссом, тоже.
- В пулах Залов нет монстров с зоной frontleft/frontright (поворот не должен ломать направление удара). Если G.setCard зовёт G.fitZone — можно и с ними.
- Для бота: поворот предсказуем (s.flags.mg_stair), G.preview его уже учитывает, отдельной логики не надо.

Атмосфера: винтовые деревянные лестницы, галерея портретов, холодный дуэльный зал, на вершине — фиолетовый шпиль Тёмного магистра. Цвет — камень и бордо, к концу — холодный синий и фиолет.

| Тип этажа | id | Пул | Боссы | bg |
|---|---|---|---|---|
| Лестничный колодец | mg_stairs | mg_armor, mg_ghost, mg_gargoyle, mg_wisp, mg_portrait | mg_stoneguard, mg_phantom | {0.12,0.12,0.18}, {0.30,0.30,0.42} |
| Галерея портретов | mg_gallery | mg_portrait, mg_ghost, mg_book, mg_armor, mg_quill (late) | mg_stoneguard, mg_phantom | {0.20,0.08,0.10}, {0.44,0.18,0.20} |
| Дуэльный зал | mg_duel | mg_duelist (late), mg_acolyte, mg_armor, mg_shusher (late), mg_inkling | mg_phantom, mg_stoneguard | {0.10,0.12,0.20}, {0.24,0.34,0.52} |
| Чёрный шпиль | mg_spire | mg_acolyte, mg_duelist (late), mg_gargoyle, mg_portrait, mg_inkling, mg_ghost | mg_phantom, mg_stoneguard | {0.08,0.04,0.12}, {0.26,0.10,0.32} |

---

## 6. Монстры (18, общий пул)

Агрессивных 10, мирных (passive) 8; поздних (late) 4; своё поведение у 7. Все имена мужского рода.

| id | Имя | zone | bonus | status | leaves | Флаги | Где (типы этажей) |
|---|---|---|---|---|---|---|---|
| mg_book | Летучая книга | fan | −1 | — | mg_ink | | stacks, reading, inkworks, gallery |
| mg_inkling | Чернильник | front | 0 | — | mg_ink | onKilled | stacks, inkworks, archive, duel, spire |
| mg_shusher | Шикун | fan | 0 | powerless | seal | late | reading, archive, duel |
| mg_bookworm | Книжный червь | passive | 1 | — | — | onKilled | stacks, reading, beds |
| mg_gargoyle | Горгулья | passive | 3 | — | — | | stacks, archive, stairs, spire |
| mg_mimicbook | Книга-мимик | passive | 2 | — | — | reward = "maxhp" | stacks, inkworks, archive |
| mg_quill | Перо-самописец | passive | 0 | — | — | late, onTurn | reading, inkworks, gallery |
| mg_ghost | Бледный ученик | passive | 2 | — | — | onStep | reading, darkwood, stairs, gallery, spire |
| mg_vine | Хлыст-лиана | front | 0 | — | mg_seed | | beds, dome, thorns |
| mg_pod | Плевун-стручок | fan | −1 | poison | mg_seed | | beds, dome, darkwood |
| mg_bramble | Колючий побег | front | −1 | — | — | (растёт из Семени) | beds, dome, thorns |
| mg_toad | Бородавочник | passive | 1 | poison | — | | beds, dome, thorns |
| mg_wisp | Блуждающий огонёк | fan | −1 | — | mg_cinder | onTurn | dome, thorns, darkwood, stairs |
| mg_wolf | Лунный волк | front | 0 | — | bones | late, grow | thorns, darkwood |
| mg_armor | Пустые латы | passive | 2 | — | — | onKilled | stairs, gallery, duel |
| mg_portrait | Портрет со взглядом | passive | 1 | — | — | onKilled | stairs, gallery, spire |
| mg_duelist | Дуэлянт-тень | fan | 0 | — | mg_rune | late, mirror | duel, spire |
| mg_acolyte | Ученик тьмы | fan | 0 | mg_haunt | mg_rune | | inkworks, archive, darkwood, duel, spire |

~~~lua
enemies = {
  mg_book = { name = "Летучая книга", zone = "fan", bonus = -1, leaves = "mg_ink" },
  mg_inkling = { name = "Чернильник", zone = "front", leaves = "mg_ink",
    desc = "Павший от умения, клинка или предмета оставляет зелье маны 2",
    onKilled = function(s, card, info, G)
      if info.by == "effect" and G.beforeBoss(s, info.row) then
        G.setCard(s, info.row, info.col, { kind = "mana", v = 2 })
      end
    end },
  mg_shusher = { name = "Шикун", zone = "fan", status = "powerless", late = true, leaves = "seal" },
  mg_bookworm = { name = "Книжный червь", zone = "passive", bonus = 1,
    desc = "Победа даёт +2 маны",
    onKilled = function(s, card, info, G) G.addMana(s, 2, "mg_bookworm") end },
  mg_gargoyle = { name = "Горгулья", zone = "passive", bonus = 3 },
  mg_mimicbook = { name = "Книга-мимик", zone = "passive", bonus = 2, reward = "maxhp",
    desc = "Притворяется книгой. Победа даёт +1 к макс. здоровью" },
  mg_quill = { name = "Перо-самописец", zone = "passive", late = true,
    desc = "Каждые 2 хода дописывает слабейшему видимому монстру +1 (до +2)",
    onTurn = function(s, card, r, c, G)
      if s.turn % 2 ~= 0 then return end
      local best
      G.forVisibleEnemies(s, function(e, er, ec)
        if e ~= card and (not best or e.v < best.v) then best = e end
      end)
      if best then
        best.base = best.base or best.v
        if best.v < best.base + 2 then best.v = best.v + 1 end
      end
    end },
  mg_ghost = { name = "Бледный ученик", zone = "passive", bonus = 2,
    desc = "Бесплотный: бой с ним стоит половину его силы",
    onStep = function(s, card, col, G) return math.ceil(card.v / 2) end },
  mg_vine = { name = "Хлыст-лиана", zone = "front", leaves = "mg_seed" },
  mg_pod = { name = "Плевун-стручок", zone = "fan", bonus = -1, status = "poison", leaves = "mg_seed" },
  mg_bramble = { name = "Колючий побег", zone = "front", bonus = -1, desc = "Вырастает из Семени" },
  mg_toad = { name = "Бородавочник", zone = "passive", bonus = 1, status = "poison" },
  mg_wisp = { name = "Блуждающий огонёк", zone = "fan", bonus = -1, leaves = "mg_cinder",
    desc = "Сбивает с пути: каждый ход может поменяться местами с соседней картой",
    onTurn = function(s, card, r, c, G)
      if not G.RNG.chance(s.rng, 0.5) then return end
      local opts = {}
      for _, nc in ipairs({ c - 1, c + 1 }) do
        local o = s.board[r][nc]
        if o and o.kind ~= "enemy" and o.kind ~= "boss" and o.kind ~= "none" and o.kind ~= "shrine" then
          opts[#opts + 1] = nc
        end
      end
      if #opts == 0 then return end
      local nc = G.RNG.pick(s.rng, opts)
      local other = s.board[r][nc]
      G.setCard(s, r, nc, card); G.setCard(s, r, c, other)
    end },
  mg_wolf = { name = "Лунный волк", zone = "front", grow = true, late = true, leaves = "bones" },
  mg_armor = { name = "Пустые латы", zone = "passive", bonus = 2,
    desc = "Победа шагом даёт +2 к броне",
    onKilled = function(s, card, info, G) if info.by == "step" then G.addArmor(s, 2, "mg_armor") end end },
  mg_portrait = { name = "Портрет со взглядом", zone = "passive", bonus = 1,
    desc = "Победа даёт 3 золота: позолоченная рама",
    onKilled = function(s, card, info, G) G.addGold(s, 3, "mg_portrait") end },
  mg_duelist = { name = "Дуэлянт-тень", zone = "fan", mirror = true, late = true, leaves = "mg_rune" },
  mg_acolyte = { name = "Ученик тьмы", zone = "fan", status = "mg_haunt", leaves = "mg_rune" },
}
~~~

Заметки:
- Чернильник: onKilled вызывается, когда клетка уже стала path с drop = true, поэтому G.setCard просто заменяет добычу на зелье маны.
- Огонёк меняется местами только в своём ряду и только с не-монстром. Если он стоит в ряду 1 — герой видит новую раскладку перед шагом (onTurn идёт в фазе монстров, после ударов).
- Бледный ученик: бой стоит половину силы (вверх), трофеи — как обычно.
- Перо: в описании карты и тултипе — «дописывает слабейшему».

---

## 7. Боссы

Сила: боссы этажей — G.BOSS_BASE + глубина, финальные — 16 + bonus. Вещей для Комнаты боссы этажей не дают.

| id | Имя | Башня | trait | desc | final / bonus |
|---|---|---|---|---|---|
| mg_bookgolem | Книжный голем | Библиотека | pierce | Половина удара проходит сквозь броню | |
| mg_archivist | Смотритель архива | Библиотека | mg_hush | Пока виден, гасит 1 ману каждый ход | |
| mg_strangler | Дуб-душитель | Теплицы | mg_sow | Пока виден, каждые 2 хода сажает Семя впереди | |
| mg_packlord | Вожак стаи | Теплицы | summon, minion = "mg_wolf" | Пока виден, зовёт лунных волков | |
| mg_stoneguard | Каменный страж | Залы | melt | Пока виден, раскалывает броню героя: −1 за ход | |
| mg_phantom | Призрачный дуэлянт | Залы | mg_riposte | Пока виден, каждое умение героя ранит его на 2 | |
| mg_keeper | Хранитель запретных книг | Библиотека | mg_pages | Пока виден, каждые 2 хода оживляет книгу впереди | final, bonus 2 |
| mg_rootking | Царь-корень | Теплицы | mg_scream | Пока виден, каждые 3 хода кричит: все видимые монстры +1 | final, bonus 2 |
| mg_darkmaster | Тёмный магистр | Залы | mg_shadow | Пока виден, насылает Наваждение +1 за ход и каждые 3 хода сила +1 | final, bonus 3 |

~~~lua
-- клетки впереди босса, куда можно что-то положить
local function freeCells(s, bossRow, G, kinds)
  local cells = {}
  for r = 1, bossRow - 1 do
    for c = 1, 3 do
      local k = s.board[r][c].kind
      if kinds[k] and not (k == "trace" and s.board[r][c].id == "mg_seed") then cells[#cells + 1] = { r, c } end
    end
  end
  return cells
end
local SOFT = { path = true, trace = true }

traits = {
  mg_hush = { turn = function(s, boss, r, G)
    if s.hero.mana > 0 then G.addMana(s, -1, "boss") end end },
  mg_sow = { turn = function(s, boss, r, G)
    if s.turn % 2 ~= 0 then return end
    local cells = freeCells(s, r, G, { path = true, trace = true, gold = true })
    if #cells == 0 then return end
    local cell = G.RNG.pick(s.rng, cells)
    G.setCard(s, cell[1], cell[2], { kind = "trace", id = "mg_seed", v = 0 }) end },
  mg_riposte = {},  -- действие — в хуке башни Залов onPowerUse (трейту нужен только desc)
  mg_pages = { turn = function(s, boss, r, G)
    if s.turn % 2 ~= 0 or r < 2 then return end
    local cells = freeCells(s, r, G, SOFT)
    if #cells == 0 then return end
    local cell = G.RNG.pick(s.rng, cells)
    G.setCard(s, cell[1], cell[2], { kind = "enemy", id = "mg_book", v = 1 + math.floor(s.level.depth / 2), zone = "fan" }) end },
  mg_scream = { turn = function(s, boss, r, G)
    if s.turn % 3 ~= 0 then return end
    G.forVisibleEnemies(s, function(e) e.v = e.v + 1 end)
    G.note(s, "Царь-корень кричит: монстры +1", { sound = "deny" }) end },
  mg_shadow = { turn = function(s, boss, r, G)
    G.addStatus(s, "mg_haunt", 1)
    if s.turn % 3 == 0 then boss.v = boss.v + 1 end end },
}
~~~
- Описания трейтов (desc в таблице bosses) — простым языком, как выше.
- Царь-корень в паре с Корнем-крикуном: сильное лечение у его ряда стоит дороже. Тёмный магистр в паре с Наваждением: перед ним полезно держать броню.

---

## 8. Предметы забега

Набор сезона — **«Чародейство»** (mg_set). Предметы только в этом сезоне (season ставится паком), в Школе магии выпадают чаще обычных — как «Зима» в Новогоднем. Башенные предметы тоже входят в набор (как Барабан и Снежинка в «Зиме»): так у набора 14 предметов, а 4 штуки собираются за забег реально.

Сравнение по силе: Осколок маны (+1 маны за этаж, common), Батарея маны (+1 маны после умения, rare), Перегрузка (epic), Око бури / Руна близнецов (legendary).

### 8.1. Основа набора (8)

| id | Имя | Редкость | Описание (desc) | Иконка |
|---|---|---|---|---|
| mg_wand | Ученическая палочка | common | Первое умение на этаже даёт +3 к броне | mg_i_wand |
| mg_inkpot | Чернильница | common | Слепота проходит на 1 быстрее\nПри Слепоте +2 маны | mg_i_inkpot |
| mg_feather | Совиное перо | common | В начале этажа +1 маны и +3 золота | mg_i_feather |
| mg_vial | Флакон с искрами | rare | Зелья здоровья дают +2 маны | mg_i_vial |
| mg_robe | Мантия ученика | rare | Пока маны 5 и больше, удары монстров слабее на 1 | mg_i_robe |
| mg_hourglass | Песочные часы | rare | Каждый 5-й ход: +1 маны и +1 к броне | mg_i_hourglass |
| mg_grimoire | Гримуар | epic, unique | Каждое 3-е умение возвращает потраченную ману | mg_i_grimoire |
| mg_staff | Посох архимага | legendary, unique | Каждое умение ещё и наносит 3 урона сильнейшему видимому монстру или боссу | mg_i_staff |

~~~lua
items = {
  mg_wand = { name = "Ученическая палочка", rarity = "common", set = "mg_set", icon = "mg_i_wand",
    desc = "Первое умение на этаже даёт +3 к броне",
    hooks = { onPowerUse = function(s, ctx, n, G)
      if s.flags.mg_wand ~= s.level.idx then s.flags.mg_wand = s.level.idx; G.addArmor(s, 3 * n, "mg_wand") end end } },
  mg_inkpot = { name = "Чернильница", rarity = "common", set = "mg_set", icon = "mg_i_inkpot",
    desc = "Слепота проходит на 1 быстрее\nПри Слепоте +2 маны", mods = { blindDecay = 1 },
    hooks = { onStatusGained = function(s, ctx, n, G) if ctx.status == "blind" then G.addMana(s, 2 * n, "mg_inkpot") end end } },
  mg_feather = { name = "Совиное перо", rarity = "common", set = "mg_set", icon = "mg_i_feather",
    desc = "В начале этажа +1 маны и +3 золота",
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, n, "mg_feather"); G.addGold(s, 3 * n, "mg_feather") end } },
  mg_vial = { name = "Флакон с искрами", rarity = "rare", set = "mg_set", icon = "mg_i_vial",
    desc = "Зелья здоровья дают +2 маны",
    hooks = { onPickCard = function(s, ctx, n, G) if ctx.kind == "potion" then G.addMana(s, 2 * n, "mg_vial") end end } },
  mg_robe = { name = "Мантия ученика", rarity = "rare", set = "mg_set", icon = "mg_i_robe",
    desc = "Пока маны 5 и больше,\nудары монстров слабее на 1",
    hooks = { beforeDamage = function(s, ctx, n, G)
      if ctx.src == "enemy" and s.hero.mana >= 5 then ctx.amount = math.max(0, ctx.amount - n) end end } },
  mg_hourglass = { name = "Песочные часы", rarity = "rare", set = "mg_set", icon = "mg_i_hourglass",
    desc = "Каждый 5-й ход: +1 маны и +1 к броне",
    hooks = { onTurnEnd = function(s, ctx, n, G)
      if s.turn % 5 == 4 then G.addMana(s, n, "mg_hourglass"); G.addArmor(s, n, "mg_hourglass") end end } },
  mg_grimoire = { name = "Гримуар", rarity = "epic", unique = true, set = "mg_set", icon = "mg_i_grimoire",
    desc = "Каждое 3-е умение возвращает потраченную ману",
    hooks = { onPowerUse = function(s, ctx, n, G)
      s.flags.mg_grim = (s.flags.mg_grim or 0) + 1
      if s.flags.mg_grim % 3 == 0 then G.addMana(s, G.powerCost(s), "mg_grimoire") end end } },
  mg_staff = { name = "Посох архимага", rarity = "legendary", unique = true, set = "mg_set", icon = "mg_i_staff",
    desc = "Каждое умение ещё и наносит 3 урона\nсильнейшему видимому монстру или боссу",
    hooks = { onPowerUse = function(s, ctx, n, G)
      local best
      G.forVisibleEnemies(s, function(e, r, c) if not best or e.v > best.v then best = { r = r, c = c, v = e.v } end end)
      for r = 1, G.visibleRows(s) do
        local b = s.board[r][1]
        if b.kind == "boss" and b.v > 0 and (not best or b.v > best.v) then best = { r = r, c = 1, v = b.v } end
      end
      if best then G.hitEnemy(s, best.r, best.c, 3 * n, "item") end end } },
}
~~~
- Посох бьёт с src = "item": зеркальные монстры (Дуэлянт-тень) его не отражают. Гримуар возвращает ману по текущей цене умения.

### 8.2. Предметы башен (по 2, тоже набор «Чародейство»)

| id | Имя | Башня | Редкость | Описание | Иконка |
|---|---|---|---|---|---|
| mg_bookmark | Закладка | Библиотека | common | Запретная книга даёт на 2 маны больше и 1 броню | mg_i_bookmark |
| mg_glasses | Очки для чтения | Библиотека | rare, unique | Наваждение не действует: вместо него +1 к броне | mg_i_glasses |
| mg_shears | Садовые ножницы | Теплицы | common | Сорванное Семя лечит на 2 больше и даёт 1 маны | mg_i_shears |
| mg_plugs | Восковые затычки | Теплицы | rare, unique | Крик Корня-крикуна и Царя-корня не действует; Корень лечит на 3 больше | mg_i_plugs |
| mg_banister | Резные перила | Залы | common | +1 к броне при каждом повороте лестниц | mg_i_banister |
| mg_hallmap | Карта коридоров | Залы | rare, unique | Поворот лестниц наносит 2 урона всем видимым монстрам | mg_i_hallmap |

~~~lua
  mg_bookmark = { name = "Закладка", rarity = "common", set = "mg_set", icon = "mg_i_bookmark",
    desc = "Запретная книга даёт на 2 маны больше\nи 1 к броне", mods = { tomeMana = 2 },
    hooks = { mg_onTome = function(s, ctx, n, G) G.addArmor(s, n, "mg_bookmark") end } },
  mg_glasses = { name = "Очки для чтения", rarity = "rare", unique = true, set = "mg_set", icon = "mg_i_glasses",
    desc = "Наваждение не действует:\nвместо него +1 к броне", mods = { hauntWard = 1 },
    hooks = { onStatusGained = function(s, ctx, n, G)
      if ctx.status == "mg_haunt" then s.hero.st.mg_haunt = 0; G.addArmor(s, 1, "mg_glasses") end end } },
  mg_shears = { name = "Садовые ножницы", rarity = "common", set = "mg_set", icon = "mg_i_shears",
    desc = "Сорванное Семя лечит на 2 больше\nи даёт 1 маны", mods = { seedHeal = 2, seedMana = 1 } },
  mg_plugs = { name = "Восковые затычки", rarity = "rare", unique = true, set = "mg_set", icon = "mg_i_plugs",
    desc = "Крик Корня-крикуна и Царя-корня\nне действует. Корень лечит на 3 больше", mods = { rootMuffle = 1, rootHeal = 3 } },
  mg_banister = { name = "Резные перила", rarity = "common", set = "mg_set", icon = "mg_i_banister",
    desc = "+1 к броне при каждом повороте лестниц",
    hooks = { mg_onStairs = function(s, ctx, n, G) G.addArmor(s, n, "mg_banister") end } },
  mg_hallmap = { name = "Карта коридоров", rarity = "rare", unique = true, set = "mg_set", icon = "mg_i_hallmap",
    desc = "Поворот лестниц наносит 2 урона\nвсем видимым монстрам",
    hooks = { mg_onStairs = function(s, ctx, n, G) G.damageVisibleEnemies(s, 2 * n, "mg_hallmap") end } },
~~~
- Трейт mg_scream проверяет затычки: if G.mod(s, "rootMuffle") > 0 then return end.
- Свои хуки mg_onTome, mg_onStairs, mg_onSeed зовутся паком через G.fire — ядро их не знает, и это нормально.
- Башенные предметы (желательно) выпадают только в своей башне; если в паке нет такого поля — пусть падают во всём сезоне: без своей механики они просто слабые, как Снежинка вне Пещер.

### 8.3. Бонусы набора

~~~lua
sets = { mg_set = { name = "Чародейство", bonuses = {
  { need = 2, desc = "+1 маны от зелий маны и +1 маны в начале этажа", mods = { manaBonus = 1 },
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, 1, "set_mg") end } },
  { need = 4, desc = "Умение дешевле на 1; после умения +1 к броне", mods = { powerCost = -1 },
    hooks = { onPowerUse = function(s, ctx, n, G) G.addArmor(s, 1, "set_mg") end } },
} } }
~~~

Синергии внутри сезона: мана из Запретных книг → умения → Палочка/Посох/Гримуар/набор на 4. Мантия ученика гасит Наваждение, пока маны много. Чернильница превращает кляксы Летучих книг в ману. Ножницы и Флакон дают ману в Теплицах, Перила и Карта — броню и урон в Залах.

---

## 9. Вещи для Комнаты (24)

Падают с финального босса своей башни (обычные/редкие/золотые — по сложности). По 8 на башню: 5 common, 2 rare, 1 gold. Размеры в px — для изометрии 54×27 на клетку (ширина спрайта ≈ (w + d) × 27). Стиль — как у пака Комнаты: чёткая тёмная обводка, плоские грани (верх светлее, левая средне, правая темнее), детали пикселями.

### Полночная библиотека (src = "mg_library")

| id | Имя | kind | w×d | rarity | Картинка |
|---|---|---|---|---|---|
| mg_r_bookcase | Высокий книжный шкаф | floor | 2×1 | common | ~81×140. Тёмный орех (96,60,36), 5 полок с корешками бордо/индиго/зелёный/пергамент, резной верх, на одной полке — свеча. |
| mg_r_lectern | Пюпитр для книг | floor | 1×1 | common | ~54×64. Наклонная подставка на одной ноге-колонне, раскрытая книга (пергамент), ленточка-закладка бордо. |
| mg_r_candles | Подсвечник с оплывшими свечами | small | 1×1 | common | ~20×26. Бронзовый тройной подсвечник, 3 свечи разной высоты, наплывы воска, жёлтые огоньки (244,186,72). |
| mg_r_tomes | Стопка фолиантов | small | 1×1 | common | ~22×18. 4 толстые книги вкривь, переплёты бордо/индиго/коричневый, бронзовые уголки. |
| mg_r_ladder | Библиотечная лесенка | floor | 1×1 | common | ~40×90. Деревянная приставная лесенка на колёсиках, 5 ступенек, тень на полу. |
| mg_r_globe | Звёздный глобус | floor | 1×1 | rare | ~44×70. Бронзовая подставка-тренога, тёмно-синий шар с золотыми точками-звёздами и кольцом-меридианом. |
| mg_r_floatbooks | Парящие книги | wall | 1×1 | rare (high = true) | ~40×40. Три раскрытые книги, как птицы, с размытыми листами, лёгкий голубой отсвет под ними. |
| mg_r_chained | Книга на цепи | floor | 1×1 | gold | ~54×80. Каменная тумба-постамент, огромная книга в золотом окладе, цепь к постаменту, над книгой — золотые искры. |

### Ночные теплицы (src = "mg_greenhouse")

| id | Имя | kind | w×d | rarity | Картинка |
|---|---|---|---|---|---|
| mg_r_fern | Папоротник в кадке | floor | 1×1 | common | ~44×60. Деревянная кадка с обручами, пышные листья (62,152,96)/(120,200,120). |
| mg_r_seedbox | Ящик с рассадой | floor | 2×1 | common (surface = 14) | ~81×40. Длинный дощатый ящик, ряды ростков, воткнутые таблички. |
| mg_r_wateringcan | Медная лейка | small | 1×1 | common | ~22×18. Бронзовая (168,112,58) лейка с длинным носиком, блик. |
| mg_r_glowshrooms | Светящиеся грибы | small | 1×1 | common | ~20×16. Кучка из 3 бирюзовых грибов на пне, голубое свечение. |
| mg_r_mossrug | Моховой ковёр | carpet | 3×2 | common | плоский ромб ~135×68. Зелёный мох с пятнами клевера и мелкими белыми цветами. |
| mg_r_terrarium | Стеклянная оранжерейка | floor | 1×1 | rare | ~44×62. Шестигранный стеклянный домик (150,214,230 с прозрачностью-штриховкой) на бронзовой ножке, внутри — лиана. |
| mg_r_rootpot | Горшок с Корнем-крикуном | small | 1×1 | rare | ~22×24. Глиняный горшок, из земли торчит бурый корень с двумя ручками-отростками и сердитыми листьями-бровями (не младенец!). |
| mg_r_moontree | Лунное деревце | floor | 2×2 | gold | ~108×120. Серебристый ствол, листья голубые и белые, на ветвях — золотые плоды-фонарики; кольцо светлых камней у корня. |

### Блуждающие залы (src = "mg_halls")

| id | Имя | kind | w×d | rarity | Картинка |
|---|---|---|---|---|---|
| mg_r_armor | Рыцарские латы | floor | 1×1 | common | ~40×86. Стальные латы на подставке (118,124,150), в руке — алебарда, щель шлема тёмная. |
| mg_r_portrait | Портрет в раме | wall | 1×1 | common | ~34×42. Золотая рама, тёмный фон, силуэт в чепце, глаза-точки чуть светятся. |
| mg_r_banner | Знамя академии | wall | 1×1 | common (high = true) | ~28×56. Вертикальное полотнище индиго с пергаментной каймой, герб — открытая книга со звездой (наш, ни один из «факультетских»). |
| mg_r_cauldron | Котёл на треноге | floor | 1×1 | common | ~46×46. Чёрный чугунный котёл, зелёное варево, пузыри, под ним угли. |
| mg_r_runner | Ковровая дорожка | carpet | 4×1 | common | плоская полоса ~135×68. Бордо (122,34,52) с золотым узором по краю. |
| mg_r_hourglass | Песочные часы | small | 1×1 | rare | ~18×28. Одни бронзовые часы, светлый песок, без самоцветов и без четырёх цветов. |
| mg_r_owlperch | Сова на жёрдочке | floor | 1×1 | rare (back = true) | ~40×72. Т-образная жёрдочка, бурая неясыть (168,112,58 + 226,206,160 пятна), письмо в клюве. |
| mg_r_fireplace | Камин с гербом | floor | 2×1 | gold | ~81×110. Каменный камин, золотой огонь, над топкой — герб «книга со звездой», на полке — свечи и часы. |

---
## 10. Арт-бриф

Стиль 0x72 DungeonTileset II: обводка (34,34,34), 3–4 тона на цвет, свет сверху-слева. Монстры 16×16..18×20, боссы 28–34 px, иконки 16×16 (рисунок 12–14 px). Анимация покоя — 4 кадра (_anim_f0..f3): 0–1 как есть, 2–3 — «вдох» (верх на 1 px ниже) или своя, указана ниже. Перекраска 0x72 (CC0, assets/0x72) — где указано.

### Монстры

| Спрайт | Размер | Силуэт, цвета, деталь | Анимация покоя |
|---|---|---|---|
| mg_book | 16×14 | Раскрытая книга-«птица», переплёт бордо, листы пергамент, на развороте — чернильный глаз | обложки машут вверх-вниз (крылья) |
| mg_inkling | 16×16 | Перекраска muddy: капля-клякса индиго (28,26,54)→(88,52,132), два белых глаза, перо торчит из макушки | капля оседает и тянется вверх |
| mg_shusher | 16×18 | Худой дух в сером балахоне, палец у губ, вместо лица тень с двумя голубыми точками | палец у губ, балахон колышется |
| mg_bookworm | 16×12 | Перекраска slug: пухлый червь цвета пергамента, на голове очки-полоски (не круглые), из пасти лист | ползёт на месте, сжимаясь |
| mg_gargoyle | 18×20 | Перекраска chort/imp: камень (74,78,104)/(118,124,150), сложенные крылья, сидит на корточках | стоит неподвижно, на f2–f3 мигают жёлтые глаза |
| mg_mimicbook | 16×16 | Толстая закрытая книга бордо с бронзовыми уголками; на f2–f3 приоткрыта, внутри — зубы и язык (без меха и глаз сверху) | приоткрывается и захлопывается |
| mg_quill | 14×18 | Белое перо-самописец в чернильнице, кончик капает индиго | перо выводит завиток (кончик ходит влево-вправо) |
| mg_ghost | 16×18 | Полупрозрачный ученик в мантии: голубой (150,214,230)/(92,150,180), на 50% штриховки, книга под мышкой | плывёт вверх-вниз на 1 px |
| mg_vine | 16×18 | Зелёная лиана из земли, на конце — цветок-пасть с шипами | хлыст покачивается |
| mg_pod | 16×16 | Пузатый стручок на стебле (62,152,96), раскрытая щель с ядовито-жёлтыми семенами | «вдох» — стручок раздувается |
| mg_bramble | 14×14 | Маленький колючий росток, два листа, красные шипы | дрожит |
| mg_toad | 16×14 | Перекраска swampy: бурая бородавчатая жаба, жёлтое горло | горло раздувается |
| mg_wisp | 12×14 | Шарик огня (244,186,72) с голубым ядром и хвостиком | мерцает: ядро меняет размер, хвостик колеблется |
| mg_wolf | 18×16 | Серо-синий волк с белой «лунной» грудью, светлые глаза | дышит, хвост покачивается |
| mg_armor | 16×20 | Перекраска knight_m: сталь (118,124,150), щель шлема пустая и тёмная, без лица | на f2 шлем чуть поворачивается |
| mg_portrait | 16×18 | Золотая рама, внутри тёмный силуэт в старинном воротнике | глаза двигаются влево-вправо |
| mg_duelist | 16×18 | Перекраска wizzard_m: силуэт-тень (40,30,70), в руке тонкий жезл с голубой искрой, белая обводка внутри как зеркальный блик | искра на жезле мигает |
| mg_acolyte | 16×18 | Перекраска wizzard_m: глубокий капюшон фиолет (88,52,132), под капюшоном — две фиолетовые точки, на груди руна | руна пульсирует |

### Боссы

| Спрайт | Размер | Описание | Перекраска |
|---|---|---|---|
| mg_bookgolem | 30×32 | Голем из стопок книг, руки — толстые фолианты, голова — сундучок с глазницами-закладками | big_zombie → пергамент/бордо/бронза |
| mg_archivist | 28×32 | Высокий сутулый старик-дух в мантии индиго, свеча в руке, связка ключей на поясе | necromancer → индиго/пергамент, огонёк свечи (244,186,72) |
| mg_strangler | 32×34 | Кряжистый дуб с лицом в коре, ветви-руки с лианами, корни-ноги | своё; кора (96,60,36), листья (32,92,60) |
| mg_packlord | 32×28 | Крупный волк, вздыбленная грива, шрамы, луна-пятно на лбу | своё; как mg_wolf, но тёмнее и крупнее |
| mg_stoneguard | 30×34 | Каменный рыцарь-статуя с двуручным мечом, мох в трещинах | ogre → камень (74,78,104)/(118,124,150), мох (62,152,96) |
| mg_phantom | 28×32 | Призрачный фехтовальщик в плаще, рапира, тело голубое полупрозрачное | big_demon → голубой (150,214,230)/(92,150,180), штриховка |
| mg_keeper | 32×34 | Огромная фигура в мантии бордо, вместо головы — раскрытая книга с горящими строками; вокруг 2 летучие книги | своё |
| mg_rootking | 32×34 | Исполинский бурый корень с короной из листьев, раскрытый крикливый рот, ручки-отростки | своё; бурый (110,70,36), зелёный венец |
| mg_darkmaster | 32×34 | Высокий маг в чёрно-фиолетовой мантии, капюшон с двумя рогами-острыми краями, посох с фиолетовым кристаллом, глаза — фиолетовый свет. Без змей и черепов, лицо скрыто | necromancer → (28,26,54)/(88,52,132)/(150,92,196) |

Анимация боссов: 4 кадра «вдох»; у mg_keeper книги кружат, у mg_darkmaster пульсирует кристалл посоха.

### Иконки предметов (16×16)

| Спрайт | Описание |
|---|---|
| mg_i_wand | Прямая светлая деревянная палочка, на конце золотая искра (не узнаваемые палочки из фильмов) |
| mg_i_inkpot | Стеклянная чернильница индиго с пером |
| mg_i_feather | Бурое совиное перо в пятнышках |
| mg_i_vial | Круглый флакон с пробкой, внутри голубые искры |
| mg_i_robe | Сложенная мантия индиго с пергаментной каймой |
| mg_i_hourglass | Бронзовые песочные часы, светлый песок |
| mg_i_grimoire | Толстая книга фиолет (150,92,196) с застёжкой и звездой на обложке |
| mg_i_staff | Резной посох с золотым кристаллом и искрами |
| mg_i_bookmark | Лента-закладка бордо с кисточкой |
| mg_i_glasses | Прямоугольные очки-половинки на цепочке (НЕ круглые) |
| mg_i_shears | Садовые ножницы с зелёными ручками |
| mg_i_plugs | Две жёлтые восковые затычки |
| mg_i_banister | Кусок перил с резным шаром-навершием, бронза/дерево |
| mg_i_hallmap | Свёрнутый пергамент с нарисованной винтовой лестницей (без следов шагов) |

### Карты, следы, святилище, сезон

| Спрайт | Размер | Описание |
|---|---|---|
| mg_c_tome | 16×16 | Книга в цепях, фиолетовое свечение из щели между страниц |
| mg_c_root | 16×16 | Корень с листьями и открытым ртом, вокруг — три дуги крика |
| mg_c_lever | 16×16 | Бронзовый рычаг на каменной плитке, стрелка-полукруг вправо |
| mg_t_ink | 16×16 | Клякса индиго с брызгами |
| mg_t_seed | 16×16 | Семечко с ростком, у земли — 2 точки-кружка (видно, что живое); вариант mg_t_seed_old (возраст 1) — росток длиннее, можно для подсказки |
| mg_t_cinder | 16×16 | Тлеющие угольки с золотыми искрами |
| mg_t_rune | 16×16 | Фиолетовая руна-круг с тремя чертами, на камне |
| mg_owlery | 32×32 | Святилище Совятня: деревянная жёрдочка-домик, бурая неясыть, ящик с письмами, свеча. Анимация: сова моргает и поворачивает голову |
| mg_owl | 32×32 | Карточка сезона: бурая неясыть в полёте с письмом (печать — звезда, не герб), фон ночной |
| mg_s_haunt | 16×16 | (если клиент рисует значки статусов) фиолетовый глаз в дымке |

Портреты башен (если для карточек уровней нужны отдельные картинки): mg_tw_library — книжный шкаф и свеча; mg_tw_greenhouse — стеклянная теплица под луной; mg_tw_halls — винтовая лестница и шпиль.

---

## 11. client/seasons/magic.lua

~~~lua
return {
  enemy = {
    mg_book = "mg_book", mg_inkling = "mg_inkling", mg_shusher = "mg_shusher", mg_bookworm = "mg_bookworm",
    mg_gargoyle = "mg_gargoyle", mg_mimicbook = "mg_mimicbook", mg_quill = "mg_quill", mg_ghost = "mg_ghost",
    mg_vine = "mg_vine", mg_pod = "mg_pod", mg_bramble = "mg_bramble", mg_toad = "mg_toad", mg_wisp = "mg_wisp",
    mg_wolf = "mg_wolf", mg_armor = "mg_armor", mg_portrait = "mg_portrait", mg_duelist = "mg_duelist", mg_acolyte = "mg_acolyte",
  },
  boss = {
    mg_bookgolem = { "mg_bookgolem" }, mg_archivist = { "mg_archivist" }, mg_strangler = { "mg_strangler" },
    mg_packlord = { "mg_packlord" }, mg_stoneguard = { "mg_stoneguard" }, mg_phantom = { "mg_phantom" },
    mg_keeper = { "mg_keeper" }, mg_rootking = { "mg_rootking" }, mg_darkmaster = { "mg_darkmaster" },
  },
  trace = { mg_ink = "mg_t_ink", mg_seed = "mg_t_seed", mg_cinder = "mg_t_cinder", mg_rune = "mg_t_rune" },
  kind = { mg_tome = "mg_c_tome", mg_root = "mg_c_root", mg_lever = "mg_c_lever" },
  shrine = "mg_owlery",
}
~~~

Описания карт для V.infoSpec / тултипов берутся из desc монстров, трейтов, следов и карт пака.

---

## 12. Баланс

Ориентир: на Обычной бот выигрывает 25–45% в среднем по героям (tools/check_season.sh magic). Сравнивать с Новогодним на тех же героях.

Ожидания по башням:
- **Библиотека** — чуть легче для героев-магов (много маны), тяжелее для Воина. Риск — Наваждение копится, если бот жадно берёт каждую книгу.
- **Теплицы** — средняя; Корень-крикун может сделать башню слишком лёгкой (сильное лечение).
- **Залы** — самая тяжёлая для бота (поворот ломает планирование), но дают Латы (броня) и Портреты (золото).

Какие числа крутить:

| Слишком тяжело | Слишком легко |
|---|---|
| mg_tome: Наваждение 2/3 → 2/2; мана 4 → 5 | вес mg_tome 4 → 3; Наваждение +1 на 3-й глубине |
| Семя прорастает через 2 → 3 хода (seedSlow); побег 1+d/2 → d/2 | Семя → 2 хода, побег +1; лечение Семени 2 → 1 |
| Лестницы: период 3 → 4 (stairSlow) | период 3 → 2 на глубине 6+ |
| bonus финальных боссов 2/2/3 → 1/1/2 | вес mg_root 3 → 2; лечение Корня 5+d/2 → 4+d/2 |
| Тёмный магистр: Наваждение каждые 2 хода | Царь-корень кричит каждые 2 хода |
| Горгулья bonus 3 → 2, Ученик тьмы fan → front | Огонёк меняется местами всегда (не 50%) |
| Посох 3 → 2 урона — если слишком силён, наоборот | Мантия: «маны 6 и больше» |

Порядок проверки: сначала каждая башня отдельно (CG_TOWER=mg_library и т.д.), потом крутить по одной ручке и сравнивать с прогоном до правки.

---

## 13. Все id спрайтов

**Атлас assets/seasons/magic/atlas.png** (у монстров и боссов — кадры <id>_anim_f0..f3):

- Монстры (18): mg_book, mg_inkling, mg_shusher, mg_bookworm, mg_gargoyle, mg_mimicbook, mg_quill, mg_ghost, mg_vine, mg_pod, mg_bramble, mg_toad, mg_wisp, mg_wolf, mg_armor, mg_portrait, mg_duelist, mg_acolyte
- Боссы (9): mg_bookgolem, mg_archivist, mg_strangler, mg_packlord, mg_stoneguard, mg_phantom, mg_keeper, mg_rootking, mg_darkmaster
- Иконки предметов (14): mg_i_wand, mg_i_inkpot, mg_i_feather, mg_i_vial, mg_i_robe, mg_i_hourglass, mg_i_grimoire, mg_i_staff, mg_i_bookmark, mg_i_glasses, mg_i_shears, mg_i_plugs, mg_i_banister, mg_i_hallmap
- Карты (3): mg_c_tome, mg_c_root, mg_c_lever
- Следы (4): mg_t_ink, mg_t_seed, mg_t_cinder, mg_t_rune (по желанию mg_t_seed_old)
- Святилище: mg_owlery (+ _anim_f0..f3)
- Карточка сезона: mg_owl
- По желанию: mg_s_haunt (значок статуса), mg_tw_library, mg_tw_greenhouse, mg_tw_halls (картинки башен)

**Атлас assets/seasons/magic/room.png** (каждая вещь — <id>_l и <id>_r; _r может быть зеркалом _l):

- Библиотека: mg_r_bookcase, mg_r_lectern, mg_r_candles, mg_r_tomes, mg_r_ladder, mg_r_globe, mg_r_floatbooks, mg_r_chained
- Теплицы: mg_r_fern, mg_r_seedbox, mg_r_wateringcan, mg_r_glowshrooms, mg_r_mossrug, mg_r_terrarium, mg_r_rootpot, mg_r_moontree
- Залы: mg_r_armor, mg_r_portrait, mg_r_banner, mg_r_cauldron, mg_r_runner, mg_r_hourglass, mg_r_owlperch, mg_r_fireplace

Итого: 18 монстров, 9 боссов (6 этажа + 3 финальных), 14 предметов (8 набора + 6 башенных), 3 вида карт, 4 следа, 1 статус, 24 вещи Комнаты.
