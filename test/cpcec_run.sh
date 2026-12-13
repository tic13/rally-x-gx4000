#!/bin/bash
# cpcec_run.sh <cpr> <shots> <exit> <joy> <outdir>
export LD_LIBRARY_PATH=/home/claude/sdl2/lib SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
mkdir -p $5; cd /home/claude/cpcrun
AUTO_SHOTS=$2 AUTO_EXIT=$3 AUTO_JOY="$4" AUTO_DIR=$5 timeout 600 /home/claude/cpcec/cpcec -m3 $RT -S -O $1 >/dev/null 2>&1
