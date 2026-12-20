#!/bin/bash
# Веб-сборка (love.js, режим совместимости — без SharedArrayBuffer, подходит для GitHub Pages)
set -e
cd "$(dirname "$0")/.."
# Версия: web/build.sh [friends|store] (по умолчанию friends).
#   friends -> web/dist        (игра для друзей в Telegram)
#   store   -> web/dist-store  (версия для App Store в Telegram — быстро тестировать; отдельный бот,
#                               свои сохранения, без сервера, аналитики и отчётов об ошибках)
EDITION=${1:-${EDITION:-friends}}
case "$EDITION" in
  friends) OUT=web/dist; ASSETS="assets/0x72 assets/icons assets/portal assets/room assets/seasons assets/heroes assets/hand/atlas.* assets/hand_friends/atlas.*"
           ATLASES="assets/room/atlas.png assets/room/atlas.txt assets/seasons/newyear/atlas.png assets/seasons/newyear/atlas.txt" ;;
  store)   OUT=web/dist-store; ASSETS="assets/0x72 assets/icons assets/portal assets/room assets/heroes assets/hand/atlas.*"
           ATLASES="assets/room/atlas.png assets/room/atlas.txt" ;;
  *) echo "неизвестная версия: $EDITION (friends | store)"; exit 1 ;;
esac
LOVE=web/game-$EDITION.love
MEM=268435456
rm -rf "$OUT" "$LOVE"
# атласы из лицензированных паков не в git (.gitignore): без них Комната и новогодние уровни падают на телефоне
for f in $ATLASES; do
  [ -f "$f" ] || { echo "нет $f — соберите атласы (tools/build_room_atlas.py, tools/build_newyear_atlas.py) или возьмите из прошлой сборки"; exit 1; }
done
# love.js — это Lua 5.1, а не LuaJIT: goto, // и прочее из 5.2+ ломает игру в браузере на старте
luac5.1 -p main.lua conf.lua edition.lua sim/bot.lua $(find core client -name '*.lua') || { echo "синтаксис не Lua 5.1 — love.js не запустит"; exit 1; }
[ -d web/node_modules/love.js ] || (cd web && npm i --no-save love.js@11.4.1)
zip -9 -qr "$LOVE" main.lua conf.lua edition.lua core client sim/bot.lua $ASSETS -x '*.DS_Store'
# шрифты урезаны до нужных символов: латиница, кириллица, знаки и всё, что встречается в текстах игры
# (полные TTF — 1,4 МБ из 2,2 МБ данных игры, их качает каждый запуск)
STAGE=web/.fonts
rm -rf "$STAGE"; mkdir -p "$STAGE/assets/fonts"
(cd assets/fonts && find . -type d) | while read -r d; do mkdir -p "$STAGE/assets/fonts/$d"; done
python3 - > "$STAGE/chars.txt" <<'PY'
import glob
s = set()
for f in glob.glob("**/*.lua", recursive=True):
    s |= set(open(f, encoding="utf-8", errors="ignore").read())
print("".join(sorted(c for c in s if ord(c) > 127)))
PY
for f in $(find assets/fonts -name '*.ttf'); do
  pyftsubset "$f" --output-file="$STAGE/$f" --text-file="$STAGE/chars.txt" \
    --unicodes="U+0020-007E,U+00A0-024F,U+0400-04FF,U+2000-206F,U+20A0-20BF,U+2100-214F,U+2190-21FF,U+2200-22FF,U+25A0-25FF,U+2600-26FF" \
    --layout-features='*' --no-hinting --desubroutinize
