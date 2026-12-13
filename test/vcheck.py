import sys, glob, numpy as np
from PIL import Image
from collections import Counter, defaultdict
sys.path.insert(0,'/home/claude/rx/tools')
from gen_gfx import mode0_pens
D=sys.argv[1]
peek={}
for l in open(D+'/peek.txt'):
    p=l.split(); f=int(p[0][1:])
    vals=[int(x.split('=')[1],16) for x in p[3:]]
    peek[f]=vals
OFF=int(sys.argv[2])
def analyse(F):
    if F-1 not in peek or F not in peek: return None
    pv=peek[F-1]; sscr,ssa_hi,ssa_lo=pv[0],pv[1],pv[2]
    v=(sscr>>4)&7; h=sscr&15
    ssa=((ssa_hi&3)<<8)|ssa_lo
    ram=peek[F][3:]  # C000..FFFF
    img=np.asarray(Image.open(D+'/shot_%05d.ppm'%F).convert('RGB'),dtype=int)
    res={}
    for dr in (0,):
        best=None
        for X0 in (94,96):
            cmap=defaultdict(Counter); tot=0
            for L in range(28,240,3):
                rr=((L-24+v)>>3)-((2+v)>>3)+dr
                if rr<1 or rr>26: continue
                line=(L-24+v)&7
                for k in range(2,24):
                    w=(ssa+rr*35+k)&0x3FF
                    b=ram[w*2+line*0x800]; b2=ram[w*2+1+line*0x800]
                    pens=mode0_pens(b)+mode0_pens(b2)
                    for i,pen in enumerate(pens):
                        x=X0+k*16+i*4+h
                        y=(L+OFF)*2
                        if 0<=y<img.shape[0] and x+2<img.shape[1]:
                            c=tuple(img[y,x+2]); cmap[pen][c]+=1; tot+=1
            if tot==0: continue
            score=sum(c.most_common(1)[0][1] for c in cmap.values())/tot
            if best is None or score>best[0]: best=(score,X0)
        res[dr]=best
    return v,res
out=[]
for F in sorted(int(f[-9:-4]) for f in glob.glob(D+'/shot_*.ppm')):
    r=analyse(F)
    if r: out.append((F,)+r)
byv=defaultdict(list)
for F,v,res in out: byv[v].append(res[0][0])
print('OFF',OFF,' '.join('v%d:%.3f(n%d)'%(v,np.mean(x),len(x)) for v,x in sorted(byv.items())))
