# Сезон «Тьма меж звёзд» (id = `void`, префикс `vd_`)

Дизайн-документ сезонного пака для версии «для друзей». По нему пишется `core/data/seasons/void.lua` (формат — docs/seasons/README.md), `client/seasons/void.lua` и арт `tools/art/void.py`.
Всё ниже — наше: имена, фракции, образы. Источник вдохновения — настольный варгейм о войне в далёком будущем; из него берём только **дух** (готика, черепа и свечи, фанатизм, безнадёжная война), а не его термины и узнаваемые эмблемы.

---

## 0. Исследование

### Что делает источник узнаваемым и любимым
1. **Неоготика как основа.** Мир — преувеличенные средневековые соборы, перенесённые в космос: набожное, боящееся смерти общество в вечной войне. ([aesdes.org](https://www.aesdes.org/2025/01/22/the-grim-darkness-of-the-far-future-a-look-into-the-aesthetic-of-warhammer-40k/), [Red Train Blog: от Солсбери к «мраку далёкого будущего»](https://alastair-ball.squarespace.com/art/2019/5/the-look-of-warhammer-40000-from-medieval-salisbury-to-the-grim-darkness-of-the-far-future))
2. **Корабли-соборы.** Километровые корабли со шпилями, контрфорсами, гигантскими черепами и статуями из золота, таранным носом; святые корабли паломнических флотов. ([TVTropes: Battlefleet Gothic](https://tvtropes.org/pmwiki/pmwiki.php/TabletopGame/BattlefleetGothic), [Lexicanum: Cathedral Ship](https://wh40k.lexicanum.com/wiki/Cathedral_Ship))
3. **Гримдарк — тон, а не сюжет.** Беспросветность, моральная серость, войне нет конца; герой — винтик, а не спаситель. Слово «гримдарк» стало названием поджанра. ([Wikipedia: Grimdark](https://en.wikipedia.org/wiki/Grimdark))
4. **Черепа везде.** Черепа на доспехах, кораблях, летающие черепа-дроны с линзами и антигравом; это уже мем «почему так много черепов». ([TVTropes W40k A–D](https://www.tvtropes.org/pmwiki/pmwiki.php/Warhammer40000/W40kTropesAToD), [BoLS: самые гримдарк вещи](https://www.belloflostsouls.net/?p=354382))
5. **Свитки и печати на броне.** Огромные воины в силовых доспехах, увешанные бумажными лентами с молитвами и восковыми печатями — вера как «смазка» для войны. ([wikipedia/grimdark-подборка, BoLS](https://belloflostsouls.net/?p=298536))
6. **Бессмертный правитель на троне** — живой труп на машине-троне, которому поклоняются как богу; символ застывшей, гниющей империи.
7. **Барочная грязь Джона Бланша.** Ограниченная палитра: грязно-красный, бурый, охра, чёрные тени, костяной белый; смесь средневекового доспеха, ренессансной иконы, викторианской гравюры и панка. ([Wikipedia: John Blanche](https://en.wikipedia.org/wiki/John_Blanche), [warhammerart.com: эволюция стилей](https://www.warhammerart.com/pages/the-evolution-of-warhammer-art-styles), [Goonhammer: дань Бланшу](https://www.goonhammer.com/man-myth-legend-goonhammer-pays-tribute-to-john-blanche))
8. **Три «надфракции»:** люди-империя, демоническая порча и чужие расы — от хохочущих зелёных громил до роя-пожирателя. ([Spikeybits: гайд по фракциям](https://spikeybits.com/guides/warhammer-40k-factions-armies-races), [Wargamer: фракции](https://www.wargamer.com/warhammer-40k/factions))
9. **Зелёные громилы — комедия и жестокость.** Орды, мусорная техника, любовь к драке ради драки; их любят как «comic relief». ([Wargamer: громилы](https://www.wargamer.com/warhammer-40k/orks), [Fandomwire: 10 смешных фактов](https://fandomwire.com/10-ork-facts-that-make-them-funniest-villains-of-warhammer-40k-universe/))
10. **Рой-пожиратель.** Живые корабли, бесконечные волны хитиновых тварей, которые съедают планеты подчистую; кислота, когти, кладки. ([Lexicanum: Bioships](https://wh40k.lexicanum.com/wiki/Bioships), [Warhammer Community: дизайн роя](https://www.warhammer-community.com/en-gb/articles/AaqhM4th/the-hive-mind-speaks-how-the-warhammer-studio-updated-classic-tyranids/))
11. **Культ машины.** Жрецы-киборги, которые молятся станкам, кадят ладаном над двигателями, заменяют плоть железом; техника — святыня, а знание утеряно. ([Warhammer Community: культ машин](https://www.warhammer-community.com/en-gb/articles/HUNPAc0m/starting-an-adeptus-mechanicus-army-in-warhammer-40000-everything-you-need-to-know-from-painting-to-lore/), [TVTropes: Mechanicus](https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/Warhammer40000Mechanicus))
12. **Тесные коридоры брошенных кораблей.** Абордаж в узких тёмных переходах, из вентиляции лезут твари — чистая клаустрофобия. Наше поле в 3 колонки идеально ложится на «коридор». ([Wikipedia: Space Hulk](https://en.wikipedia.org/wiki/Space_Hulk))
13. **Порча из изнанки мира.** Демоны и ересь, искушение силой: еретик сильнее, но платит душой. Отличная основа для механики «сила за цену».
14. **Абсурдный масштаб и чёрный юмор.** Всё доведено до гротеска (золотые статуи на кораблях, войны на тысячелетия) — фанаты любят это за самоиронию. ([Defector: «40k is cool»](https://defector.com/warhammer-40k-is-cool), [TVTropes: Analysis](https://www.tvtropes.org/pmwiki/pmwiki.php/Analysis/Warhammer40000))
15. **Свечи.** Тысячи свечей на алтарях, доспехах и пультах — свет веры в темноте. Даёт тёплые оранжевые акценты на холодном железе.

### Что общее и свободное (можно брать)
16. Силовая броня, бронированные рыцари-фанатики, корабли-соборы, готические арки и витражи — давние жанровые штампы научной фантастики и готики (Хайнлайн, «Дюна», космоопера).
17. Черепа, свечи, кадила, свитки, восковые печати, чётки — общая церковная и «memento mori» иконография.
18. Демоны, ересь, культисты, порча — общее фэнтези и хоррор.
19. Зелёные клыкастые громилы, собирающие технику из мусора, — общий троп (гоблины, тролли, «Безумный Макс»).
20. Рой насекомоподобных пришельцев, кислота, кладки, хитин — «Чужой», «Звёздный десант», общий хоррор-троп.
21. Механические культисты и киборги — общий киберпанк/«стимпанк-мистика».

### Что принадлежит правообладателю (брать НЕЛЬЗЯ)
22. Правообладатель активно защищает IP: зарегистрированы «40,000», «40K», почти все «Adeptus …», «Astra Militarum», «Battlefleet Gothic», «Black Library» и др.; есть регистрация SPACE MARINE для игр и миниатюр, был громкий спор с писательницей из-за «space marine». ([Justia: марки владельца](https://trademarks.justia.com/owners/games-workshop-limited-460838), [Resin Guild: список марок](https://resinguild.freshdesk.com/support/solutions/articles/204000060219-registered-trademarks-from-games-workshop), [IBTimes: спор о Space Marines](https://www.ibtimes.co.uk/space-marines-warhammer-ultramarines-hogarth-games-workshop-432520), [Techdirt](https://www.techdirt.com/articles/20130206/06521321890/games-workshop-proves-it-would-rather-bully-authors-than-be-culture-participant.shtml))
23. С 2021 года жёсткие правила для фанатского творчества (анимации, видео), фанатские проекты снимают. ([PC Gamer](https://pcgamer.com/games-workshop-is-trying-to-shut-down-fan-animations), [Spikeybits: новые правила IP](https://spikeybits.com/lookout-youtube-gw-just-updated-their-ip-guidelines/))
24. **Список запретов для этого пака** (ни в именах, ни в описаниях, ни в спрайтах): Император, Астартес, Адептус, Механикус, Хаос, варп, орки/орк (в их написании), тираниды, генокрады, гретчины, сервитор, сервочереп, болтер, цепной меч, керамит, примарх, инквизиция, комиссар, Омниссия, Терра, Золотой трон, железный нимб, розариус, печать чистоты, мир-улей, космический скиталец; аквила (двуглавый орёл), шестерня-череп пополам, восьмиконечная звезда, узнаваемые шлемы и наплечники-«горшки» конкретных орденов, их цвета и эмблемы.
25. **Наши замены:** Латник Обета (а не «десантник»), Пустота / Изнанка (а не «варп»), Скверна (а не «Хаос»), громилы (а не «орки»), Рой (а не «тираниды»), Культ Шестерни (а не «механикус»), череп-дрон (а не «сервочереп»), пилоклинок (а не «цепной меч»), город-шпиль (а не «мир-улей»).

---

## 1. Сезон

```lua
id = "void",
season = {
  name = "Тьма меж звёзд",
  about = "Вечная война в далёком будущем: корабль-собор, кузня-мир и город-шпиль под Роем. Свои монстры, набор «Обет» и вещи для Комнаты.",
  levels = { "vd_cathedral", "vd_forge", "vd_spire" },
  shrine = { name = "Реликварий", bg = { { 0.16, 0.1, 0.06 }, { 0.46, 0.3, 0.12 } } },
  sprite = "vd_card",
  bg = { { 0.07, 0.06, 0.1 }, { 0.3, 0.2, 0.14 } },
  fx = "ash",          -- пепел и искры свечей; в Кузне тоже уместно
  gifts = false,
}
```
- **Святилище — Реликварий**: каменный алтарь со свечами и черепом в золотой раке. Благословения — те же, что везде.
- **Общая идея**: у каждой башни своя «вера» — своя полезная карта и своя угроза. Скверна (корабль), Череп-дрон (кузня), Кладка (шпиль).

### Общие механики сезона (одна локальная таблица `COMMON`)
Статусы, следы и виды карт регистрируются на весь сезон. Хуки, которые оживляют статусы (Скверна, Череп-дрон, Кладки), — в **локальной таблице `COMMON`**, которую код подмешивает в `hooks` **каждой** башни. Так предметы набора, дающие Скверну или Череп-дрон, работают в любой башне сезона, а **карты** (Свеча, Череп-дрон, Кладка) встречаются только в своей башне (`cards` у башни).

```lua
local function strongest(s, G, noBoss)
  local best
  G.forVisibleEnemies(s, function(card, r, c)
    if (not noBoss or card.kind ~= "boss") and (not best or card.v > best.v) then best = { r = r, c = c, v = card.v } end
  end)
  return best
end
local function taint(s) return s.hero.st.vd_taint or 0 end

local COMMON = {
  -- Скверна: умение бьёт сильнейшего монстра ещё на половину Скверны
  onPowerUse = function(s, ctx, n, G)
    local k = math.floor(taint(s) / 2)
    if k > 0 then
      local b = strongest(s, G)
      if b then G.hitEnemy(s, b.r, b.c, k, "vd_taint"); G.note(s, "Скверна: +" .. k, { row = b.r, col = b.c, color = { 0.7, 0.4, 0.9 } }) end
    end
  end,
  -- Скверна 5+: атаки монстров сильнее на 1 (Чёрный псалом отключает)
  beforeDamage = function(s, ctx, n, G)
    if ctx.src == "enemy" and taint(s) >= 5 and G.mod(s, "vd_noTaintHarm") <= 0 then ctx.amount = ctx.amount + 1 end
  end,
  onTurnEnd = function(s, ctx, n, G)
    -- Череп-дрон: бьёт сильнейшего видимого монстра (не босса)
    if (s.hero.st.vd_servo or 0) > 0 then
      local b = strongest(s, G, true)
      if b then G.hitEnemy(s, b.r, b.c, 1 + G.mod(s, "vd_servoDmg"), "vd_servo") end
    end
    -- Кладки: см. §4.3 (vdEggsTurn)
    vdEggsTurn(s, G)
  end,
  onLevelStart = function(s, ctx, n, G) s.flags.vdEggs = {} end,
}
```
Если пак позволит сезонные хуки напрямую (`season.hooks`), `COMMON` переносится туда — поведение то же.

---

## 2. Статусы

| id | Имя | good | color | Правило (desc) |
|---|---|---|---|---|
| `vd_taint` | Скверна | false | {0.62, 0.32, 0.78} | «Скверна: умения бьют сильнейшего монстра ещё на половину Скверны. С 5 Скверны атаки монстров сильнее на 1. Слабеет на 1 за шаг» |
| `vd_servo` | Череп-дрон | true | {0.86, 0.7, 0.36} | «Череп-дрон: в конце хода бьёт сильнейшего видимого монстра на 1 (не босса). Слабеет на 1 за шаг» |

Оба убывают сами (без `noDecay`). Скверна — главный «соблазн» сезона: чем больше, тем сильнее умения и тем опаснее монстры.

---

## 3. Следы (traces)

| id | Имя | fx / apply | v | harmful | desc |
|---|---|---|---|---|---|
| `vd_rift` | Разрыв пустоты | fx = "vd_taint" | 2 | true | «Скверна +2» |
| `vd_scrap` | Лом | apply (ниже) | 1 | false | «+1 к броне. С Черепом-дроном — ещё +1 ход его работы» |
| `vd_acid` | Кислотная лужа | apply (ниже) | 2 | true | «−2 к броне» |

Встроенные, которыми тоже пользуемся: `puddle` (яд), `fog`, `seal`, `rubble`.

```lua
vd_scrap = { name = "Лом", v = 1, harmful = false, desc = "+1 к броне\nС Черепом-дроном — ещё +1 ход его работы",
  apply = function(s, card, G)
    G.addArmor(s, 1 + G.mod(s, "vd_scrapArmor"), "vd_scrap")             -- Счётная машина
    if (s.hero.st.vd_servo or 0) > 0 then G.addStatus(s, "vd_servo", 1) end
    local g = G.mod(s, "vd_scrapGold"); if g > 0 then G.addGold(s, g, "vd_scrap") end   -- Магнит для лома
  end },
vd_acid = { name = "Кислотная лужа", v = 2, harmful = true, desc = "−2 к броне",
  apply = function(s, card, G)
    if G.mod(s, "vd_acidProof") > 0 then G.addTrophies(s, 1, "vd_acid"); return end       -- Кислотостойкий щиток
    local a = math.min(s.hero.armor, 2)
    if a > 0 then G.addArmor(s, -a, "vd_acid"); G.note(s, "Кислота: −" .. a .. " брони", { color = { 0.6, 0.85, 0.25 } }) end
  end },
```
(Если `G.addArmor` с минусом не поддерживается — `G.setArmor(s, s.hero.armor - a)`.)

---

## 4. Башни

Каждая — 10 этажей, 4 типа этажа по 2 глубины, святилища на 3/6/9, `ease = true, diffs = true`.

### 4.1. Корабль-собор «Неугасимый» — механика **Скверна и Свечи**

```lua
vd_cathedral = { name = "Корабль-собор", short = "Собор", floors = 10, ease = true, diffs = true,
  biomes = { "vd_nave", "vd_ossuary", "vd_bilge", "vd_breach" }, final = "vd_fallen_master",
  about = "Разрывы пустоты дают Скверну: под ней умения бьют сильнее, но с 5 Скверны и монстры тоже. Обетная свеча очищает и даёт броню.",
  hooks = COMMON,
  cards = { vd_candle = 4 },
}
```
**Выбор игрока:** копить Скверну ради урона умений (маги, сборки «Магия») или гасить её Свечами ради брони. Читается с одного взгляда: фиолетовый счётчик над героем + свечи на поле.

Карта **Обетная свеча** (`vd_candle`, cat = "find"):
```lua
vd_candle = { name = "Обетная свеча", cat = "find",
  desc = function(card) return "Снимает всю Скверну:\n+1 к броне за каждые 2 (до 4)\nБез Скверны — +1 маны" end,
  make = function(s, G) return { kind = "vd_candle" } end,
  apply = function(s, card, col, G)
    local t = s.hero.st.vd_taint or 0
    local bonus = G.mod(s, "vd_relicArmor")                        -- Обетная лента
    if t > 0 then
      s.hero.st.vd_taint = 0
      G.addArmor(s, math.min(4, math.ceil(t / 2)) + bonus, "vd_candle")
      G.note(s, "Скверна снята", { color = { 1, 0.85, 0.45 }, sound = "chime" })
    else
      G.addMana(s, 1, "vd_candle"); if bonus > 0 then G.addArmor(s, bonus, "vd_candle") end
    end
    local h = G.mod(s, "vd_candleHeal"); if h > 0 then G.heal(s, h, "vd_candle") end   -- Свеча обета (предмет)
  end },
```

### 4.2. Кузня-мир «Ржавый венец» — механика **Черепа-дроны**

```lua
vd_forge = { name = "Кузня-мир", short = "Кузня", floors = 10, ease = true, diffs = true,
  biomes = { "vd_foundry", "vd_scrapyard", "vd_archive", "vd_reactor" }, final = "vd_forge_lord",
  about = "Подбери Череп-дрон — несколько ходов он сам бьёт сильнейшего монстра. Глушители его сбивают, Лом от стражей чинит броню.",
  hooks = COMMON,
  cards = { vd_drone = 3 },
}
```
**Выбор игрока:** взять Череп-дрон (несколько бесплатных ударов по сильнейшему) вместо золота/зелья; беречь его от Глушителей; подбирать Лом, чтобы продлить дрон. Громилы на Свалке сильнее толпой — дрон их прореживает.

Карта **Череп-дрон** (`vd_drone`, cat = "find"):
```lua
vd_drone = { name = "Череп-дрон", cat = "find",
  desc = function(card) return "Череп-дрон +" .. card.v .. "\nВ конце хода бьёт сильнейшего\nвидимого монстра на 1" end,
  make = function(s, G) return { kind = "vd_drone", v = 4 + math.floor(s.level.depth / 4) } end,  -- 4..6
  apply = function(s, card, col, G)
    G.addStatus(s, "vd_servo", card.v + G.mod(s, "vd_servoPlus"))
    G.note(s, "Череп-дрон в строю", { color = { 0.86, 0.7, 0.36 }, sound = "proc" })
  end },
```

### 4.3. Город-шпиль «Последний рубеж» — механика **Кладки Роя**

```lua
vd_spire = { name = "Город-шпиль", short = "Шпиль", floors = 10, ease = true, diffs = true,
  biomes = { "vd_underhive", "vd_chapel", "vd_nest", "vd_rooftop" }, final = "vd_swarm_mind",
  about = "Кладки Роя: раздави — получишь трофеи, обойдёшь — впереди вылупится Роевик. Кислота разъедает броню.",
  hooks = COMMON,
  cards = { vd_egg = 5 },
}
```
**Выбор игрока:** потратить шаг на Кладку (+2 трофея, но не золото/зелье рядом) или пропустить и получить монстра в дальнем ряду. Всё видно: пропущенная кладка «лопается» надписью, Роевик выезжает сверху.

Карта **Кладка** (`vd_egg`, cat = "hazard"):
```lua
vd_egg = { name = "Кладка", cat = "hazard",
  desc = function(card) return "Раздави: +2 трофея\nОбойдёшь — впереди\nвылупится Роевик" end,
  make = function(s, G)
    s.flags.vdEggN = (s.flags.vdEggN or 0) + 1
    return { kind = "vd_egg", uid = "e" .. s.flags.vdEggN }
  end,
  apply = function(s, card, col, G)
    if s.flags.vdEggs then s.flags.vdEggs[card.uid] = nil end
    G.addTrophies(s, 2, "vd_egg")
    local f = G.mod(s, "vd_eggBurn")                              -- Огнемёт
    if f > 0 then G.damageVisibleEnemies(s, 2 * f, "vd_flamer") end
    G.note(s, "Раздавлено", { color = { 0.6, 0.85, 0.25 } })
  end },
```

Вылупление (в `COMMON.onTurnEnd`; в `s.flags` только строки — сохранение забега не ломается):
```lua
local function swarmlingV(s) return 1 + math.floor(s.level.depth / 2) end
local function spawnSwarmling(s, G)
  local top = G.visibleRows(s)
  local free = {}
  for c = 1, 3 do
    local cd = s.board[top][c]
    if cd.kind ~= "enemy" and cd.kind ~= "boss" and cd.kind ~= "none" and cd.kind ~= "shrine" and cd.kind ~= "merchant" then free[#free + 1] = c end
  end
  if #free == 0 then return end
  local c = G.RNG.pick(s.rng, free)
  G.setCard(s, top, c, { kind = "enemy", id = "vd_swarmling", v = swarmlingV(s), zone = "front" })
  G.note(s, "Вылупился Роевик", { row = top, col = c, color = { 0.6, 0.85, 0.25 }, sound = "deny" })
end
function vdEggsTurn(s, G)   -- local, объявить до COMMON
  s.flags.vdEggs = s.flags.vdEggs or {}
  local alive = {}
  for r = 1, #s.board do for c = 1, 3 do
    local cd = s.board[r][c]
    if cd.kind == "vd_egg" and cd.uid then alive[cd.uid] = true; s.flags.vdEggs[cd.uid] = true end
  end end
  local missed = 0
  for uid in pairs(s.flags.vdEggs) do
    if not alive[uid] then s.flags.vdEggs[uid] = nil; missed = missed + 1 end
  end
  for _ = 1, math.min(missed, 2) do spawnSwarmling(s, G) end
end
```
Раздавленная кладка удаляется из `vdEggs` в `apply`, поэтому не считается пропущенной. На ряду босса (последние 2 ряда без монстров) свободных клеток почти нет — Роевик просто не появляется.

---

## 5. Типы этажей (biomes)

| id | Название | Башня | Пул (5–6) | Боссы | bg (тёмный, светлый) |
|---|---|---|---|---|---|
| `vd_nave` | Неф с реликвиями | Собор | vd_cultist, vd_husk, vd_skull_drone, vd_martyr, vd_bilegrub | vd_confessor, vd_hold_horror | {0.12,0.08,0.06}, {0.4,0.26,0.12} |
| `vd_ossuary` | Склеп героев | Собор | vd_cultist, vd_husk, vd_martyr, vd_void_imp*, vd_possessed* | vd_hold_horror, vd_confessor | {0.1,0.09,0.08}, {0.32,0.28,0.22} |
| `vd_bilge` | Затопленный трюм | Собор | vd_bilegrub, vd_husk, vd_spore_mine, vd_cultist, vd_void_imp* | vd_hold_horror, vd_confessor | {0.06,0.1,0.09}, {0.16,0.3,0.24} |
| `vd_breach` | Разлом в пустоту | Собор | vd_void_imp*, vd_possessed*, vd_cultist, vd_skull_drone, vd_martyr, vd_bilegrub | vd_confessor, vd_hold_horror | {0.1,0.05,0.16}, {0.36,0.14,0.48} |
| `vd_foundry` | Литейный цех | Кузня | vd_cog_guard, vd_acolyte, vd_husk, vd_skull_drone, vd_grot | vd_walker, vd_warboss | {0.22,0.09,0.04}, {0.56,0.26,0.08} |
| `vd_scrapyard` | Свалка громил | Кузня | vd_scrapper, vd_grot, vd_scrap_golem*, vd_cog_guard, vd_jammer | vd_warboss, vd_walker | {0.14,0.12,0.06}, {0.4,0.32,0.14} |
| `vd_archive` | Хранилище перфокарт | Кузня | vd_acolyte, vd_jammer, vd_skull_drone, vd_husk, vd_scrap_golem* | vd_walker, vd_warboss | {0.06,0.12,0.08}, {0.16,0.36,0.2} |
| `vd_reactor` | Святилище реактора | Кузня | vd_cog_guard, vd_jammer, vd_scrapper, vd_acolyte, vd_scrap_golem*, vd_grot | vd_warboss, vd_walker | {0.08,0.12,0.2}, {0.24,0.44,0.62} |
| `vd_underhive` | Нижний ярус | Шпиль | vd_swarmling, vd_bilegrub, vd_grot, vd_brood_carrier, vd_spore_mine | vd_acid_titan, vd_reaper | {0.1,0.08,0.06}, {0.3,0.24,0.16} |
| `vd_chapel` | Осаждённая часовня | Шпиль | vd_swarmling, vd_martyr, vd_chitin_wall, vd_spore_mine, vd_ripper* | vd_reaper, vd_acid_titan | {0.16,0.08,0.06}, {0.46,0.22,0.12} |
| `vd_nest` | Гнездо в шахте | Шпиль | vd_swarmling, vd_brood_carrier, vd_chitin_wall, vd_ripper*, vd_bilegrub | vd_acid_titan, vd_reaper | {0.1,0.05,0.1}, {0.34,0.14,0.3} |
| `vd_rooftop` | Крыши под кислотным дождём | Шпиль | vd_ripper*, vd_scrapper, vd_spore_mine, vd_brood_carrier, vd_chitin_wall, vd_swarmling | vd_reaper, vd_acid_titan | {0.06,0.1,0.06}, {0.24,0.38,0.14} |

\* — `late` (только со второго этажа своего типа). В каждом типе есть не-поздние монстры обоих видов.

---

## 6. Монстры (18)

Агрессивных 9, мирных (passive) 9. Поздних 4. Своё поведение у 8. Все — мужского рода.

| id | Имя | zone | bonus | leaves | статус / флаги | Типы этажей |
|---|---|---|---|---|---|---|
| `vd_cultist` | Еретик в капюшоне | front | 0 | vd_rift | — | nave, ossuary, bilge, breach |
| `vd_void_imp` | Бес пустоты | fan | −1 | vd_rift | grow, late | ossuary, bilge, breach |
| `vd_bilegrub` | Трюмный червь | front | −1 | puddle | status = "poison" | nave, bilge, breach, underhive, nest |
| `vd_skull_drone` | Черепок-соглядатай | fan | −1 | fog | status = "blind" | nave, breach, foundry, archive |
| `vd_cog_guard` | Страж Шестерни | front | 1 | vd_scrap | — | foundry, scrapyard, reactor |
| `vd_jammer` | Глушитель | fan | 0 | seal | status = "powerless", **onAttack** | scrapyard, archive, reactor |
| `vd_scrapper` | Ржавый громила | front | 1 | rubble | **onStep** (толпа) | scrapyard, reactor, rooftop |
| `vd_swarmling` | Роевик | front | −1 | vd_acid | — | underhive, chapel, nest, rooftop |
| `vd_ripper` | Хитиновый жнец | fan | −1 | vd_acid | grow, late | chapel, nest, rooftop |
| `vd_husk` | Опустевший служка | passive | 2 | — | — | nave, ossuary, bilge, foundry, archive |
| `vd_martyr` | Певчий-мученик | passive | 1 | — | **onKilled** | nave, ossuary, breach, chapel |
| `vd_possessed` | Одержимый латник | passive | 3 | — | late, **onStep** | ossuary, breach |
| `vd_acolyte` | Послушник Шестерни | passive | 0 | — | **onKilled** | foundry, archive, reactor |
| `vd_scrap_golem` | Ломовой голем | passive | 3 | — | mirror, late | scrapyard, archive, reactor |
| `vd_grot` | Шнырь | passive | −1 | — | **onKilled** | foundry, scrapyard, reactor, underhive |
| `vd_brood_carrier` | Носитель кладок | passive | 1 | — | **onKilled** | underhive, nest, rooftop |
| `vd_spore_mine` | Спорошар | passive | −1 | — | **onStep**, **onKilled** | bilge, underhive, chapel, rooftop |
| `vd_chitin_wall` | Панцирник | passive | 3 | — | — | chapel, nest, rooftop |

### Поведения (код)
```lua
-- Глушитель: удар сбивает Череп-дрон
vd_jammer = { ..., desc = "Удар сбивает 2 хода Черепа-дрона",
  onAttack = function(s, card, r, c, G)
    local v = s.hero.st.vd_servo or 0
    if v > 0 then s.hero.st.vd_servo = math.max(0, v - 2); G.note(s, "Дрон сбит", { color = { 0.86, 0.7, 0.36 }, sound = "deny" }) end
  end },
-- Ржавый громила: толпой сильнее
vd_scrapper = { ..., desc = "Бой с ним дороже на 1 за каждого другого громилу на поле",
  onStep = function(s, card, col, G)
    local k = 0
    G.forVisibleEnemies(s, function(cd) if cd ~= card and cd.id == "vd_scrapper" then k = k + 1 end end)
    return card.v + k
  end },
-- Певчий-мученик: очищает
vd_martyr = { ..., desc = "Побеждённый снимает 2 Скверны и даёт +1 маны",
  onKilled = function(s, card, info, G)
    s.hero.st.vd_taint = math.max(0, (s.hero.st.vd_taint or 0) - 2); G.addMana(s, 1, "vd_martyr")
  end },
-- Одержимый латник: родственная тьма
vd_possessed = { ..., desc = "При Скверне 4+ бой с ним дешевле на 2",
  onStep = function(s, card, col, G)
    if (s.hero.st.vd_taint or 0) >= 4 then return math.max(0, card.v - 2) end
    return card.v
  end },
-- Послушник Шестерни: подзаряжает
vd_acolyte = { ..., desc = "Побеждённый даёт Череп-дрон +2, а без дрона — +1 маны",
  onKilled = function(s, card, info, G)
    if (s.hero.st.vd_servo or 0) > 0 then G.addStatus(s, "vd_servo", 2) else G.addMana(s, 1, "vd_acolyte") end
  end },
-- Шнырь: тащил добычу
vd_grot = { ..., desc = "Побеждённый роняет 3 золота",
  onKilled = function(s, card, info, G) G.addGold(s, 3 * (1 + G.mod(s, "vd_grotDouble")), "vd_grot") end }  -- Магнит для лома,
-- Носитель кладок
vd_brood_carrier = { ..., desc = "Побеждённый откладывает Кладку в дальнем ряду",
  onKilled = function(s, card, info, G)
    local top = G.visibleRows(s)
    local free = {}
    for c = 1, 3 do local cd = s.board[top][c]
      if cd.kind ~= "enemy" and cd.kind ~= "boss" and cd.kind ~= "none" and cd.kind ~= "shrine" and cd.kind ~= "merchant" then free[#free + 1] = c end end
    if #free > 0 then G.setCard(s, top, G.RNG.pick(s.rng, free), G.CARD_KINDS.vd_egg.make(s, G)) end
  end },
-- Спорошар: опасен вблизи, полезен издалека
vd_spore_mine = { ..., desc = "Если наступить — бой дороже на 2\nПавший от клинка или умения бьёт соседей на 2",
  onStep = function(s, card, col, G) return card.v + 2 end,
  onKilled = function(s, card, info, G)
    if info.by == "effect" then G.damageAdjacent(s, info.col, 2, "vd_spore", info.row) end
  end },
```
Прочие `desc`: Ломовой голем — «Зеркальный: урон от умений отражает в героя» (стандартная строка зеркальных); у остальных без особого поведения `desc` не нужен.

---

## 7. Боссы

### Боссы этажей (6, вещей не дают)
| id | Имя | Башня | trait | minion | desc |
|---|---|---|---|---|---|
| `vd_confessor` | Исповедник ереси | Собор | `vd_heresy` (свой) | — | «Пока виден, каждый ход Скверна +1» |
| `vd_hold_horror` | Ужас из трюма | Собор | summon | vd_bilegrub | «Пока виден, призывает трюмных червей» |
| `vd_walker` | Шагающий идол | Кузня | pierce | — | «Половина удара проходит сквозь броню» |
| `vd_warboss` | Главарь громил | Кузня | summon | vd_scrapper | «Пока виден, призывает ржавых громил» (а громилы сильнее толпой) |
| `vd_acid_titan` | Кислотный исполин | Шпиль | melt | — | «Пока виден, разъедает броню героя» |
| `vd_reaper` | Жнец Роя | Шпиль | grow | — | «Пока виден, сила растёт каждый ход» |

### Финальные (3, `final = true`)
| id | Имя | Башня | bonus | trait | desc |
|---|---|---|---|---|---|
| `vd_fallen_master` | Падший магистр | Собор | 2 | `vd_temptation` | «Пока виден, каждый ход Скверна +1; при Скверне 5+ его сила растёт» |
| `vd_forge_lord` | Владыка Шестерни | Кузня | 2 | `vd_drain` | «Пока виден, каждый ход забирает 1 ману; без маны — сила +1» |
| `vd_swarm_mind` | Разум Роя | Шпиль | 3 | `vd_brood` | «Пока виден, каждый ход превращает золото или ману на поле в Кладку» |

```lua
traits = {
  vd_heresy = { turn = function(s, boss, r, G) G.addStatus(s, "vd_taint", 1) end },
  vd_temptation = { turn = function(s, boss, r, G)
    G.addStatus(s, "vd_taint", 1)
    boss.base = boss.base or boss.v
    if (s.hero.st.vd_taint or 0) >= 5 and boss.v < boss.base + 8 then
      boss.v = boss.v + 1; G.note(s, "Магистр пьёт Скверну: +1", { row = r, col = 2, color = { 0.7, 0.4, 0.9 } })
    end
  end },
  vd_drain = { turn = function(s, boss, r, G)
    boss.base = boss.base or boss.v
    if s.hero.mana > 0 then G.addMana(s, -1, "vd_drain")          -- или s.hero.mana = s.hero.mana - 1
    elseif boss.v < boss.base + 8 then boss.v = boss.v + 1; G.note(s, "+1", { row = r, col = 2 }) end
  end },
  vd_brood = { turn = function(s, boss, r, G)
    local cells = {}
    for rr = 1, r - 1 do for c = 1, 3 do
      local k = s.board[rr][c].kind
      if k == "gold" or k == "mana" then cells[#cells + 1] = { rr, c } end
    end end
    if #cells > 0 then
      local x = G.RNG.pick(s.rng, cells)
      G.setCard(s, x[1], x[2], G.CARD_KINDS.vd_egg.make(s, G))
      G.note(s, "Кладка!", { row = x[1], col = x[2], color = { 0.6, 0.85, 0.25 } })
    end
  end },
}
```
Финальные — все со своими трейтами, которые бьют в механику своей башни: перед Магистром надо погасить Скверну, перед Владыкой — потратить ману, перед Разумом — давить Кладки.

---

## 8. Предметы забега

### Набор «Обет» (`vd_oath`, 8 предметов)
| id | Имя | Редкость | icon | desc | Код |
|---|---|---|---|---|---|
| `vd_vow_ribbon` | Обетная лента | common | vd_i_ribbon | «+1 к броне в начале этажа\nСвечи дают ещё +1 к броне» | `mods = { vd_relicArmor = 1 }, hooks = { onLevelStart = function(s,ctx,n,G) G.addArmor(s, n, "vd_vow_ribbon") end }` |
| `vd_censer` | Кадило | common | vd_i_censer | «Скверна слабеет на 1 быстрее\nПри получении Скверны +1 маны» | `onStatusGained: if ctx.status=="vd_taint" then G.addMana(s,n,…) end; onTurnEnd: s.hero.st.vd_taint = math.max(0,(s.hero.st.vd_taint or 0)-n)` |
| `vd_saw_blade` | Пилоклинок | common | vd_i_sawblade | «+2 к урону клинков\nКаждый клинок даёт 1 трофей» | `mods = { bladeBonus = 2 }, onPickCard: if ctx.kind=="blade" then G.addTrophies(s,n,…) end` |
| `vd_servo_arm` | Механическая рука | rare | vd_i_arm | «Череп-дрон бьёт на 1 сильнее\nЧереп-дрон +2 в начале этажа» | `mods = { vd_servoDmg = 1 }, onLevelStart: G.addStatus(s,"vd_servo",2*n)` |
| `vd_forbidden_scroll` | Запретный свиток | rare | vd_i_scroll | «Скверна +3 в начале этажа\nПосле умения под Скверной +1 маны» | `onLevelStart: G.addStatus(s,"vd_taint",3*n); onPowerUse: if (s.hero.st.vd_taint or 0)>0 then G.addMana(s,n,…) end` |
| `vd_pauldron` | Наплечник латника | rare | vd_i_pauldron | «+2 к макс. здоровью\nАтаки монстров силой 5+ слабее на 1» | `onPickup: G.addMaxHp(s,2); beforeDamage: if ctx.src=="enemy" and ctx.amount>=5 then ctx.amount=ctx.amount-n end` |
| `vd_halo` | Венец стойкости | epic, unique | vd_i_halo | «Раз за забег смертельный удар оставляет 1 здоровья и даёт 5 брони» | см. ниже |
| `vd_last_banner` | Знамя последнего рубежа | legendary, unique | vd_i_banner | «Пока здоровья меньше половины: атаки монстров слабее на 2, каждая победа восстанавливает 2 здоровья» | см. ниже |

```lua
vd_halo = { ..., hooks = { beforeDamage = function(s, ctx, n, G)
  if s.flags.vdHalo or ctx.amount <= 0 then return end
  if ctx.amount >= s.hero.hp + s.hero.armor then
    s.flags.vdHalo = true
    ctx.amount = s.hero.hp + s.hero.armor - 1
    G.addArmor(s, 5, "vd_halo")   -- после удара; если хук до брони — добавить в onDamageTaken по флагу
    G.note(s, "Венец стойкости!", { color = { 1, 0.85, 0.4 }, sound = "chime" })
  end end } },
vd_last_banner = { ..., hooks = {
  beforeDamage = function(s, ctx, n, G) if ctx.src == "enemy" and s.hero.hp * 2 < s.hero.maxHp then ctx.amount = ctx.amount - 2 end end,
  onKill = function(s, ctx, n, G) if s.hero.hp * 2 < s.hero.maxHp then G.heal(s, 2, "vd_last_banner") end end } },
```
Бонусы набора:
```lua
sets = { vd_oath = { name = "Обет", bonuses = {
  { need = 2, desc = "+1 к броне от щитов\n+1 маны в начале этажа", mods = { shieldBonus = 1 },
    hooks = { onLevelStart = function(s, ctx, n, G) G.addMana(s, 1, "set_vd_oath") end } },
  { need = 4, desc = "Победа над монстром силой 5+: +1 к броне и Череп-дрон +1",
    hooks = { onKill = function(s, ctx, n, G) if ctx.card.v >= 5 then G.addArmor(s, 1, "set_vd_oath"); G.addStatus(s, "vd_servo", 1) end end } },
} } },
```
Сравнение с Подземельем: Обетная лента ≈ Железное кольцо + бонус к сезонной карте; Механическая рука ≈ Лук охотника по силе (2 бесплатных удара на этаж + рост); Венец ≈ эпик уровня «Эгиды на один раз»; Знамя — легендарка «последнего рубежа» (как Топор берсерка + Кровавый трофей, но только при низком здоровье).

### Предметы башен (6)
| id | Имя | Башня | Редкость | icon | desc | Код |
|---|---|---|---|---|---|---|
| `vd_black_psalm` | Чёрный псалом | Собор | rare, unique | vd_i_psalm | «Скверна не делает монстров сильнее» | `mods = { vd_noTaintHarm = 1 }` |
| `vd_vow_candle` | Свеча обета | Собор | common | vd_i_candle | «Обетная свеча восстанавливает 3 здоровья» | `mods = { vd_candleHeal = 3 }` |
| `vd_cogitator` | Счётная машина | Кузня | rare, unique | vd_i_cogitator | «Карты Черепа-дрона дают на 2 хода больше\nЛом даёт ещё 1 броню» | `mods = { vd_servoPlus = 2, vd_scrapArmor = 1 }` |
| `vd_scrap_magnet` | Магнит для лома | Кузня | common | vd_i_magnet | «Лом даёт +3 золота\nШнырь роняет вдвое больше» | `mods = { vd_scrapGold = 3, vd_grotDouble = 1 }` |
| `vd_flamer` | Огнемёт | Шпиль | rare | vd_i_flamer | «Раздавленная Кладка наносит 2 урона всем видимым монстрам» | `mods = { vd_eggBurn = 1 }` |
| `vd_acid_guard` | Кислотостойкий щиток | Шпиль | common | vd_i_acidguard | «Кислота не разъедает броню, а даёт 1 трофей\n+1 к броне в начале этажа» | `mods = { vd_acidProof = 1 }, onLevelStart: G.addArmor(s,n,…)` |

Все предметы — `season = "void"` (ставится паком), набор — у восьми из `vd_oath`; у предметов башен `set = "vd_oath"` не ставить (чтобы набор не собирался слишком легко) — или поставить на 2 из 6 (`vd_vow_candle`, `vd_acid_guard`), если на симе набор окажется редким.

---

## 9. Вещи для Комнаты (24)

Изометрия 2:1, клетка — ромб 54×27. Размеры спрайта — ширина × высота в px. На каждую башню: 5 common, 2 rare, 1 gold.

### Корабль-собор (`src = "vd_cathedral"`)
| id | Имя | kind | w×d | rarity | Картинка |
|---|---|---|---|---|---|
| `vd_candelabra` | Свечной канделябр | floor | 1×1 | common | ~30×64: кованая чёрная стойка на трёх ножках, 5 свечей ярусом, наплывы воска, тёплые огоньки (255,214,110) |
| `vd_skull_candle` | Череп со свечой | small | 1×1 | common | ~18×22: костяной череп (222,206,170), на макушке оплывшая свеча, восковые подтёки по лбу |
| `vd_rose_window` | Витраж-роза | wall | 1×1 | common | ~40×44: круглое готическое окно в каменной раме, лепестки красного/синего/жёлтого стекла, без фигур и эмблем |
| `vd_lectern` | Аналой с книгой | floor | 1×1 | common | ~28×44: тёмное дерево, наклонная доска, раскрытая толстая книга, свисающая лента-закладка |
| `vd_pew` | Скамья собора | floor | 2×1 | common | ~80×40: тёмный дуб, высокая резная спинка со стрельчатыми арками, медные уголки |
| `vd_reliquary` | Реликварий | small | 1×1 | rare | ~22×24: золотая рака-домик (214,170,60) с окошком, внутри кость на бархате (150,30,30) |
| `vd_order_banner` | Знамя ордена | wall | 1×1 | rare | ~30×56: рваное багровое полотнище на перекладине, золотая бахрома, своя эмблема — меч, пронзающий пламя свечи |
| `vd_vigil_throne` | Трон бдения | floor | 2×2 | gold | ~100×120: огромный золочёный трон, высокая спинка-орган из труб, кабели уходят в пол, свечи по подлокотникам, череп на навершии |

### Кузня-мир (`src = "vd_forge"`)
| id | Имя | kind | w×d | rarity | Картинка |
|---|---|---|---|---|---|
| `vd_wall_cog` | Шестерня на стену | wall | 1×1 | common | ~40×40: большая латунная шестерня (200,150,70), в центре — не череп, а свеча в фонаре |
| `vd_drone_lamp` | Ночник «Череп-дрон» | small | 1×1 | common | ~18×24: маленький череп с красной линзой, под ним парящий отсвет, тонкая антенна |
| `vd_grate` | Решётчатый настил | carpet | 2×2 | common | плоский ромб 108×54: стальная решётка (70,74,86), жёлто-чёрная полоса по краю |
| `vd_tool_rack` | Стойка с инструментами | floor | 1×1 | common | ~30×60: стальная стойка, ключи, молот, свитки с печатями на крючках |
| `vd_terminal` | Счётный терминал | floor | 1×1 | common | ~32×52: тумба с зелёным экраном (90,200,90), клавиши-рычаги, лента перфокарт из щели; surface не нужен |
| `vd_trophy_helm` | Шлем латника на подставке | small | 1×1 | rare | ~20×24: гладкий шлем с решёткой-ртом и красными линзами на деревянной подставке (без узнаваемых «клювов»/рёбер) |
| `vd_scrap_bike` | Ржавый мотоцикл громил | floor | 2×1 | rare | ~84×50: огромное колесо, выхлопные трубы, ржаво-оранжевая краска (150,80,40), клыкастый череп на руле |
| `vd_armor_stand` | Доспех латника на стойке | floor | 1×1 | gold | ~44×110: массивная силовая броня (тёмная сталь + золотая отделка), ленты с восковыми печатями, свеча на наплечнике |

### Город-шпиль (`src = "vd_spire"`)
| id | Имя | kind | w×d | rarity | Картинка |
|---|---|---|---|---|---|
| `vd_chitin_skull` | Хитиновый череп | wall | 1×1 | common | ~36×30: вытянутый лиловый череп твари (180,90,140) с костяным гребнем на деревянном щите |
| `vd_specimen_jar` | Колба с образцом | small | 1×1 | common | ~16×24: стеклянная банка, зелёная жидкость (150,210,60), в ней свернувшаяся личинка |
| `vd_sandbags` | Мешки с песком | floor | 2×1 | common | ~80×34: два ряда мешков цвета хаки, торчит обрывок колючей проволоки |
| `vd_ammo_crate` | Ящик патронов | floor | 1×1 | common | ~32×30: оливковый ящик, жёлтая маркировка-полосы, крышка приоткрыта, гильзы; surface = 16 |
| `vd_hive_lamp` | Фонарь яруса | floor | 1×1 | common | ~20×80: чугунный уличный фонарь с готической решёткой, мутный жёлтый свет |
| `vd_egg_cluster` | Окаменевшая кладка | floor | 1×1 | rare | ~34×34: три серо-лиловых яйца в засохшей слизи, одно треснуто |
| `vd_poster` | Плакат «Держи рубеж» | wall | 1×1 | rare | ~30×42: пожелтевший агитплакат, силуэт латника со знаменем, крупная надпись «ДЕРЖИ РУБЕЖ» |
| `vd_reaper_mount` | Чучело Жнеца Роя | floor | 2×2 | gold | ~96×110: чучело хитиновой твари на постаменте, косы-лапы вскинуты, лиловый панцирь, табличка |

---

## 10. Арт-бриф

### Палитра сезона (RGB)
| Тон | Цвета (свет → тень) |
|---|---|
| обводка | (34,34,34) |
| кость | (236,224,190) (222,206,170) (176,158,120) |
| золото | (240,204,96) (214,170,60) (150,108,32) |
| кровавый | (190,50,40) (150,30,30) (96,18,22) |
| сталь | (110,116,130) (70,74,86) (42,44,54) |
| пламя свечи | (255,240,170) (255,214,110) (230,140,50) |
| пустота | (180,110,220) (124,58,160) (70,30,100) |
| кислота | (190,240,100) (150,210,60) (80,130,30) |
| хитин | (210,130,180) (180,90,140) (110,50,90) |
| ржавчина/громилы | (200,120,60) (150,80,40) кожа (120,170,70) (90,140,60) (56,90,40) |

### Монстры (16×16–18×20, 4 кадра покоя)
| id | Силуэт, детали | Анимация покоя | Можно из 0x72 |
|---|---|---|---|
| vd_cultist | фигура в багровом капюшоне, лица нет — только два фиолетовых огонька, в руке ритуальный нож | огоньки мерцают, капюшон «дышит» | necromancer → капюшон (150,30,30), глаза (180,110,220) |
| vd_void_imp | маленький рогатый бес, полупрозрачный лиловый, хвост-дымок | парит вверх-вниз на 1 px | imp → палитра «пустота» |
| vd_bilegrub | толстый бледно-жёлтый червь с кольцами, капает зелёной слизью | сжимается/вытягивается | slug → (200,190,120)+слизь (150,210,60) |
| vd_skull_drone | летающий череп с красной линзой и проводами снизу | парит, линза моргает | skull + своя линза |
| vd_cog_guard | приземистый киборг в красном балахоне, лицо — решётка, в руках карабин | плечи вдох, огонёк на стволе | orc_warrior → балахон (150,30,30), стальная маска |
| vd_jammer | тощий жрец с антенной-тарелкой на спине, лиловые искры | антенна искрит в кадре 2–3 | wizzard_m → (150,30,30) + антенна |
| vd_scrapper | зелёный клыкастый громила в ржавой броне, огромный тесак | покачивается, тесак на плече | orc_warrior → кожа (90,140,60), броня ржавчина |
| vd_swarmling | маленькая хитиновая тварь на 4 лапах, лиловая, гребень, кислотная слюна | клацает челюстью | своё (≈tiny_zombie по размеру) |
| vd_ripper | высокая тварь с двумя лапами-косами, гребень, хвост | косы поднимаются на 1 px | своё |
| vd_husk | бледный сутулый человек в робе, в голове торчит кабель, пустые глаза | голова кивает | zombie → бледная кожа + кабель (70,74,86) |
| vd_martyr | певчий в белой робе со свечой в руках, лицо в тени | огонёк свечи пляшет | wizzard_f → роба (236,224,190) |
| vd_possessed | латник в тёмной силовой броне, из щелей шлема лиловое сияние, рога из наплечника | сияние пульсирует | knight_m → сталь (42,44,54), глаза (180,110,220) |
| vd_acolyte | маленький послушник в красном с латунной рукой-манипулятором | рука сжимается | dwarf_m → балахон (150,30,30), рука (200,150,70) |
| vd_scrap_golem | коренастый голем из ржавых листов, вместо головы — котёл с решёткой | заклёпки бликуют | ogre (уменьшить) → ржавчина |
| vd_grot | мелкий зелёный проныра с мешком добычи за спиной | оглядывается | goblin → кожа (120,170,70) + мешок |
| vd_brood_carrier | раздутая тварь с полупрозрачным мешком яиц на спине | мешок пульсирует | своё |
| vd_spore_mine | парящий шар-мешок с шипами и свисающими щупальцами, зеленоватый | раздувается/сдувается | своё |
| vd_chitin_wall | приземистая тварь-щит, огромный лиловый панцирь спереди | панцирь приподнимается | своё |

### Боссы (~28–34 px)
| id | Описание | Основа |
|---|---|---|
| vd_confessor | высокий проповедник в рваной мантии, книга с цепью, из-под капюшона — щупальца | necromancer ×2, мантия (150,30,30)/(70,30,100) |
| vd_hold_horror | бесформенная туша с пастями и щупальцами, вылезает из лужи | big_zombie → (124,58,160)+(150,210,60) |
| vd_walker | шагающая машина-идол: корпус-собор на двух ногах, свечи на крыше | своё 32×34 |
| vd_warboss | огромный зелёный громила в железном шлеме с рогами, механическая клешня | ogre → кожа (90,140,60), броня ржавчина |
| vd_acid_titan | горбатая хитиновая громада, с челюстей капает кислота | big_demon → хитин (180,90,140), кислота (150,210,60) |
| vd_reaper | стройная тварь с четырьмя косами, гребень в виде капюшона | своё 30×34 |
| vd_fallen_master | латник в почерневшей золотой броне, плащ лохмотьями, меч горит лиловым, нимб из шипов | big_demon/knight как основа, своё 34×34 |
| vd_forge_lord | многорукий жрец-машина: красная мантия, шесть механических рук, вместо лица — линзы, кадила на цепях | своё 34×34 |
| vd_swarm_mind | огромный пульсирующий мозг-хитин на щупальцах, вокруг светятся лиловые искры | своё 34×32 |

### Иконки (16×16)
vd_i_ribbon — пергаментная лента с красной восковой каплей; vd_i_censer — латунное кадило на цепи, дымок; vd_i_sawblade — меч с зубчатой пилой вдоль лезвия; vd_i_arm — латунная механическая рука; vd_i_scroll — свиток с лиловым свечением и сломанной печатью; vd_i_pauldron — массивный наплечник тёмной стали с золотым краем; vd_i_halo — золотой венец с шипами-лучами; vd_i_banner — рваное знамя на древке; vd_i_psalm — чёрная книга с лиловым глазом; vd_i_candle — толстая свеча с потёками; vd_i_cogitator — коробка с зелёным экраном и катушками; vd_i_magnet — красная подкова-магнит с гайками; vd_i_flamer — пистолет-огнемёт с баком, язычок пламени; vd_i_acidguard — овальный щиток с зелёными потёками, но целый.

### Карты и следы
- vd_c_candle (карта Обетная свеча, 16×16): толстая белая свеча в латунной чаше, ореол.
- vd_c_drone (карта Череп-дрон): череп с линзой и крылышками-лопастями.
- vd_c_egg (карта Кладка): лиловое яйцо в слизи, внутри тень; кадры 2–3 — шевелится.
- vd_t_rift (Разрыв пустоты): лиловая трещина в полу с искрами.
- vd_t_scrap (Лом): кучка гаек, болтов и пластин.
- vd_t_acid (Кислотная лужа): ярко-зелёная лужа с пузырями.
- vd_shrine (Реликварий, широкая карта): каменный алтарь, золотая рака, 6 свечей, череп сверху; огоньки мерцают.
- vd_card (карточка сезона): шлем латника в профиль на фоне стрельчатого окна, свеча; тёплое на тёмном.

---

## 11. Баланс

Цель на Обычной: бот 25–45% побед по каждой башне (`tools/check_season.sh void`, `CG_TOWER=vd_cathedral|vd_forge|vd_spire`).

Ожидания и ручки:
| Башня | Риск | Если слишком тяжело | Если слишком легко |
|---|---|---|---|
| Собор | Скверна 5+ даёт +1 к каждой атаке; бот может не гасить её | вес `vd_candle` 4 → 6; порог 5 → 6; Разрыв v 2 → 1 | порог 5 → 4; Исповедник +1 Скверны раз в ход → +2 |
| Кузня | Череп-дрон бьёт бесплатно — может быть слишком сильно | — | вес `vd_drone` 3 → 2; v 4..6 → 3..4; Глушитель сбивает 3 |
| Кузня | Громилы толпой + Главарь призывает громил | толпа: +1 за каждого → максимум +2; Главарь → pierce | — |
| Шпиль | Кладки (вес 5) + Роевики + Кислота по броне | вес `vd_egg` 5 → 3; не больше 1 Роевика за ход; Кислота −2 → −1 | Роевик v = 1 + depth/2 → 2 + depth/2 |
| Финалы | bonus 2/2/3; трейты растут до +8 | потолок роста +8 → +5; bonus −1 | bonus +1 |

Боту нужна эвристика: Свеча ценится как броня = ceil(Скверна/2); Череп-дрон как ~v урона; Кладка как «−монстр впереди». Если бот на свои карты смотрит как на пустые — винрейт будет занижен; сравнивать с героями руками.

Числа монстров: базовая формула ядра (rand 1..3 + 1.55·глубина + bonus). Бонусы подобраны как в Подземелье: агрессивные −1..+1, мирные −1..+3.

---

## 12. Полный список спрайтов

**Атлас `assets/seasons/void/atlas.png`** (каждый с кадрами `_anim_f0..f3`, кроме иконок):
- Монстры (18): vd_cultist, vd_void_imp, vd_bilegrub, vd_skull_drone, vd_cog_guard, vd_jammer, vd_scrapper, vd_swarmling, vd_ripper, vd_husk, vd_martyr, vd_possessed, vd_acolyte, vd_scrap_golem, vd_grot, vd_brood_carrier, vd_spore_mine, vd_chitin_wall
- Боссы (9): vd_confessor, vd_hold_horror, vd_walker, vd_warboss, vd_acid_titan, vd_reaper, vd_fallen_master, vd_forge_lord, vd_swarm_mind
- Иконки предметов (14): vd_i_ribbon, vd_i_censer, vd_i_sawblade, vd_i_arm, vd_i_scroll, vd_i_pauldron, vd_i_halo, vd_i_banner, vd_i_psalm, vd_i_candle, vd_i_cogitator, vd_i_magnet, vd_i_flamer, vd_i_acidguard
- Карты (3): vd_c_candle, vd_c_drone, vd_c_egg
- Следы (3): vd_t_rift, vd_t_scrap, vd_t_acid
- Святилище и карточка сезона (2): vd_shrine, vd_card
- Иконки статусов (по желанию, если клиент их рисует): vd_s_taint, vd_s_servo

**Атлас `assets/seasons/void/room.png`** (`<id>_l` и `<id>_r`, 24 вещи):
vd_candelabra, vd_skull_candle, vd_rose_window, vd_lectern, vd_pew, vd_reliquary, vd_order_banner, vd_vigil_throne,
vd_wall_cog, vd_drone_lamp, vd_grate, vd_tool_rack, vd_terminal, vd_trophy_helm, vd_scrap_bike, vd_armor_stand,
vd_chitin_skull, vd_specimen_jar, vd_sandbags, vd_ammo_crate, vd_hive_lamp, vd_egg_cluster, vd_poster, vd_reaper_mount

**client/seasons/void.lua** — соответствие id → спрайт 1:1 (enemy, boss, trace: vd_rift→vd_t_rift, vd_scrap→vd_t_scrap, vd_acid→vd_t_acid; kind: vd_candle→vd_c_candle, vd_drone→vd_c_drone, vd_egg→vd_c_egg; shrine = "vd_shrine").
