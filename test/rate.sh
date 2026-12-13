#!/bin/bash
# rate.sh cpr label
cd /home/claude/cpcrun; export LD_LIBRARY_PATH=/home/claude/sdl2/lib SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
S=/tmp/claude-0/-home-claude/3f721562-ecfa-5799-a481-8679c5e2f41c/scratchpad
AUTO_PEEK=BC94,BC84,BC95,BC91 AUTO_EVERY=50 AUTO_EXIT=8000 AUTO_JOY="$(cat $S/joy.txt)" timeout 600 /home/claude/cpcec/cpcec -m3 -S -O $1 2>/dev/null | python3 -c "
import sys
def g(l,k): return int(l.split(k+'=')[1][:2],16)
v=[(int(l.split()[0][1:]),g(l,'BC94'),g(l,'BC84'),g(l,'BC95')) for l in sys.stdin if 'BC94' in l]
v=[x for x in v if x[0]>=1500]
n=len(v)-1
s=[sum((b[i]-a[i])&255 for a,b in zip(v,v[1:]))/n for i in (1,2,3)]
print('$2 irq/s %.1f busy/s %.1f skip/s %.1f'%tuple(s))"
