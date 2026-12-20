#!/bin/sh
# Пересобрать атлас ручных спрайтов (assets/hand). С блокировкой: несколько художников могут звать одновременно.
cd "$(dirname "$0")/../.." || exit 1
exec flock /tmp/onlyup-hand.lock uv run -q --with pillow python tools/art/hand_atlas.py
