#!/bin/sh
# Запуск игры для скриншотов и ботов в фоне: окно не забирает фокус (SDL_MAC_BACKGROUND_APP),
# процесс с фоновым приоритетом (taskpolicy -b: энергоэффективные ядра, низкий приоритет GPU и диска),
# чтобы не мешать другим программам и играм.
SDL_MAC_BACKGROUND_APP=1 exec taskpolicy -b /Applications/love.app/Contents/MacOS/love "$@"
