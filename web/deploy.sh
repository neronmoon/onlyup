#!/bin/bash
# Сборка и выкладка в gh-pages:
#   web/deploy.sh          — игра для друзей: https://vkrasnoperov.me/onlyup/
#   web/deploy.sh store    — версия для App Store (тест в Telegram): https://vkrasnoperov.me/onlyup/store/
# Каждая версия заменяет только свою часть сайта, другая остаётся как была.
# В gh-pages всегда один коммит (история не копится).
set -e
cd "$(dirname "$0")/.."
EDITION=${1:-friends}
REPO=git@github.com:neronmoon/onlyup.git
web/build.sh "$EDITION"
SITE=$(mktemp -d)
trap 'rm -rf "$SITE"' EXIT
git clone -q --depth 1 -b gh-pages "$REPO" "$SITE"
if [ "$EDITION" = friends ]; then
  cp docs/items.html docs/synergy.html docs/stats.html docs/sim.html web/dist/
  [ -f docs/showcase.html ] && cp docs/showcase.html web/dist/
  luajit web/names.lua > web/dist/names.js
  # всё, кроме .git и store/, — из новой сборки
  find "$SITE" -mindepth 1 -maxdepth 1 ! -name .git ! -name store -exec rm -rf {} +
  cp -a web/dist/. "$SITE/"
  URL=https://vkrasnoperov.me/onlyup/
else
  rm -rf "$SITE/store"
  cp -a web/dist-store "$SITE/store"
  URL=https://vkrasnoperov.me/onlyup/store/
fi
[ -f "$SITE/index.html" ] || { echo "в корне сайта нет index.html — игра для друзей пропала бы; не выкладываю"; exit 1; }
cd "$SITE"
git checkout -q --orphan site
git add -A
git commit -qm "Веб-сборка $EDITION $(date +%F_%H%M)"
git push -qf "$REPO" site:gh-pages
echo "deployed: $URL"
