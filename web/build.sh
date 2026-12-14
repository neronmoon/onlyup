#!/bin/bash
# Веб-сборка (love.js, режим совместимости — без SharedArrayBuffer, подходит для GitHub Pages)
set -e
cd "$(dirname "$0")/.."
MEM=268435456
OUT=web/dist
rm -rf "$OUT" web/game.love
[ -d web/node_modules/love.js ] || (cd web && npm i --no-save love.js@11.4.1)
zip -9 -qr web/game.love main.lua conf.lua core client sim/bot.lua assets/0x72 assets/icons assets/portal assets/fonts assets/room assets/seasons -x '*.DS_Store'
node web/node_modules/love.js/index.js -c -t "Glubiny" -m $MEM web/game.love "$OUT"
rm -rf "$OUT/theme"
sed "s/__MEM__/$MEM/" web/index.html > "$OUT/index.html"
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
perl -0pi -e 's/function fetchRemotePackage\(packageName, packageSize, callback, errback\) \{/function fetchRemotePackage(packageName, packageSize, callback, errback) { if (window.__gameData) { var __b = window.__gameData; window.__gameData = null; setTimeout(function () { callback(__b); }, 0); return; }/' "$OUT/game.js"
grep -q "window.__gameData" "$OUT/game.js" || { echo "data patch failed"; exit 1; }
touch "$OUT/.nojekyll"
echo "built $OUT"; du -sh "$OUT"
