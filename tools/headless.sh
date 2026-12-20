#!/bin/sh
# Запуск игры без окна на экране: невидимый Wayland-композитор (sway headless), игра рисует в него.
#   tools/headless.sh love . --seasonshot tower ...   — команда идёт в фоновый дисплей
# Композитор поднимается один раз и живёт дальше (сокет wayland-onlyup); остановить: tools/headless.sh --stop
RUN="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
SOCK=wayland-onlyup
CFG="${TMPDIR:-/tmp}/onlyup-headless-sway.cfg"
if [ "$1" = "--stop" ]; then pkill -f "sway -c $CFG"; rm -f "$RUN/$SOCK"; exit 0; fi
if [ ! -S "$RUN/$SOCK" ] || ! pgrep -f "sway -c $CFG" >/dev/null; then
  rm -f "$RUN/$SOCK"
  BEFORE=" $(ls "$RUN" 2>/dev/null | grep -E '^wayland-[0-9]+$' | tr '\n' ' ') "
  printf 'output HEADLESS-1 resolution 1280x900\n' > "$CFG"
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WAYLAND_DISPLAY= DISPLAY= \
    setsid sway -c "$CFG" --unsupported-gpu >/dev/null 2>&1 &
  # sway берёт первый свободный wayland-N: ищем НОВЫЙ сокет (не экран пользователя) и даём ему постоянное имя
  for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    sleep 0.25
    S=""
    for c in $(ls "$RUN" 2>/dev/null | grep -E '^wayland-[0-9]+$'); do
      case "$BEFORE" in *" $c "*) ;; *) S=$c ;; esac
    done
    if [ -n "$S" ] && [ -S "$RUN/$S" ]; then ln -sf "$RUN/$S" "$RUN/$SOCK"; break; fi
  done
  [ -S "$RUN/$SOCK" ] || { echo "headless: не поднялся sway" >&2; exit 1; }
fi
[ $# -eq 0 ] && exit 0
exec env WAYLAND_DISPLAY=$SOCK SDL_VIDEODRIVER=wayland DISPLAY= "$@"
