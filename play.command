#!/bin/bash
# Запуск игры: двойной клик в Finder или ./play.command
cd "$(dirname "$0")"
exec /Applications/love.app/Contents/MacOS/love "$(pwd)" "$@"
