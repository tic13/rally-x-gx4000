import re, sys, collections
labels=[]
for line in open('/home/claude/rx/build/main.lst', errors='replace'):
    m=re.match(r'\s*\d+\+?\s+([0-9A-F]{4})\s+(?:[0-9A-F ]+)?\s*([A-Za-z_][\w]*):', line)
    if m:
        a=int(m.group(1),16)
        if 0xA200<=a<0xB000: labels.append((a,m.group(2)))
labels.sort()
def cost(ins):
    i=ins.split()[0] if ins else ''
    rest=ins[len(i):]
    if i in('ldi','ldd'): return 5
    if i in('ldir','lddr'): return 6
    if i=='out' or i=='in': return 4
    if i in('push',): return 5 if 'i' in rest else 4
    if i=='pop': return 4 if 'i' in rest else 3
    if i=='call': return 5
    if i=='ret': return 3
    if i in('jp',): return 3
    if i=='jr': return 3
    if i=='djnz': return 4
    if 'ix' in rest or 'iy' in rest: return 5
    if '(' in rest:
        if re.search(r'\(\$[0-9A-F]{4}\)', rest): return 4 if i=='ld' and ('hl' in rest or 'a' in rest) else 5
        return 2
    if i in('add','adc','sbc') and 'hl' in rest: return 3
    if re.search(r',\$[0-9A-F]{4}', rest): return 3
    if re.search(r',\$[0-9A-F]{2}$', rest): return 2
    if i in('rlca','rrca','rla','rra','inc','dec','xor','or','and','sub','cp','ld','ex','exx','ei','di','nop','scf','ccf','cpl','neg'): return 1 if i!='neg' else 2
    return 2
tot=collections.Counter()
for line in open(sys.argv[1]):
    m=re.match(r'([0-9A-F]{4}): (.*)',line)
    if not m: continue
    a=int(m.group(1),16); ins=m.group(2).strip()
    c=cost(ins)
    if a<0x4000:
        tot['arcade IRQ 01F0-0470' if 0x1F0<=a<0x470 else 'arcade other']+=c
    elif 0xA200<=a<0xB000:
        name='?'
        for la,ln in labels:
            if la<=a: name=ln
            else: break
        tot[name]+=c
    elif a>=0xC000: tot['boot/rom']+=c
    else: tot['other %X'%(a>>12)]+=c
T=sum(tot.values())
frames=50
print('total NOPs/frame %.0f (budget 19968)'%(T/frames))
for k,v in tot.most_common(25): print('%-28s %7.0f  %4.1f%%'%(k,v/frames,100*v/T))
