#!/bin/sh
# Скриншоты сезона: tools/shot.sh <уровень> [этаж] [папка] -> <папка>/<уровень>_run.png и <уровень>_room.png
# Забег на уровне (с этажа N) и Комната с вещами этой башни. Окно справа и без фокуса (tools/bg.sh); совсем без окна — tools/headless.sh.
cd "$(dirname "$0")/.."
L="$1"; F="${2:-1}"; OUT="${3:-/tmp}"
SAVE="$HOME/.local/share/love/cardgame"
TAG="_$$"
SHOT_TAG="$TAG" timeout 40 tools/bg.sh love . --seasonshot "$L" --floor "$F" --seed 7 >/dev/null 2>&1
mkdir -p "$OUT"
mv "$SAVE/season_run$TAG.png" "$OUT/${L}_run.png" 2>/dev/null && echo "$OUT/${L}_run.png"
mv "$SAVE/season_room$TAG.png" "$OUT/${L}_room.png" 2>/dev/null && echo "$OUT/${L}_room.png"
