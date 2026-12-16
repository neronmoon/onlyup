#!/bin/bash
# Сборка версии для App Store: dist/store/glubiny.love (версия store зашита в архив).
# Это игра целиком; упаковка в iOS-приложение (Xcode-проект LÖVE, подпись) — отдельный шаг, его пока нет.
# Ассеты: только то, что можно в коммерческой игре. Новогодний пак (assets/seasons) сюда не входит —
# у версии для магазина свои сезоны (edition.lua).
set -e
cd "$(dirname "$0")/.."
OUT=dist/store
rm -rf "$OUT"; mkdir -p "$OUT"
for f in assets/room/atlas.png assets/room/atlas.txt; do
  [ -f "$f" ] || { echo "нет $f — соберите атлас (tools/build_room_atlas.py)"; exit 1; }
done
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
echo 'return "store"' > "$STAGE/edition_id.lua"
EDITION=store luajit -e 'package.path="./?.lua;"..package.path; require("core.data.seasons")' || { echo "edition.lua: версия store не собирается"; exit 1; }
zip -9 -qr "$OUT/glubiny.love" main.lua conf.lua edition.lua core client sim/bot.lua \
  assets/0x72 assets/icons assets/portal assets/room assets/heroes assets/fonts -x '*.DS_Store'
(cd "$STAGE" && zip -9 -q "$OLDPWD/$OUT/glubiny.love" edition_id.lua)
echo "built $OUT/glubiny.love"; du -sh "$OUT/glubiny.love"
