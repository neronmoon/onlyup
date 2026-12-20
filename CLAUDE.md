# Глубины (onlyup)

Карточный roguelite-краулер на LÖVE 11.4 (Lua). Поле 3 колонки, «число = HP = урон». Спека — docs/GDD.md, сезоны и Комната — docs/towers.md.

## Код
- core/ — чистая логика без рендера и без `love.*`: game.lua (`G.new`, `G.act`, `G.legal`), meta.lua. Данные: core/data/{enemies,heroes,items,room,seasons}.lua.
- Ядро шлёт события `emit(s, { t = ... })`; client/view.lua проигрывает их обработчиками `H.<t>`. Новая механика = событие в ядре + обработчик в клиенте.
- Предметы — хуки (`onKill`, `onDamageTaken`, `onArmorAbsorb`, `onPowerUse`, `beforeDamage`…) и моды `G.mod(s, key)`.
- client/draw.lua — карты и атласы, client/sprites.lua — id → спрайт (строка или `{ спрайт, цвет }`).
- Новый монстр/предмет/механика: описание карты в `V.infoSpec` и `V.tooltipFor` (client/view.lua), тест в tests/run.lua.

## Проверка
- `luajit tests/run.lua` — тесты ядра, гонять после любой правки core/.
- `love . --infotest` — описания всех карт строятся без ошибок.
- `luajit tests/client_smoke.lua` — смоук клиента с заглушкой LÖVE.
- `love . --textfit` (и `EDITION=store`) — тексты: не вылезают за рамки, не налезают друг на друга, контраст и размер (client/textfit.lua); должно быть 0 нарушений, `TEXTFIT_DUMP=1` сохраняет проверенные экраны в папку сохранений.
- Игру для скриншотов запускать без окна: `tools/headless.sh love . <флаги>` (невидимый sway); `tools/shot.sh <башня> <этаж> <папка>` — забег и Комната башни.
- Комната, вещи друг на друге: `tools/headless.sh love . --stacktest` — тащит мелочь на подставки «пальцем» и печатает, куда встала; `--stacksheet` (`SHEET_HOSTS`, `SHEET_SURF=id:высота`, `SHEET_ONE=1`, `SHEET_SCENE=id:x:y,…`) — снимки подставок с вещью сверху, чтобы подобрать `surface`.
- `luajit sim/run.lua <runs> <hero> <depth> [power]` — баланс ботом (env: CG_TOWER, CG_DIFF, CG_UPG=max, CG_MODE=endless). Правки баланса сравнивать с прогоном до правки.

## Ограничения
- Веб (love.js) — **Lua 5.1, не LuaJIT**: никаких `goto`, `//`, битовых операторов. web/build.sh проверяет `luac5.1 -p`.
- Две версии из одного кода, флаг edition.lua: `friends` (Telegram, сервер, аналитика) и `store` (App Store: гача, покупки, без сервера). Фичи магазина — за флагами edition.lua, не ветками.
- `identity = "cardgame"` у friends не менять — у друзей пропадут сохранения.
- Атласы Комнаты и новогодних монстров не в git (лицензионные паки): tools/build_room_atlas.py, tools/build_newyear_atlas.py. Без них веб-сборка падает.
- На Linux (Mesa/Asahi) холсты карт без MSAA — иначе пурпурные.
- Арт, имена и тексты — свои; чужие франшизы не копировать — это для store. Сезонные паки friends (core/data/seasons/: magic — Гарри Поттер, void — Warhammer 40k, dragons — «Четвёртое крыло») для своего круга и делаются по канону: настоящие монстры, предметы и места из книг; в store паки не попадают.

## Сборка и выкладка
- `web/build.sh [friends|store]` → web/dist, web/dist-store.
- `web/deploy.sh` → https://vkrasnoperov.me/onlyup/, `web/deploy.sh store` → /onlyup/store/ (gh-pages). Выкладывать только по просьбе.
- Сервер: server/leaderboard — Cloudflare Worker + D1 `onlyup-leaderboard`. Аналитика (только чтение):
  `cd server/leaderboard && npx wrangler d1 execute onlyup-leaderboard --remote --json --command "SELECT ..."`
  Таблицы: runs (hero, power, tower, diff, floor, won, cause, items "id:n,…"), item_stats, sessions, players, errors.

## Стиль
- Тексты в игре — простым русским, без жаргона.
- Коммиты на русском, одной длинной строкой: что изменилось для игрока и почему (см. `git log`).
