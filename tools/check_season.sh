#!/bin/sh
# Проверка сезонного пака одной командой: tools/check_season.sh <id> [забегов на героя, по умолчанию 40] [сложность 1..3]
# 1) синтаксис Lua 5.1 (веб) 2) тесты ядра 3) смоук клиента 4) бот по каждой башне сезона (средний % побед по героям; цель на Обычной 25–45%)
set -e
cd "$(dirname "$0")/.."
ID="$1"; RUNS="${2:-40}"; DIFF="${3:-1}"
[ -n "$ID" ] || { echo "usage: $0 <season id> [runs] [diff]"; exit 1; }
for f in core/data/seasons/$ID.lua client/seasons/$ID.lua core/*.lua core/data/*.lua client/*.lua main.lua; do
  if [ -f "$f" ]; then luac5.1 -p "$f"; fi
done
echo "== lua 5.1: ok"
export CG_PACKS="$ID"
luajit tools/check_sprites.lua "$ID" || true
luajit tests/run.lua | tail -3
L1=$(SID="$ID" luajit -e 'package.path="./?.lua;"..package.path; print(require("core.data.seasons").list[os.getenv("SID")].levels[1])')
SMOKE_TOWER=$L1 luajit tests/client_smoke.lua 2 2>&1 | tail -2
LEVELS=$(SID="$ID" luajit -e 'package.path="./?.lua;"..package.path; local S=require("core.data.seasons"); local id=os.getenv("SID"); local s=S.list[id]; assert(s, "нет сезона "..tostring(id)); print(table.concat(s.levels, " "))')
HEROES=$(luajit -e 'package.path="./?.lua;"..package.path; local H=require("core.data.heroes"); local t={}; for id in pairs(H.list) do t[#t+1]=id end; table.sort(t); print(table.concat(t, " "))')
TMP=$(mktemp -d)
for L in $LEVELS; do
  for H in $HEROES; do
    (CG_TOWER=$L CG_DIFF=$DIFF luajit sim/run.lua "$RUNS" "$H" 2 > "$TMP/$L.$H" 2>&1 || echo "ОШИБКА" >> "$TMP/$L.$H") &
  done
done
wait
for L in $LEVELS; do
  TOT=0; N=0; LINE=""
  for H in $HEROES; do
    if grep -q "ОШИБКА\|error\|stack traceback" "$TMP/$L.$H"; then echo "!! $L $H:"; tail -5 "$TMP/$L.$H"; fi
    P=$(grep -o 'winrate=[0-9.]*%' "$TMP/$L.$H" | head -1 | tr -dc '0-9.')
    [ -n "$P" ] || P=0
    LINE="$LINE $H=$P"
    TOT=$(echo "$TOT + $P" | bc); N=$((N+1))
  done
  echo "== $L (сложность $DIFF): средний % побед $(echo "scale=1; $TOT / $N" | bc)  ($LINE )"
  grep -h "death cause" "$TMP"/$L.* | head -3
done
rm -rf "$TMP"
