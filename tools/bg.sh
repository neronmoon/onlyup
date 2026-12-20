#!/bin/sh
# Запуск игры в фоне на экране пользователя: окно справа, фокус не забирает.
#   tools/bg.sh love . --seasonshot tower ...
# Окно получает app id "onlyup-agent", под него правило Hyprland в ~/.config/hypr/games.lua
# (плавающее справа, no_initial_focus). Без Hyprland — просто обычное окно.
# Долгие проверки без картинки (--textfit, --infotest, --bot, --bench, --shots) идут в невидимый
# дисплей (tools/headless.sh): они подолгу не отвечают окну, и Hyprland показывал «Application Not Responding».
for a in "$@"; do
  case "$a" in
    --textfit|--infotest|--bot|--bench|--shots|--perf) exec "$(dirname "$0")/headless.sh" "$@" ;;
  esac
done
exec env SDL_VIDEO_WAYLAND_WMCLASS=onlyup-agent SDL_VIDEO_X11_WMCLASS=onlyup-agent "$@"