done
for f in $(find assets/fonts -type f); do [ -f "$STAGE/$f" ] || cp "$f" "$STAGE/$f"; done
echo "return \"$EDITION\"" > "$STAGE/edition_id.lua"
(cd "$STAGE" && zip -9 -qr "../$(basename "$LOVE")" assets/fonts edition_id.lua)
rm -rf "$STAGE"
node web/node_modules/love.js/index.js -c -t "Glubiny" -m $MEM "$LOVE" "$OUT"
rm -rf "$OUT/theme"
sed -e "s/__MEM__/$MEM/" -e "s/__EDITION__/$EDITION/" web/index.html > "$OUT/index.html"
[ "$EDITION" = friends ] || perl -pi -e "s|<title>Глубины</title>|<title>Глубины · $EDITION</title>|" "$OUT/index.html"
# открыть FS для JS (синхронизация сохранений из index.html)
perl -0pi -e 's/window\.addEventListener\("beforeunload",function\(event\)\{FS\.syncfs\(false/Module.__FS=FS;window.addEventListener("beforeunload",function(event){FS.syncfs(false/' "$OUT/love.js"
grep -q "Module.__FS=FS" "$OUT/love.js" || { echo "FS patch failed"; exit 1; }
# iOS Safari: IndexedDB иногда не отвечает — загрузка сохранений висела вечно (и при ошибке тоже).
# Ждём 8 с, потом стартуем без локальных сохранений (профиль придёт с сервера) и ничего не пишем в IndexedDB.
perl -0pi -e 's/FS\.syncfs\(true,function\(err\)\{if\(err\)\{Module\["printErr"\]\(err\)\}else\{Module\.removeRunDependency\("IDBFS_sync"\)\}\}\);/(function(){var done=false;function fin(ok){if(done)return;done=true;window.__idbReady=ok;Module.removeRunDependency("IDBFS_sync")}setTimeout(function(){if(!done){Module["printErr"]("IDBFS: no answer in 8s");fin(false)}},8000);FS.syncfs(true,function(err){if(err)Module["printErr"](err);fin(!err)})})();/' "$OUT/love.js"
grep -q "window.__idbReady=ok" "$OUT/love.js" || { echo "IDB patch failed"; exit 1; }
perl -0pi -e 's/window\.addEventListener\("beforeunload",function\(event\)\{FS\.syncfs\(false/window.addEventListener("beforeunload",function(event){if(!window.__idbReady)return;FS.syncfs(false/' "$OUT/love.js"
grep -q "if(!window.__idbReady)return;FS.syncfs(false" "$OUT/love.js" || { echo "unload patch failed"; exit 1; }
# кэш данных игры в IndexedDB не нужен (данные качает index.html) — не трогать IndexedDB лишний раз
perl -0pi -e 's/function openDatabase\(callback, errback\) \{/function openDatabase(callback, errback) { return errback("no package cache");/' "$OUT/game.js"
grep -q 'return errback("no package cache")' "$OUT/game.js" || { echo "package cache patch failed"; exit 1; }
# версия в адресах: Cloudflare кэширует статику на часы
V=$(date +%s)
perl -pi -e "s/__V__/$V/" "$OUT/index.html"
echo "{\"v\":\"$V\"}" > "$OUT/version.json"
perl -pi -e "s/REMOTE_PACKAGE_BASE = 'game\.data'/REMOTE_PACKAGE_BASE = 'game.data?v=$V'/" "$OUT/game.js"
grep -q "game.data?v=$V" "$OUT/game.js" && grep -q "V0 = '$V'" "$OUT/index.html" || { echo "version patch failed"; exit 1; }
# данные игры index.html скачивает сам (с повторами на время выкладки) — загрузчик берёт их готовыми
perl -0pi -e 's/function fetchRemotePackage\(packageName, packageSize, callback, errback\) \{/function fetchRemotePackage(packageName, packageSize, callback, errback) { if (window.__gameDataP) { window.__gameDataP.then(function (b) { callback(b); }); return; }/' "$OUT/game.js"
grep -q "window.__gameDataP" "$OUT/game.js" || { echo "data patch failed"; exit 1; }
touch "$OUT/.nojekyll"
echo "built $OUT"; du -sh "$OUT"
