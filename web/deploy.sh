#!/bin/bash
# Сборка и выкладка в gh-pages (https://vkrasnoperov.me/onlyup/)
set -e
cd "$(dirname "$0")/.."
web/build.sh
cp docs/items.html web/dist/items.html
cp docs/synergy.html web/dist/synergy.html
cp docs/stats.html web/dist/stats.html
cp docs/sim.html web/dist/sim.html
luajit web/names.lua > web/dist/names.js
cd web/dist
git init -q -b gh-pages
git add -A
git commit -qm "Веб-сборка $(date +%F_%H%M)"
git push -f git@github.com:neronmoon/onlyup.git gh-pages
echo "deployed: https://vkrasnoperov.me/onlyup/"
