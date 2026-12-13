#!/bin/bash
# stale.sh cpr label : visible tiles whose shadow (what we drew) differs from the arcade map
cd /home/claude/cpcrun; export LD_LIBRARY_PATH=/home/claude/sdl2/lib SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
S=/tmp/claude-0/-home-claude/3f721562-ecfa-5799-a481-8679c5e2f41c/scratchpad
A=$(python3 -c "print(','.join('%X'%a for a in [0xBC04,0xBC05,0x8020]+list(range(0x8400,0x8800))+list(range(0x8C00,0x9000))+list(range(0x9000,0x9800))))")
AUTO_PEEK=$A AUTO_EVERY=${EVERY:-3} AUTO_EXIT=${EXIT:-9000} AUTO_JOY="$(cat $S/joy.txt)" timeout 1500 /home/claude/cpcec/cpcec -m3 -S -O $1 2>/dev/null | python3 -c "
import sys
from collections import Counter
tot=0; n=0; frames_bad=0; ages=Counter()
for l in sys.stdin:
  p=l.split()
  if not p or not p[0].startswith('f') or int(p[0][1:])<1500: continue
  v=[int(x.split('=')[1],16) for x in p[3:]]
  tx0,ty0,st=v[0],v[1],v[2]
  if st!=2: continue
  ac,aa,sc,sa=v[3:3+1024],v[1027:2051],v[2051:3075],v[3075:4099]
  bad=0
  for r in range(28):
    for k in range(26):
      i=((ty0+r)&31)*32+((tx0+k)&31)
      if ac[i]!=sc[i] or aa[i]!=sa[i]: bad+=1
  tot+=bad; n+=1; frames_bad+= bad>0
print('$2: muestras %d, casillas mal por muestra %.2f, muestras con algo mal %.1f%%'%(n,tot/n,100*frames_bad/n))"
