#!/bin/bash
# rate2.sh cpr label c_ok busy c_skip [extra]  (hex addresses) -> per emulated second
cd /home/claude/cpcrun; export LD_LIBRARY_PATH=/home/claude/sdl2/lib SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
S=/tmp/claude-0/-home-claude/3f721562-ecfa-5799-a481-8679c5e2f41c/scratchpad
X=${6:-$3}
AUTO_PEEK=$3,$4,$5,$X AUTO_EVERY=50 AUTO_EXIT=8000 AUTO_JOY="$(cat $S/joy.txt)" timeout 900 /home/claude/cpcec/cpcec -m3 -S -O $1 2>/dev/null | python3 -c "
import sys
ks=['$3','$4','$5','$X']
def g(l,k): return int(l.split(k+'=')[1][:2],16)
v=[(int(l.split()[0][1:]),)+tuple(g(l,k) for k in ks) for l in sys.stdin if '$3=' in l]
v=[x for x in v if x[0]>=1500]; n=len(v)-1
s=[sum((b[i]-a[i])&255 for a,b in zip(v,v[1:]))/n for i in (1,2,3,4)]
print('$2 irq/s %.1f busy/s %.1f skip/s %.1f extra/s %.1f'%tuple(s))"
