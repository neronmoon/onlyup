#!/bin/bash
# Веб-сборка (love.js, режим совместимости — без SharedArrayBuffer, подходит для GitHub Pages)
set -e
cd "$(dirname "$0")/.."
MEM=268435456
OUT=web/dist
rm -rf "$OUT" web/game.love
[ -d web/node_modules/love.js ] || (cd web && npm i --no-save love.js@11.4.1)
zip -9 -qr web/game.love main.lua conf.lua core client assets/0x72 assets/icons assets/portal assets/fonts -x '*.DS_Store'
node web/node_modules/love.js/index.js -c -t "Glubiny" -m $MEM web/game.love "$OUT"
rm -rf "$OUT/theme"
sed "s/__MEM__/$MEM/" web/index.html > "$OUT/index.html"
# открыть FS для JS (синхронизация сохранений из index.html)
perl -0pi -e 's/window\.addEventListener\("beforeunload",function\(event\)\{FS\.syncfs\(false/Module.__FS=FS;window.addEventListener("beforeunload",function(event){FS.syncfs(false/' "$OUT/love.js"
grep -q "Module.__FS=FS" "$OUT/love.js" || { echo "FS patch failed"; exit 1; }
# версия в адресах: Cloudflare кэширует статику на часы
V=$(date +%s)
perl -pi -e "s/src=\"game\.js\"/src=\"game.js?v=$V\"/; s/src=\"love\.js\"/src=\"love.js?v=$V\"/" "$OUT/index.html"
perl -pi -e "s/REMOTE_PACKAGE_BASE = 'game\.data'/REMOTE_PACKAGE_BASE = 'game.data?v=$V'/" "$OUT/game.js"
grep -q "game.data?v=$V" "$OUT/game.js" && grep -q "love.js?v=$V" "$OUT/index.html" || { echo "version patch failed"; exit 1; }
touch "$OUT/.nojekyll"
echo "built $OUT"; du -sh "$OUT"
