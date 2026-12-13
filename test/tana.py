# tana.py <trace> <dasm> <lst> <frames>: NOP cost per routine (arcade by call target, engine by label)
import sys,re,collections,bisect
src=open('/home/claude/rx/test/prof.py').read()
exec(src[src.index('def cost'):src.index('tot=collections')])
tr,dasm,lst,frames=sys.argv[1],sys.argv[2],sys.argv[3],int(sys.argv[4])
starts=set()
for l in open(dasm):
    m=re.match(r'([0-9A-F]{4}):.*\b(call|jp)\s+(?:\w+,)?\$([0-9A-F]{4})',l)
    if m: starts.add(int(m.group(3),16))
starts=sorted(s for s in starts if s<0x4000)
lab=[]
for l in open(lst,errors='replace'):
    m=re.match(r'\s*\d+\+?\s+([0-9A-F]{4})\s+(?:[0-9A-F ]+)?\s*([A-Za-z_]\w*):',l)
    if m:
        a=int(m.group(1),16)
        if 0xA200<=a<0xB800: lab.append((a,m.group(2)))
lab.sort(); la=[x[0] for x in lab]
tot=collections.Counter(); cat=collections.Counter(); cache={}
for line in open(tr):
    m=re.match(r'([0-9A-F]{4}): (.*)',line)
    if not m: continue
    a=int(m.group(1),16); ins=m.group(2).strip()
    c=cache.get(ins)
    if c is None: c=cache[ins]=cost(ins)
    if a<0x4000:
        i=bisect.bisect_right(starts,a)-1; k='arc %04X'%(starts[i] if i>=0 else 0); cat['arcade']+=c
    elif 0xA200<=a<0xB800:
        i=bisect.bisect_right(la,a)-1; k='eng '+(lab[i][1] if i>=0 else '?'); cat['engine']+=c
    else: k='other %X000'%(a>>12); cat[k]+=c
    tot[k]+=c
T=sum(tot.values())
print('NOPs/frame %.0f (19968 per frame)'%(T/frames))
for k,v in cat.most_common(): print('  %-14s %6.0f/frame %5.1f%%'%(k,v/frames,100*v/T))
for k,v in tot.most_common(45): print('  %-26s %6.0f %5.1f%%'%(k,v/frames,100*v/T))
