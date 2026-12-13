#!/bin/bash
# run.sh <system> <lua> [extra mame args]
cd /home/claude/mamecfg
export LD_LIBRARY_PATH=/home/claude/sdl2/lib SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
sys=$1; lua=$2; shift 2
timeout 600 /home/claude/mame/rx $sys -rompath /home/claude/roms -video none -sound none -nothrottle -skip_gameinfo -autoboot_script $lua "$@" 2>&1 | grep -v "^$" | tail -20
